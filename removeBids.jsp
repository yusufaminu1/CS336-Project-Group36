<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*"%>
<%@ page import="com.cs336.pkg.ApplicationDB"%>
<%
    // Check if user is logged in and is a Customer Rep
    if (session.getAttribute("loggedIn") == null || 
        !"Customer_Rep".equalsIgnoreCase((String) session.getAttribute("userType"))) {
        response.sendRedirect("index.jsp");
        return;
    }
    
    String action = request.getParameter("action");
    String message = "";
    
    // Handle delete operation
    if ("delete".equals(action)) {
        int bidId = Integer.parseInt(request.getParameter("bid_id"));
        
        Connection conn = null;
        PreparedStatement pstmt = null;
        
        try {
            ApplicationDB dao = new ApplicationDB();
            conn = dao.getConnection();
            
            // No need to update current_bid_id, as it does not exist. Winning bid will be determined dynamically.
            
            // Delete the bid
            String deleteQuery = "DELETE FROM Bids WHERE bid_id = ?";
            pstmt = conn.prepareStatement(deleteQuery);
            pstmt.setInt(1, bidId);
            int rows = pstmt.executeUpdate();
            
            if (rows > 0) {
                message = "Bid deleted successfully!";
            } else {
                message = "Error: Bid not found.";
            }
        } catch (SQLException e) {
            message = "Error deleting bid: " + e.getMessage();
        } finally {
            if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
            if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Remove Bids</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .container {
            max-width: 1400px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 { color: #0066cc; }
        .message {
            padding: 15px;
            margin: 20px 0;
            border-radius: 4px;
            background-color: #d4edda;
            color: #155724;
            border: 1px solid #c3e6cb;
        }
        .error {
            background-color: #f8d7da;
            color: #721c24;
            border-color: #f5c6cb;
        }
        .search-section {
            background-color: #f8f9fa;
            padding: 20px;
            margin: 20px 0;
            border-radius: 4px;
        }
        .form-group {
            margin-bottom: 15px;
        }
        label {
            display: block;
            margin-bottom: 5px;
            font-weight: bold;
        }
        input[type="text"], input[type="number"] {
            width: 100%;
            padding: 10px;
            border: 1px solid #ddd;
            border-radius: 4px;
            box-sizing: border-box;
        }
        button {
            padding: 10px 20px;
            background-color: #007bff;
            color: white;
            border: none;
            border-radius: 4px;
            cursor: pointer;
        }
        button:hover { background-color: #0056b3; }
        table {
            width: 100%;
            border-collapse: collapse;
            margin-top: 20px;
        }
        th, td {
            padding: 12px;
            text-align: left;
            border-bottom: 1px solid #ddd;
        }
        th {
            background-color: #007bff;
            color: white;
        }
        tr:hover { background-color: #f5f5f5; }
        .delete-btn {
            padding: 5px 15px;
            background-color: #dc3545;
            color: white;
            border: none;
            border-radius: 4px;
            cursor: pointer;
        }
        .delete-btn:hover { background-color: #c82333; }
        .back-btn {
            display: inline-block;
            margin-top: 20px;
            padding: 10px 20px;
            background-color: #6c757d;
            color: white;
            text-decoration: none;
            border-radius: 4px;
        }
        .back-btn:hover { background-color: #5a6268; }
        .price { color: #28a745; font-weight: bold; }
        .badge {
            padding: 4px 8px;
            border-radius: 4px;
            font-size: 12px;
            font-weight: bold;
        }
        .badge-winning {
            background-color: #28a745;
            color: white;
        }
        .badge-outbid {
            background-color: #ffc107;
            color: black;
        }
    </style>
</head>
<body>
    <div class="container">
        <h2>Remove Bids</h2>
        
        <% if (!message.isEmpty()) { %>
            <div class="message <%= message.contains("Error") ? "error" : "" %>">
                <%= message %>
            </div>
        <% } %>
        
        <!-- Search Form -->
        <div class="search-section">
            <h3>Search Bids</h3>
            <form method="get" action="removeBids.jsp">
                <div class="form-group">
                    <label for="searchItemId">Item ID:</label>
                    <input type="number" id="searchItemId" name="searchItemId" 
                           value="<%= request.getParameter("searchItemId") != null ? request.getParameter("searchItemId") : "" %>" 
                           placeholder="Search by item ID...">
                </div>
                <div class="form-group">
                    <label for="searchUsername">Bidder Username:</label>
                    <input type="text" id="searchUsername" name="searchUsername" 
                           value="<%= request.getParameter("searchUsername") != null ? request.getParameter("searchUsername") : "" %>" 
                           placeholder="Search by bidder username...">
                </div>
                <button type="submit">Search</button>
            </form>
        </div>
        
        <!-- Bids List -->
        <h3>All Bids</h3>
        <table>
            <thead>
                <tr>
                    <th>Bid ID</th>
                    <th>Item ID</th>
                    <th>Item Title</th>
                    <th>Bidder</th>
                    <th>Bid Amount</th>
                    <th>Bid Time</th>
                    <th>Status</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody>
                <%
                    String searchItemId = request.getParameter("searchItemId");
                    String searchUsername = request.getParameter("searchUsername");
                    
                    Connection conn = null;
                    PreparedStatement pstmt = null;
                    ResultSet rs = null;
                    
                    try {
                        ApplicationDB dao = new ApplicationDB();
                        conn = dao.getConnection();
                        
                        StringBuilder query = new StringBuilder(
                            "SELECT b.bid_id, b.item_id, b.bid_amount, b.bid_time, " +
                            "i.title, " +
                            "u.username, " +
                            "(SELECT MAX(b2.bid_amount) FROM Bids b2 WHERE b2.item_id = b.item_id) as max_bid_amount " +
                            "FROM Bids b " +
                            "JOIN Items i ON b.item_id = i.item_id " +
                            "JOIN Buyers buy ON b.buyer_id = buy.user_id " +
                            "JOIN Users u ON buy.user_id = u.user_id " +
                            "WHERE 1=1"
                        );
                        
                        if (searchItemId != null && !searchItemId.isEmpty()) {
                            query.append(" AND b.item_id = ?");
                        }
                        if (searchUsername != null && !searchUsername.isEmpty()) {
                            query.append(" AND u.username LIKE ?");
                        }
                        query.append(" ORDER BY b.bid_time DESC LIMIT 100");
                        
                        pstmt = conn.prepareStatement(query.toString());
                        
                        int paramIndex = 1;
                        if (searchItemId != null && !searchItemId.isEmpty()) {
                            pstmt.setInt(paramIndex++, Integer.parseInt(searchItemId));
                        }
                        if (searchUsername != null && !searchUsername.isEmpty()) {
                            pstmt.setString(paramIndex++, "%" + searchUsername + "%");
                        }
                        
                        rs = pstmt.executeQuery();
                        
                        while (rs.next()) {
                            int bidId = rs.getInt("bid_id");
                            int itemId = rs.getInt("item_id");
                            double bidAmount = rs.getDouble("bid_amount");
                            Timestamp bidTime = rs.getTimestamp("bid_time");
                            String title = rs.getString("title");
                            String username = rs.getString("username");
                            double maxBidAmount = rs.getDouble("max_bid_amount");
                            boolean isWinning = bidAmount == maxBidAmount;
                %>
                    <tr>
                        <td><%= bidId %></td>
                        <td><%= itemId %></td>
                        <td><%= title %></td>
                        <td><%= username %></td>
                        <td class="price">$<%= String.format("%.2f", bidAmount) %></td>
                        <td><%= bidTime %></td>
                        <td>
                            <span class="badge <%= isWinning ? "badge-winning" : "badge-outbid" %>">
                                <%= isWinning ? "Winning" : "Outbid" %>
                            </span>
                        </td>
                        <td>
                            <form method="post" action="removeBids.jsp" style="display: inline;">
                                <input type="hidden" name="action" value="delete">
                                <input type="hidden" name="bid_id" value="<%= bidId %>">
                                <button type="submit" class="delete-btn" 
                                        onclick="return confirm('Are you sure you want to delete this bid? This action cannot be undone.')">
                                    Delete
                                </button>
                            </form>
                        </td>
                    </tr>
                <%
                        }
                    } catch (Exception e) {
                        out.println("<tr><td colspan='8'>Error loading bids: " + e.getMessage() + "</td></tr>");
                    } finally {
                        if (rs != null) try { rs.close(); } catch (SQLException e) {}
                        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
                        if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
                    }
                %>
            </tbody>
        </table>
        
        <a href="repDashboard.jsp" class="back-btn">← Back to Dashboard</a>
    </div>
</body>
</html>
