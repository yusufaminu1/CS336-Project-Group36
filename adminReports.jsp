<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB"%>
<!DOCTYPE html>
<html>
<head>
    <title>Admin - Sales Reports</title>
    <style>
        body { font-family: Arial; margin: 20px; }
        .report-section { margin: 30px 0; padding: 20px; background: #f9f9f9; border-radius: 5px; }
        table { border-collapse: collapse; width: 100%; margin-top: 10px; }
        th, td { border: 1px solid #ddd; padding: 12px; text-align: left; }
        th { background-color: #2196F3; color: white; }
        h2 { color: #2196F3; }
        .summary { font-size: 20px; font-weight: bold; color: #4CAF50; }
    </style>
</head>
<body>
    <h1>Sales Reports</h1>

<%
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();
%>

    <!-- Total Earnings Report -->
    <div class="report-section">
        <h2>Total Earnings Summary</h2>
<%
        String totalSql = "SELECT COALESCE(SUM(b.bid_amount), 0) as total_earnings, " +
                        "COUNT(DISTINCT i.item_id) as total_items_sold, " +
                        "COUNT(DISTINCT b.buyer_id) as total_buyers " +
                        "FROM Items i JOIN Bids b ON i.item_id = b.item_id " +
                        "WHERE i.end_date <= NOW() AND b.bid_amount >= COALESCE(i.min_price, 0) " +
                        "AND b.bid_amount = (SELECT MAX(bid_amount) FROM Bids WHERE item_id = i.item_id)";

        pstmt = conn.prepareStatement(totalSql);
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
            java.math.BigDecimal total = rs.getBigDecimal("total_earnings");
            if (total == null) {
                total = java.math.BigDecimal.ZERO;
            }
        %>
            <p class="summary">Total Earnings: $<%= String.format("%.2f", total) %></p>
            <p>Total Items Sold: <%= rs.getInt("total_items_sold") %></p>
            <p>Total Unique Buyers: <%= rs.getInt("total_buyers") %></p>
        <%
        }
        rs.close();
        pstmt.close();
%>
    </div>

    <!-- Earnings Per Item -->
    <div class="report-section">
        <h2>Earnings Per Item</h2>
        <table>
            <tr>
                <th>Item ID</th>
                <th>Title</th>
                <th>Brand</th>
                <th>Model</th>
                <th>Final Price</th>
                <th>Seller</th>
            </tr>
<%
        String itemSql = "SELECT i.item_id, i.title, i.brand, i.model, MAX(b.bid_amount) as final_price, " +
                        "i.seller_id, u.username as seller_name " +
                        "FROM Items i JOIN Bids b ON i.item_id = b.item_id " +
                        "JOIN Users u ON i.seller_id = u.user_id " +
                        "WHERE i.end_date <= NOW() AND b.bid_amount >= COALESCE(i.min_price, 0) " +
                        "GROUP BY i.item_id HAVING MAX(b.bid_amount) = " +
                        "(SELECT MAX(bid_amount) FROM Bids WHERE item_id = i.item_id) " +
                        "ORDER BY final_price DESC";
        
        pstmt = conn.prepareStatement(itemSql);
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
%>
            <tr>
                <td><%= rs.getInt("item_id") %></td>
                <td><%= rs.getString("title") %></td>
                <td><%= rs.getString("brand") %></td>
                <td><%= rs.getString("model") %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("final_price")) %></td>
                <td><%= rs.getString("seller_name") %></td>
            </tr>
<%
        }
        rs.close();
        pstmt.close();
%>
        </table>
    </div>

    <!-- Earnings Per Item Type (Brand) -->
    <div class="report-section">
        <h2>Earnings Per Item Type (Brand)</h2>
        <table>
            <tr>
                <th>Brand</th>
                <th>Items Sold</th>
                <th>Total Earnings</th>
                <th>Average Price</th>
            </tr>
<%
        String typeSql = "SELECT i.brand as item_type, COUNT(DISTINCT i.item_id) as items_sold, " +
                        "SUM(max_bid.final_price) as total_earnings, AVG(max_bid.final_price) as avg_price " +
                        "FROM Items i JOIN (SELECT item_id, MAX(bid_amount) as final_price FROM Bids GROUP BY item_id) max_bid " +
                        "ON i.item_id = max_bid.item_id " +
                        "WHERE i.end_date <= NOW() AND max_bid.final_price >= COALESCE(i.min_price, 0) " +
                        "GROUP BY i.brand ORDER BY total_earnings DESC";
        
        pstmt = conn.prepareStatement(typeSql);
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
%>
            <tr>
                <td><%= rs.getString("item_type") %></td>
                <td><%= rs.getInt("items_sold") %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("total_earnings")) %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("avg_price")) %></td>
            </tr>
<%
        }
        rs.close();
        pstmt.close();
