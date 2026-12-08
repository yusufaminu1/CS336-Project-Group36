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
        int itemId = Integer.parseInt(request.getParameter("item_id"));
        
        Connection conn = null;
        PreparedStatement pstmt = null;
        
        try {
            ApplicationDB dao = new ApplicationDB();
            conn = dao.getConnection();
            
            // Delete all bids for this item first (foreign key constraint)
            String deleteBidsQuery = "DELETE FROM Bids WHERE item_id = ?";
            pstmt = conn.prepareStatement(deleteBidsQuery);
            pstmt.setInt(1, itemId);
            pstmt.executeUpdate();
            pstmt.close();
            
            // Delete the item
            String deleteItemQuery = "DELETE FROM Items WHERE item_id = ?";
            pstmt = conn.prepareStatement(deleteItemQuery);
            pstmt.setInt(1, itemId);
            int rows = pstmt.executeUpdate();
            
            if (rows > 0) {
                message = "Auction deleted successfully along with all associated bids!";
            } else {
                message = "Error: Auction not found.";
            }
        } catch (SQLException e) {
            message = "Error deleting auction: " + e.getMessage();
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
    <title>Remove Auctions</title>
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
        .warning {
            background-color: #fff3cd;
            color: #856404;
            border-color: #ffeaa7;
            margin: 20px 0;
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
        .badge-active {
            background-color: #28a745;
            color: white;
        }
        .badge-ended {
            background-color: #6c757d;
            color: white;
        }
    </style>
</head>
<body>
    <div class="container">
        <h2>Remove Auctions</h2>
        
        <div class="warning">
            <strong>⚠️ Warning:</strong> Deleting an auction will also remove all bids associated with it. This action cannot be undone.
        </div>
        
        <% if (!message.isEmpty()) { %>
            <div class="message <%= message.contains("Error") ? "error" : "" %>">
                <%= message %>
            </div>
        <% } %>
        
        <!-- Search Form -->
        <div class="search-section">
            <h3>Search Auctions</h3>
            <form method="get" action="removeAuctions.jsp">
                <div class="form-group">
                    <label for="searchTitle">Item Title:</label>
                    <input type="text" id="searchTitle" name="searchTitle" 
                           value="<%= request.getParameter("searchTitle") != null ? request.getParameter("searchTitle") : "" %>" 
                           placeholder="Search by title...">
                </div>
                <div class="form-group">
                    <label for="searchSeller">Seller Username:</label>
                    <input type="text" id="searchSeller" name="searchSeller" 
                           value="<%= request.getParameter("searchSeller") != null ? request.getParameter("searchSeller") : "" %>" 
                           placeholder="Search by seller username...">
                </div>
                <button type="submit">Search</button>
            </form>
        </div>
        
        <!-- Auctions List -->
        <h3>All Auctions</h3>
        <table>
            <thead>
                <tr>
                    <th>Item ID</th>
                    <th>Title</th>
                    <th>Brand</th>
                    <th>Seller</th>
                    <th>Current Price</th>
                    <th>Bids</th>
                    <th>End Date</th>
                    <th>Status</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody>
                <%
                    String searchTitle = request.getParameter("searchTitle");
                    String searchSeller = request.getParameter("searchSeller");
                    
                    Connection conn = null;
                    PreparedStatement pstmt = null;
                    ResultSet rs = null;
                    
                    try {
                        ApplicationDB dao = new ApplicationDB();
                        conn = dao.getConnection();
                        
                        StringBuilder query = new StringBuilder(
                            "SELECT i.item_id, i.title, i.brand, i.starting_price, i.end_date, " +
                            "u.username as seller, " +
                            "COALESCE((SELECT MAX(b2.bid_amount) FROM Bids b2 WHERE b2.item_id = i.item_id), i.starting_price) as current_price, " +
                            "(SELECT COUNT(*) FROM Bids WHERE item_id = i.item_id) as bid_count " +
                            "FROM Items i " +
                            "JOIN Sellers s ON i.seller_id = s.user_id " +
                            "JOIN Users u ON s.user_id = u.user_id " +
                            "WHERE 1=1"
                        );
                        
                        if (searchTitle != null && !searchTitle.isEmpty()) {
                            query.append(" AND i.title LIKE ?");
                        }
                        if (searchSeller != null && !searchSeller.isEmpty()) {
                            query.append(" AND u.username LIKE ?");
                        }
                        query.append(" ORDER BY i.end_date DESC");
                        
                        pstmt = conn.prepareStatement(query.toString());
                        
                        int paramIndex = 1;
                        if (searchTitle != null && !searchTitle.isEmpty()) {
                            pstmt.setString(paramIndex++, "%" + searchTitle + "%");
                        }
                        if (searchSeller != null && !searchSeller.isEmpty()) {
                            pstmt.setString(paramIndex++, "%" + searchSeller + "%");
                        }
                        
                        rs = pstmt.executeQuery();
                        
                        while (rs.next()) {
                            int itemId = rs.getInt("item_id");
                            String title = rs.getString("title");
                            String brand = rs.getString("brand");
                            String seller = rs.getString("seller");
                            double currentPrice = rs.getDouble("current_price");
                            int bidCount = rs.getInt("bid_count");
                            Timestamp endDate = rs.getTimestamp("end_date");
                            
                            boolean isActive = endDate.after(new Timestamp(System.currentTimeMillis()));
                %>
                    <tr>
                        <td><%= itemId %></td>
                        <td><%= title %></td>
                        <td><%= brand != null ? brand : "N/A" %></td>
                        <td><%= seller %></td>
                        <td class="price">$<%= String.format("%.2f", currentPrice) %></td>
                        <td><%= bidCount %></td>
                        <td><%= endDate %></td>
                        <td>
                            <span class="badge <%= isActive ? "badge-active" : "badge-ended" %>">
                                <%= isActive ? "Active" : "Ended" %>
                            </span>
                        </td>
                        <td>
                            <form method="post" action="removeAuctions.jsp" style="display: inline;">
                                <input type="hidden" name="action" value="delete">
                                <input type="hidden" name="item_id" value="<%= itemId %>">
                                <button type="submit" class="delete-btn" 
                                        onclick="return confirm('Are you sure you want to delete this auction and all its <%= bidCount %> bids? This action cannot be undone.')">
                                    Delete
                                </button>
                            </form>
                        </td>
                    </tr>
                <%
                        }
                    } catch (Exception e) {
                        out.println("<tr><td colspan='10'>Error loading auctions: " + e.getMessage() + "</td></tr>");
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
