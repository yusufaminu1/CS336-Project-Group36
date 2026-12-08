<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB"%>
<%
    if (session.getAttribute("loggedIn") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
    Integer sellerId = (Integer) session.getAttribute("user_id");
    String username = (String) session.getAttribute("username");
%>
<!DOCTYPE html>
<html>
<head>
    <title>My Auctions</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .container {
            max-width: 1200px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 {
            color: #9C27B0;
            text-align: center;
        }
        .back-link {
            display: inline-block;
            margin-bottom: 20px;
            color: #2196F3;
            text-decoration: none;
        }
        .back-link:hover {
            text-decoration: underline;
        }
        .create-btn {
            float: right;
            padding: 10px 20px;
            background-color: #FF9800;
            color: white;
            text-decoration: none;
            border-radius: 4px;
        }
        .create-btn:hover {
            background-color: #F57C00;
        }
        table {
            border-collapse: collapse;
            width: 100%;
            margin-top: 20px;
        }
        th, td {
            border: 1px solid #ddd;
            padding: 12px;
            text-align: left;
        }
        th {
            background-color: #9C27B0;
            color: white;
        }
        tr:hover {
            background-color: #f5f5f5;
        }
        .status-active {
            color: green;
            font-weight: bold;
        }
        .status-ended {
            color: red;
        }
        .no-data {
            text-align: center;
            padding: 40px;
            color: #777;
        }
        .stats {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(200px, 1fr));
            gap: 15px;
            margin: 20px 0;
        }
        .stat-card {
            padding: 15px;
            background: #f9f9f9;
            border-left: 4px solid #9C27B0;
            border-radius: 4px;
        }
        .stat-card h4 {
            margin: 0 0 5px 0;
            color: #666;
            font-size: 14px;
        }
        .stat-card p {
            margin: 0;
            font-size: 24px;
            font-weight: bold;
            color: #333;
        }
    </style>
</head>
<body>
    <div class="container">
        <a href="welcome.jsp" class="back-link">← Back to Dashboard</a>
        <a href="createAuction.jsp" class="create-btn">+ Create New Auction</a>
        <div style="clear: both;"></div>
        <h2>My Auctions</h2>
        
<%
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();

        // Get statistics
        String statsSql = "SELECT " +
                         "COUNT(DISTINCT i.item_id) as total_auctions, " +
                         "SUM(CASE WHEN i.end_date > NOW() THEN 1 ELSE 0 END) as active_auctions, " +
                         "SUM(CASE WHEN i.end_date <= NOW() THEN 1 ELSE 0 END) as ended_auctions, " +
                         "COALESCE(SUM(CASE WHEN i.end_date <= NOW() THEN " +
                         "(SELECT MAX(bid_amount) FROM Bids WHERE item_id = i.item_id) ELSE 0 END), 0) as total_revenue " +
                         "FROM Items i " +
                         "WHERE i.seller_id = ?";
        
        pstmt = conn.prepareStatement(statsSql);
        pstmt.setInt(1, sellerId);
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
%>
        <div class="stats">
            <div class="stat-card">
                <h4>Total Auctions</h4>
                <p><%= rs.getInt("total_auctions") %></p>
            </div>
            <div class="stat-card">
                <h4>Active Auctions</h4>
                <p><%= rs.getInt("active_auctions") %></p>
            </div>
            <div class="stat-card">
                <h4>Ended Auctions</h4>
                <p><%= rs.getInt("ended_auctions") %></p>
            </div>
            <div class="stat-card">
                <h4>Total Revenue</h4>
                <p>$<%= String.format("%.2f", rs.getBigDecimal("total_revenue")) %></p>
            </div>
        </div>
<%
        }
        rs.close();
        pstmt.close();
%>
        
        <table>
            <tr>
                <th>Item ID</th>
                <th>Title</th>
                <th>Brand/Model</th>
                <th>Starting Price</th>
                <th>Current Price</th>
                <th>Bidders</th>
                <th>End Date</th>
                <th>Status</th>
                <th>Action</th>
            </tr>
<%
        String sql = "SELECT i.item_id, i.title, i.brand, i.model, i.starting_price, i.end_date, " +
                     "COALESCE(MAX(b.bid_amount), i.starting_price) as current_price, " +
                     "COUNT(DISTINCT b.buyer_id) as total_bidders, " +
                     "CASE WHEN i.end_date > NOW() THEN 'ACTIVE' ELSE 'ENDED' END as status " +
                     "FROM Items i " +
                     "LEFT JOIN Bids b ON i.item_id = b.item_id " +
                     "WHERE i.seller_id = ? " +
                     "GROUP BY i.item_id " +
                     "ORDER BY i.end_date DESC";

        pstmt = conn.prepareStatement(sql);
        pstmt.setInt(1, sellerId);
        rs = pstmt.executeQuery();

        boolean hasData = false;
        while (rs.next()) {
            hasData = true;
            int itemId = rs.getInt("item_id");
            String status = rs.getString("status");
%>
            <tr>
                <td><%= itemId %></td>
                <td><%= rs.getString("title") %></td>
                <td><%= rs.getString("brand") %> <%= rs.getString("model") %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("starting_price")) %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("current_price")) %></td>
                <td><%= rs.getInt("total_bidders") %></td>
                <td><%= rs.getTimestamp("end_date") %></td>
                <td class="<%= status.equals("ACTIVE") ? "status-active" : "status-ended" %>"><%= status %></td>
                <td><a href="itemDetails.jsp?item_id=<%= itemId %>">View Details</a></td>
            </tr>
<%
        }
        
        if (!hasData) {
%>
            <tr>
                <td colspan="9" class="no-data">
                    <p>You haven't created any auctions yet.</p>
                    <p><a href="createAuction.jsp">Create your first auction</a> to start selling!</p>
                </td>
            </tr>
<%
        }

    } catch (Exception e) {
        out.println("<tr><td colspan='9'>Error: " + e.getMessage() + "</td></tr>");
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
        </table>
    </div>
</body>
</html>
