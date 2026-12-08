<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB"%>
<%
    // Get buyer_id from session
    Integer buyerId = (Integer) session.getAttribute("user_id");
    if (buyerId == null) {
        response.sendRedirect("index.jsp?error=not_logged_in");
        return;
    }

    // Get form parameters
    String itemIdStr = request.getParameter("item_id");
    String bidAmountStr = request.getParameter("bid_amount");
    String autoBidLimitStr = request.getParameter("auto_bid_limit");

    if (itemIdStr == null || bidAmountStr == null || bidAmountStr.isEmpty()) {
        response.sendRedirect("browseAuctions.jsp?error=invalid_bid");
        return;
    }

    int itemId = Integer.parseInt(itemIdStr);
    java.math.BigDecimal bidAmount = new java.math.BigDecimal(bidAmountStr);
    java.math.BigDecimal autoBidLimit = (autoBidLimitStr != null && !autoBidLimitStr.isEmpty())
        ? new java.math.BigDecimal(autoBidLimitStr)
        : null;

    // If auto-bid is used, secret limit must be >= initial bid
    if (autoBidLimit != null && autoBidLimit.compareTo(bidAmount) < 0) {
        response.sendRedirect("itemDetails.jsp?item_id=" + itemId + "&error=auto_limit_too_low");
        return;
    }

    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();

        // Make user a buyer if not already
        String buyerInsert = "INSERT IGNORE INTO Buyers (user_id) VALUES (?)";
        pstmt = conn.prepareStatement(buyerInsert);
        pstmt.setInt(1, buyerId);
        pstmt.executeUpdate();
        pstmt.close();

        // Check auction not ended & get bid_increment
        String itemSql = "SELECT end_date, bid_increment, starting_price FROM Items WHERE item_id = ?";
        pstmt = conn.prepareStatement(itemSql);
        pstmt.setInt(1, itemId);
        rs = pstmt.executeQuery();
        java.sql.Timestamp endDate = null;
        java.math.BigDecimal bidIncrement = new java.math.BigDecimal("1.00");
        java.math.BigDecimal startingPrice = new java.math.BigDecimal("0.00");

        if (rs.next()) {
            endDate = rs.getTimestamp("end_date");
            bidIncrement = rs.getBigDecimal("bid_increment");
            if (bidIncrement == null) bidIncrement = new java.math.BigDecimal("1.00");
            startingPrice = rs.getBigDecimal("starting_price");
        } else {
            rs.close(); pstmt.close();
            response.sendRedirect("browseAuctions.jsp?error=item_not_found");
            return;
        }
        rs.close();
        pstmt.close();

        java.sql.Timestamp now = new java.sql.Timestamp(System.currentTimeMillis());
        if (endDate != null && !endDate.after(now)) {
            response.sendRedirect("itemDetails.jsp?item_id=" + itemId + "&error=auction_ended");
            return;
        }

        // Check current highest bid (or starting price if no bids)
        String checkSql = "SELECT MAX(bid_amount) AS highest_bid FROM Bids WHERE item_id = ?";
        pstmt = conn.prepareStatement(checkSql);
        pstmt.setInt(1, itemId);
        rs = pstmt.executeQuery();

        java.math.BigDecimal currentHighest = null;
        if (rs.next()) {
            currentHighest = rs.getBigDecimal("highest_bid");
        }
        rs.close();
        pstmt.close();

        if (currentHighest == null) {
            currentHighest = startingPrice;
        }

        // Validate bid amount must exceed current highest
        if (bidAmount.compareTo(currentHighest) <= 0) {
            response.sendRedirect("itemDetails.jsp?item_id=" + itemId + "&error=bid_too_low");
            return;
        }

        // Insert the initial bid from this user
        String insertSql = "INSERT INTO Bids (item_id, buyer_id, bid_amount, auto_bid_limit) VALUES (?, ?, ?, ?)";
        pstmt = conn.prepareStatement(insertSql);
        pstmt.setInt(1, itemId);
        pstmt.setInt(2, buyerId);
        pstmt.setBigDecimal(3, bidAmount);
        pstmt.setBigDecimal(4, autoBidLimit);
        int rowsInserted = pstmt.executeUpdate();
        pstmt.close();

        if (rowsInserted <= 0) {
            response.sendRedirect("itemDetails.jsp?item_id=" + itemId + "&error=bid_failed");
            return;
        }

        // =============================
        // AUTO-BIDDING COMPETITION LOOP
        // =============================
        java.math.BigDecimal currentBid = bidAmount;
        int currentBidder = buyerId;
        java.math.BigDecimal currentBidderLimit = autoBidLimit;

        boolean biddingContinues = true;
        while (biddingContinues) {
            // Another bidder with auto-bid limit above currentBid?
            String autoBidSql =
                "SELECT b.buyer_id, b.auto_bid_limit, MIN(b.bid_time) AS earliest_bid " +
                "FROM Bids b " +
                "WHERE b.item_id = ? AND b.buyer_id <> ? " +
                "  AND b.auto_bid_limit IS NOT NULL " +
                "  AND b.auto_bid_limit > ? " +
                "GROUP BY b.buyer_id, b.auto_bid_limit " +
                "ORDER BY b.auto_bid_limit DESC, earliest_bid ASC " +
                "LIMIT 1";

            pstmt = conn.prepareStatement(autoBidSql);
            pstmt.setInt(1, itemId);
            pstmt.setInt(2, currentBidder);
            pstmt.setBigDecimal(3, currentBid);
            rs = pstmt.executeQuery();

            if (!rs.next()) {
                rs.close();
                pstmt.close();
                biddingContinues = false;
                break;
            }

            int otherBidder = rs.getInt("buyer_id");
            java.math.BigDecimal otherLimit = rs.getBigDecimal("auto_bid_limit");
            rs.close();
            pstmt.close();

            java.math.BigDecimal nextBid = currentBid.add(bidIncrement);

            // if other can't afford nextBid, stop
            if (nextBid.compareTo(otherLimit) > 0) {
                biddingContinues = false;
                break;
            }

            // Other bidder places new auto-bid
            PreparedStatement autoBidStmt = conn.prepareStatement(
                "INSERT INTO Bids (item_id, buyer_id, bid_amount, auto_bid_limit) VALUES (?, ?, ?, ?)"
            );
            autoBidStmt.setInt(1, itemId);
            autoBidStmt.setInt(2, otherBidder);
            autoBidStmt.setBigDecimal(3, nextBid);
            autoBidStmt.setBigDecimal(4, otherLimit);
            autoBidStmt.executeUpdate();
            autoBidStmt.close();

            // Now see if current bidder can counter
            java.math.BigDecimal counterBid = nextBid.add(bidIncrement);

            if (currentBidderLimit != null && counterBid.compareTo(currentBidderLimit) <= 0) {
                PreparedStatement counterStmt = conn.prepareStatement(
                    "INSERT INTO Bids (item_id, buyer_id, bid_amount, auto_bid_limit) VALUES (?, ?, ?, ?)"
                );
                counterStmt.setInt(1, itemId);
                counterStmt.setInt(2, currentBidder);
                counterStmt.setBigDecimal(3, counterBid);
                counterStmt.setBigDecimal(4, currentBidderLimit);
                counterStmt.executeUpdate();
                counterStmt.close();

                currentBid = counterBid;
                // loop continues with same currentBidder
            } else {
                // current bidder can't go higher; otherBidder becomes top
                currentBid = nextBid;
                currentBidder = otherBidder;
                currentBidderLimit = otherLimit;
                biddingContinues = false;
            }
        }

        // =============================
        // ALERTS / NOTIFICATIONS
        // =============================

        // Refresh final highest bid (and implicitly, final highest bidder)
        String finalHighestSql = "SELECT MAX(bid_amount) AS final_highest FROM Bids WHERE item_id = ?";
        pstmt = conn.prepareStatement(finalHighestSql);
        pstmt.setInt(1, itemId);
        rs = pstmt.executeQuery();
        java.math.BigDecimal finalHighest = currentBid;
        if (rs.next() && rs.getBigDecimal("final_highest") != null) {
            finalHighest = rs.getBigDecimal("final_highest");
        }
        rs.close();
        pstmt.close();

        // 1) Alert the PREVIOUS highest bidder (the one who just got outbid)
        // Find the second highest bid amount (the previous high before this bid war)
        String prevHighestSql =
            "SELECT buyer_id, bid_amount " +
            "FROM Bids " +
            "WHERE item_id = ? " +
            "  AND bid_amount < ? " +
            "ORDER BY bid_amount DESC, bid_time DESC " +
            "LIMIT 1";
        pstmt = conn.prepareStatement(prevHighestSql);
        pstmt.setInt(1, itemId);
        pstmt.setBigDecimal(2, finalHighest);
        rs = pstmt.executeQuery();

        if (rs.next()) {
            int prevHighestBuyer = rs.getInt("buyer_id");
            // Only notify if they're not the current highest bidder
            if (prevHighestBuyer != currentBidder) {
                String notifMsg = "You have been outbid on Item ID " + itemId +
                                  ". New highest bid is $" + finalHighest + ".";
                PreparedStatement notifStmt = conn.prepareStatement(
                    "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                );
                notifStmt.setInt(1, prevHighestBuyer);
                notifStmt.setString(2, notifMsg);
                notifStmt.executeUpdate();
                notifStmt.close();
            }
        }
        rs.close();
        pstmt.close();

        // 2) Alert buyers whose auto upper limit was JUST exceeded (not already notified)
        // Only notify if their limit is below current bid AND they haven't been notified yet
        String limitSql =
            "SELECT DISTINCT b.buyer_id, b.auto_bid_limit " +
            "FROM Bids b " +
            "WHERE b.item_id = ? " +
            "  AND b.auto_bid_limit IS NOT NULL " +
            "  AND b.auto_bid_limit < ? " +
            "  AND NOT EXISTS (" +
            "    SELECT 1 FROM Notifications n " +
            "    WHERE n.user_id = b.buyer_id " +
            "      AND n.message LIKE CONCAT('%auto-bid upper limit%Item ID ', ?, '%')" +
            "  )";
        pstmt = conn.prepareStatement(limitSql);
        pstmt.setInt(1, itemId);
        pstmt.setBigDecimal(2, finalHighest);
        pstmt.setInt(3, itemId);
        rs = pstmt.executeQuery();

        while (rs.next()) {
            int limitBuyerId = rs.getInt("buyer_id");
            java.math.BigDecimal limitVal = rs.getBigDecimal("auto_bid_limit");
            String notifMsg = "Your auto-bid upper limit of $" + limitVal +
                              " was exceeded on Item ID " + itemId +
                              ". Current highest bid is $" + finalHighest + ".";
            PreparedStatement notifStmt = conn.prepareStatement(
                "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
            );
            notifStmt.setInt(1, limitBuyerId);
            notifStmt.setString(2, notifMsg);
            notifStmt.executeUpdate();
            notifStmt.close();
        }
        rs.close();
        pstmt.close();

        response.sendRedirect("itemDetails.jsp?item_id=" + itemId + "&success=bid_placed");
    } catch (Exception e) {
        out.println("<h3>Error placing bid:</h3>");
        out.println("<p>" + e.getMessage() + "</p>");
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception e) {}
        if (pstmt != null) try { pstmt.close(); } catch (Exception e) {}
        if (conn != null) {
            ApplicationDB db = new ApplicationDB();
            db.closeConnection(conn);
        }
    }
%>
