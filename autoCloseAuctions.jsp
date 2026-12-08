<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB, java.math.BigDecimal" %>
<%
    // Automatic auction closing mechanism - silently processes ended auctions
    Connection autoCloseConn = null;
    PreparedStatement autoClosePstmt = null;
    ResultSet autoCloseRs = null;
    
    try {
        ApplicationDB autoCloseDb = new ApplicationDB();
        autoCloseConn = autoCloseDb.getConnection();
        
        // Find all auctions that have ended but haven't been processed yet
        String findEndedQuery = "SELECT i.item_id, i.title, i.min_price, i.seller_id, " +
                               "MAX(b.bid_amount) as highest_bid, " +
                               "(SELECT buyer_id FROM Bids WHERE item_id = i.item_id " +
                               "ORDER BY bid_amount DESC, bid_time ASC LIMIT 1) as winner_id " +
                               "FROM Items i " +
                               "LEFT JOIN Bids b ON i.item_id = b.item_id " +
                               "LEFT JOIN Auction_Winners aw ON i.item_id = aw.item_id " +
                               "WHERE i.end_date <= NOW() AND aw.item_id IS NULL " +
                               "GROUP BY i.item_id, i.title, i.min_price, i.seller_id";
        
        autoClosePstmt = autoCloseConn.prepareStatement(findEndedQuery);
        autoCloseRs = autoClosePstmt.executeQuery();
        
        while (autoCloseRs.next()) {
            int itemId = autoCloseRs.getInt("item_id");
            String title = autoCloseRs.getString("title");
            BigDecimal minPrice = autoCloseRs.getBigDecimal("min_price");
            int sellerId = autoCloseRs.getInt("seller_id");
            BigDecimal highestBid = autoCloseRs.getBigDecimal("highest_bid");
            Integer winnerId = autoCloseRs.getObject("winner_id") != null ? autoCloseRs.getInt("winner_id") : null;
            
            boolean hasWinner = false;
            boolean reserveMet = true;
            
            if (winnerId != null && highestBid != null) {
                // Check if reserve price (min_price) is set
                if (minPrice != null && highestBid.compareTo(minPrice) < 0) {
                    hasWinner = false;
                    reserveMet = false;
                    
                    // Notify highest bidder that reserve wasn't met
                    String notificationMsg = "The auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                                    "Your bid of $" + highestBid + " did not meet the reserve price. No winner was declared.";
                    PreparedStatement notifStmt = autoCloseConn.prepareStatement(
                        "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                    );
                    notifStmt.setInt(1, winnerId);
                    notifStmt.setString(2, notificationMsg);
                    notifStmt.executeUpdate();
                    notifStmt.close();
                } else {
                    hasWinner = true;
                    reserveMet = true;
                    
                    // Notify winner
                    String winnerMsg = "Congratulations! You won the auction for '" + title + "' (Item ID: " + itemId + ") " +
                                    "with your bid of $" + highestBid + "!";
                    PreparedStatement winnerNotifStmt = autoCloseConn.prepareStatement(
                        "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                    );
                    winnerNotifStmt.setInt(1, winnerId);
                    winnerNotifStmt.setString(2, winnerMsg);
                    winnerNotifStmt.executeUpdate();
                    winnerNotifStmt.close();
                }
                
                // Record the auction result in Auction_Winners table
                PreparedStatement winnerStmt = autoCloseConn.prepareStatement(
                    "INSERT INTO Auction_Winners (item_id, winner_id, winning_bid, reserve_met) VALUES (?, ?, ?, ?)"
                );
                winnerStmt.setInt(1, itemId);
                if (hasWinner) {
                    winnerStmt.setInt(2, winnerId);
                    winnerStmt.setBigDecimal(3, highestBid);
                } else {
                    winnerStmt.setNull(2, Types.INTEGER);
                    winnerStmt.setBigDecimal(3, highestBid);
                }
                winnerStmt.setBoolean(4, reserveMet);
                winnerStmt.executeUpdate();
                winnerStmt.close();
                
                // Notify seller about auction result
                String sellerMsg = "";
                if (hasWinner) {
                    sellerMsg = "Your auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                              "Winner's bid: $" + highestBid + ".";
                } else {
                    sellerMsg = "Your auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                              "The reserve price was not met. No sale occurred.";
                }
                
                PreparedStatement sellerNotifStmt = autoCloseConn.prepareStatement(
                    "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                );
                sellerNotifStmt.setInt(1, sellerId);
                sellerNotifStmt.setString(2, sellerMsg);
                sellerNotifStmt.executeUpdate();
                sellerNotifStmt.close();
                
                // Notify other bidders that auction ended
                PreparedStatement otherBiddersStmt = autoCloseConn.prepareStatement(
                    "SELECT DISTINCT buyer_id FROM Bids WHERE item_id = ? AND buyer_id != ?"
                );
                otherBiddersStmt.setInt(1, itemId);
                otherBiddersStmt.setInt(2, winnerId);
                ResultSet otherBiddersRs = otherBiddersStmt.executeQuery();
                
                while (otherBiddersRs.next()) {
                    int otherBuyerId = otherBiddersRs.getInt("buyer_id");
                    String otherMsg = "The auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                                    "You were outbid. Final winning bid: $" + highestBid + ".";
                    
                    PreparedStatement otherNotifStmt = autoCloseConn.prepareStatement(
                        "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                    );
                    otherNotifStmt.setInt(1, otherBuyerId);
                    otherNotifStmt.setString(2, otherMsg);
                    otherNotifStmt.executeUpdate();
                    otherNotifStmt.close();
                }
                otherBiddersRs.close();
                otherBiddersStmt.close();
                
            } else {
                // No bids on this auction
                String sellerMsg = "Your auction for '" + title + "' (Item ID: " + itemId + ") has ended with no bids.";
                PreparedStatement sellerNotifStmt = autoCloseConn.prepareStatement(
                    "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                );
                sellerNotifStmt.setInt(1, sellerId);
                sellerNotifStmt.setString(2, sellerMsg);
                sellerNotifStmt.executeUpdate();
                sellerNotifStmt.close();
                
                // Record no winner in Auction_Winners table
                PreparedStatement noWinnerStmt = autoCloseConn.prepareStatement(
                    "INSERT INTO Auction_Winners (item_id, winner_id, winning_bid, reserve_met) VALUES (?, NULL, NULL, FALSE)"
                );
                noWinnerStmt.setInt(1, itemId);
                noWinnerStmt.executeUpdate();
                noWinnerStmt.close();
            }
        }
        
        autoCloseRs.close();
        autoClosePstmt.close();
        
    } catch (Exception e) {
        // Silently fail - don't disrupt the main page
        // In production, you'd log this error
    } finally {
        if (autoCloseRs != null) try { autoCloseRs.close(); } catch (Exception e) {}
        if (autoClosePstmt != null) try { autoClosePstmt.close(); } catch (Exception e) {}
        if (autoCloseConn != null) try { new ApplicationDB().closeConnection(autoCloseConn); } catch (Exception e) {}
    }
%>