%>
        </table>
    </div>

    <!-- Best Buyers -->
    <div class="report-section">
        <h2>Best Buyers (Top 10)</h2>
        <table>
            <tr>
                <th>Username</th>
                <th>Name</th>
                <th>Items Won</th>
                <th>Total Spent</th>
            </tr>
<%
        String buyerSql = "SELECT u.user_id, u.username, u.name, u.email, COUNT(DISTINCT won.item_id) as items_won, " +
                         "SUM(won.winning_bid) as total_spent FROM Users u " +
                         "JOIN (SELECT b.buyer_id, b.item_id, MAX(b.bid_amount) as winning_bid FROM Bids b " +
                         "JOIN Items i ON b.item_id = i.item_id WHERE i.end_date <= NOW() " +
                         "AND b.bid_amount = (SELECT MAX(bid_amount) FROM Bids WHERE item_id = b.item_id) " +
                         "GROUP BY b.buyer_id, b.item_id) won ON u.user_id = won.buyer_id " +
                         "GROUP BY u.user_id ORDER BY total_spent DESC LIMIT 10";
        
        pstmt = conn.prepareStatement(buyerSql);
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
%>
            <tr>
                <td><%= rs.getString("username") %></td>
                <td><%= rs.getString("name") %></td>
                <td><%= rs.getInt("items_won") %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("total_spent")) %></td>
            </tr>
<%
        }
        rs.close();
        pstmt.close();
%>
        </table>
    </div>

    <!-- Earnings Per User (Seller) -->
    <div class="report-section">
        <h2>Earnings Per User (Sellers)</h2>
        <table>
            <tr>
                <th>Username</th>
                <th>Name</th>
                <th>Items Sold</th>
                <th>Total Earnings</th>
                <th>Average Sale Price</th>
            </tr>
<%
        String sellerSql = "SELECT u.username, u.name, COUNT(DISTINCT i.item_id) as items_sold, " +
                          "SUM(max_bid.final_price) as total_earnings, AVG(max_bid.final_price) as avg_price " +
                          "FROM Users u " +
                          "JOIN Items i ON u.user_id = i.seller_id " +
                          "JOIN (SELECT item_id, MAX(bid_amount) as final_price FROM Bids GROUP BY item_id) max_bid " +
                          "ON i.item_id = max_bid.item_id " +
                          "WHERE i.end_date <= NOW() AND max_bid.final_price >= COALESCE(i.min_price, 0) " +
                          "GROUP BY u.user_id " +
                          "ORDER BY total_earnings DESC";
        
        pstmt = conn.prepareStatement(sellerSql);
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
%>
            <tr>
                <td><%= rs.getString("username") %></td>
                <td><%= rs.getString("name") %></td>
                <td><%= rs.getInt("items_sold") %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("total_earnings")) %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("avg_price")) %></td>
            </tr>
<%
        }
        rs.close();
        pstmt.close();
%>
        </table>
    </div>

    <!-- Best Selling Items -->
    <div class="report-section">
        <h2>Best-Selling Items (Top 10)</h2>
        <table>
            <tr>
                <th>Item ID</th>
                <th>Title</th>
                <th>Brand</th>
                <th>Model</th>
                <th>Total Bids</th>
                <th>Final Price</th>
                <th>Unique Bidders</th>
            </tr>
<%
        String bestSql = "SELECT i.item_id, i.title, i.brand, i.model, i.year, COUNT(b.bid_id) as total_bids, " +
                        "MAX(b.bid_amount) as final_price, COUNT(DISTINCT b.buyer_id) as unique_bidders " +
                        "FROM Items i JOIN Bids b ON i.item_id = b.item_id " +
                        "WHERE i.end_date <= NOW() GROUP BY i.item_id " +
                        "ORDER BY total_bids DESC, final_price DESC LIMIT 10";
        
        pstmt = conn.prepareStatement(bestSql);
        rs = pstmt.executeQuery();
        
        while (rs.next()) {
%>
            <tr>
                <td><%= rs.getInt("item_id") %></td>
                <td><%= rs.getString("title") %></td>
                <td><%= rs.getString("brand") %></td>
                <td><%= rs.getString("model") %></td>
                <td><%= rs.getInt("total_bids") %></td>
                <td>$<%= String.format("%.2f", rs.getBigDecimal("final_price")) %></td>
                <td><%= rs.getInt("unique_bidders") %></td>
            </tr>
<%
        }
        rs.close();
        pstmt.close();
%>
        </table>
    </div>

<%
    } catch (Exception e) {
        out.println("<p>Error generating reports: " + e.getMessage() + "</p>");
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

<div style="text-align: center; margin: 30px 0;">
    <a href="adminDashboard.jsp" style="padding: 12px 30px; background-color: #6c757d; color: white; text-decoration: none; border-radius: 4px; font-size: 16px;">← Back to Dashboard</a>
</div>

</body>
</html>
