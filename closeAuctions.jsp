<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB, java.math.BigDecimal" %>
<%
    // This page can be called manually or via a scheduled task to close ended auctions
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    int auctionsClosed = 0;
    int winnersNotified = 0;
    
    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();
        
        // Find all auctions that have ended but haven't been processed
        String findEndedQuery = "SELECT i.item_id, i.title, i.min_price, i.seller_id, " +
                               "MAX(b.bid_amount) as highest_bid, " +
                               "(SELECT buyer_id FROM Bids WHERE item_id = i.item_id " +
                               "ORDER BY bid_amount DESC, bid_time ASC LIMIT 1) as winner_id " +
                               "FROM Items i " +
                               "LEFT JOIN Bids b ON i.item_id = b.item_id " +
                               "WHERE i.end_date <= NOW() " +
                               "GROUP BY i.item_id, i.title, i.min_price, i.seller_id";
        
        pstmt = conn.prepareStatement(findEndedQuery);
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
            int itemId = rs.getInt("item_id");
            String title = rs.getString("title");
            BigDecimal minPrice = rs.getBigDecimal("min_price");
            int sellerId = rs.getInt("seller_id");
            BigDecimal highestBid = rs.getBigDecimal("highest_bid");
            Integer winnerId = rs.getObject("winner_id") != null ? rs.getInt("winner_id") : null;
            
            auctionsClosed++;
            
            // Determine if there's a winner based on reserve price
            boolean hasWinner = false;
            boolean reserveMet = true;
            String notificationMsg = "";
            
            if (winnerId != null && highestBid != null) {
                // Check if reserve price (min_price) is set
                if (minPrice != null && highestBid.compareTo(minPrice) < 0) {
                    // Highest bid is below reserve - no winner
                    notificationMsg = "The auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                                    "Your bid of $" + highestBid + " did not meet the reserve price. No winner was declared.";
                    hasWinner = false;
                    reserveMet = false;
                } else {
                    // No reserve or bid meets/exceeds reserve - declare winner
                    notificationMsg = "Congratulations! You won the auction for '" + title + "' (Item ID: " + itemId + ") " +
                                    "with your bid of $" + highestBid + "!";
                    hasWinner = true;
                    reserveMet = true;
                }
                
                // Record the auction result in Auction_Winners table
                PreparedStatement winnerStmt = conn.prepareStatement(
                    "INSERT INTO Auction_Winners (item_id, winner_id, winning_bid, reserve_met) VALUES (?, ?, ?, ?) " +
                    "ON DUPLICATE KEY UPDATE winner_id = VALUES(winner_id), winning_bid = VALUES(winning_bid), reserve_met = VALUES(reserve_met)"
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
                
                // Send notification to the highest bidder
                PreparedStatement notifStmt = conn.prepareStatement(
                    "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                );
                notifStmt.setInt(1, winnerId);
                notifStmt.setString(2, notificationMsg);
                notifStmt.executeUpdate();
                notifStmt.close();
                winnersNotified++;
                
                // Notify seller about auction result
                String sellerMsg = "";
                if (hasWinner) {
                    sellerMsg = "Your auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                              "Winner's bid: $" + highestBid + ".";
                } else {
                    sellerMsg = "Your auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                              "The reserve price was not met. No sale occurred.";
                }
                
                PreparedStatement sellerNotifStmt = conn.prepareStatement(
                    "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                );
                sellerNotifStmt.setInt(1, sellerId);
                sellerNotifStmt.setString(2, sellerMsg);
                sellerNotifStmt.executeUpdate();
                sellerNotifStmt.close();
                
                // Notify other bidders that auction ended
                PreparedStatement otherBiddersStmt = conn.prepareStatement(
                    "SELECT DISTINCT buyer_id FROM Bids WHERE item_id = ? AND buyer_id != ?"
                );
                otherBiddersStmt.setInt(1, itemId);
                otherBiddersStmt.setInt(2, winnerId);
                ResultSet otherBiddersRs = otherBiddersStmt.executeQuery();
                
                while (otherBiddersRs.next()) {
                    int otherBuyerId = otherBiddersRs.getInt("buyer_id");
                    String otherMsg = "The auction for '" + title + "' (Item ID: " + itemId + ") has ended. " +
                                    "You were outbid. Final winning bid: $" + highestBid + ".";
                    
                    PreparedStatement otherNotifStmt = conn.prepareStatement(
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
                PreparedStatement sellerNotifStmt = conn.prepareStatement(
                    "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                );
                sellerNotifStmt.setInt(1, sellerId);
                sellerNotifStmt.setString(2, sellerMsg);
                sellerNotifStmt.executeUpdate();
                sellerNotifStmt.close();
                
                // Record no winner in Auction_Winners table
                PreparedStatement noWinnerStmt = conn.prepareStatement(
                    "INSERT INTO Auction_Winners (item_id, winner_id, winning_bid, reserve_met) VALUES (?, NULL, NULL, FALSE) " +
                    "ON DUPLICATE KEY UPDATE winner_id = NULL, winning_bid = NULL, reserve_met = FALSE"
                );
                noWinnerStmt.setInt(1, itemId);
                noWinnerStmt.executeUpdate();
                noWinnerStmt.close();
            }
        }
        
        rs.close();
        pstmt.close();
        
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Close Auctions</title>
    <style>
        body { font-family: Arial, sans-serif; background: #f0f0f0; margin: 0; padding: 20px; }
        .container { max-width: 600px; margin: 40px auto; background: #fff; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h2 { color: #28a745; }
        .success { background: #d4edda; color: #155724; padding: 15px; border-radius: 4px; margin: 20px 0; }
        .back-btn { display: inline-block; margin-top: 20px; padding: 10px 20px; background: #6c757d; color: #fff; text-decoration: none; border-radius: 4px; }
    </style>
</head>
<body>
    <div class="container">
        <h2>Auction Closure Process</h2>
        <div class="success">
            <p><strong>✓ Process Complete</strong></p>
            <p>Auctions processed: <%= auctionsClosed %></p>
            <p>Notifications sent: <%= winnersNotified %></p>
        </div>
        <a href="welcome.jsp" class="back-btn">← Back to Dashboard</a>
    </div>
</body>
</html>
<%
    } catch (Exception e) {
        out.println("<h3>Error processing auctions:</h3>");
        out.println("<p>" + e.getMessage() + "</p>");
        e.printStackTrace();
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception e) {}
        if (pstmt != null) try { pstmt.close(); } catch (Exception e) {}
        if (conn != null) { new ApplicationDB().closeConnection(conn); }
    }
%>
