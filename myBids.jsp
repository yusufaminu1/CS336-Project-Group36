<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB"%>
<%
    if (session.getAttribute("loggedIn") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
    Integer buyerId = (Integer) session.getAttribute("user_id");
    String username = (String) session.getAttribute("username");
%>
<!DOCTYPE html>
<html>
<head>
    <title>My Bids</title>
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
            color: #2196F3;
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
            background-color: #2196F3;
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
        .winning {
            background-color: #e8f5e9;
        }
        .losing {
            background-color: #ffebee;
        }
        .no-data {
            text-align: center;
            padding: 40px;
            color: #777;
        }
    </style>
</head>
<body>
    <div class="container">
        <a href="welcome.jsp" class="back-link">← Back to Dashboard</a>
        <h2>My Bids</h2>
        
        <table>
            <tr>
                <th>Item</th>
                <th>Brand/Model</th>
                <th>My Highest Bid</th>
                <th>Current Highest Bid</th>
                <th>Status</th>
                <th>End Date</th>
                <th>Position</th>
                <th>Action</th>
            </tr>
<%
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();

        String sql = "SELECT DISTINCT i.item_id, i.title, i.brand, i.model, i.end_date, " +
                     "MAX(b.bid_amount) as buyer_highest_bid, " +
                     "(SELECT MAX(bid_amount) FROM Bids WHERE item_id = i.item_id) as current_highest_bid, " +
                     "CASE WHEN i.end_date > NOW() THEN 'ACTIVE' ELSE 'ENDED' END as status " +
                     "FROM Items i " +
                     "JOIN Bids b ON i.item_id = b.item_id " +
                     "WHERE b.buyer_id = ? " +
                     "GROUP BY i.item_id " +
                     "ORDER BY i.end_date DESC";

        pstmt = conn.prepareStatement(sql);
        pstmt.setInt(1, buyerId);
        rs = pstmt.executeQuery();

        boolean hasData = false;
        while (rs.next()) {
            hasData = true;
            int itemId = rs.getInt("item_id");
            String status = rs.getString("status");
            java.math.BigDecimal myBid = rs.getBigDecimal("buyer_highest_bid");
            java.math.BigDecimal currentBid = rs.getBigDecimal("current_highest_bid");
            boolean isWinning = myBid.compareTo(currentBid) == 0;
            String rowClass = isWinning ? "winning" : "losing";
%>
            <tr class="<%= rowClass %>">
                <td><%= rs.getString("title") %></td>
                <td><%= rs.getString("brand") %> <%= rs.getString("model") %></td>
                <td>$<%= String.format("%.2f", myBid) %></td>
                <td>$<%= String.format("%.2f", currentBid) %></td>
                <td class="<%= status.equals("ACTIVE") ? "status-active" : "status-ended" %>"><%= status %></td>
                <td><%= rs.getTimestamp("end_date") %></td>
                <td>
                    <% if (isWinning) { %>
                        <span style="color: green; font-weight: bold;">✓ Winning</span>
                    <% } else { %>
                        <span style="color: red;">Outbid</span>
                    <% } %>
                </td>
                <td><a href="itemDetails.jsp?item_id=<%= itemId %>">View Details</a></td>
            </tr>
<%
        }
        
        if (!hasData) {
%>
            <tr>
                <td colspan="8" class="no-data">
                    <p>You haven't placed any bids yet.</p>
                    <p><a href="browseAuctions.jsp">Browse Auctions</a> to start bidding!</p>
                </td>
            </tr>
<%
        }

    } catch (Exception e) {
        out.println("<tr><td colspan='8'>Error: " + e.getMessage() + "</td></tr>");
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
