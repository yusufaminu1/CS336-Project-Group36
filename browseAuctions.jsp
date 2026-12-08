<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB"%>
<%-- Automatically close ended auctions --%>
<jsp:include page="autoCloseAuctions.jsp" />
<!DOCTYPE html>
<html>
<head>
    <title>Browse Auctions</title>
    <style>
        body { font-family: Arial; margin: 20px; }
        table { border-collapse: collapse; width: 100%; margin-top: 20px; }
        th, td { border: 1px solid #ddd; padding: 12px; text-align: left; }
        th { background-color: #4CAF50; color: white; }
        tr:hover { background-color: #f5f5f5; }
        .filters { margin-bottom: 20px; padding: 15px; background: #f9f9f9; border-radius: 5px; }
        input, select { padding: 8px; margin: 5px; }
        button { padding: 10px 20px; background: #4CAF50; color: white; border: none; cursor: pointer; }
        .status-active { color: green; font-weight: bold; }
        .status-ended { color: red; }
        .back-btn { display: inline-block; margin-top: 20px; padding: 10px 20px; background: #6c757d; color: white; text-decoration: none; border-radius: 4px; }
        .back-btn:hover { background: #5a6268; }
    </style>
</head>
<body>
    <h1>Browse Auctions</h1>
    
    <div class="filters">
        <form method="get" action="browseAuctions.jsp">
            <input type="text" name="search_title" placeholder="Search by title" value="<%= request.getParameter("search_title") != null ? request.getParameter("search_title") : "" %>">
            <input type="text" name="search_brand" placeholder="Brand" value="<%= request.getParameter("search_brand") != null ? request.getParameter("search_brand") : "" %>">
            <input type="text" name="search_model" placeholder="Model" value="<%= request.getParameter("search_model") != null ? request.getParameter("search_model") : "" %>">
            <input type="number" name="search_year" placeholder="Year" value="<%= request.getParameter("search_year") != null ? request.getParameter("search_year") : "" %>">
            <input type="text" name="search_color" placeholder="Color" value="<%= request.getParameter("search_color") != null ? request.getParameter("search_color") : "" %>">
            <br>
            <input type="text" name="search_buyer" placeholder="Filter by Buyer Username" value="<%= request.getParameter("search_buyer") != null ? request.getParameter("search_buyer") : "" %>">
            <input type="text" name="search_seller" placeholder="Filter by Seller Username" value="<%= request.getParameter("search_seller") != null ? request.getParameter("search_seller") : "" %>">
            <select name="sort_by">
                <option value="end_date">Sort by: End Date</option>
                <option value="price_high">Price: High to Low</option>
                <option value="price_low">Price: Low to High</option>
                <option value="brand">Brand</option>
            </select>
            <button type="submit">Search</button>
        </form>
    </div>

    <table>
        <tr>
            <th>Item ID</th>
            <th>Title</th>
            <th>Brand</th>
            <th>Model</th>
            <th>Year</th>
            <th>Current Price</th>
            <th>Bidders</th>
            <th>Seller</th>
            <th>End Date</th>
            <th>Status</th>
            <th>Action</th>
        </tr>
<%
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;

    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();

        // Get search parameters
        String searchTitle = request.getParameter("search_title");
        String searchBrand = request.getParameter("search_brand");
        String searchModel = request.getParameter("search_model");
        String searchYear = request.getParameter("search_year");
        String searchColor = request.getParameter("search_color");
        String searchBuyer = request.getParameter("search_buyer");
        String searchSeller = request.getParameter("search_seller");
        String sortBy = request.getParameter("sort_by");

        // Build query with filters
        StringBuilder sql = new StringBuilder(
            "SELECT i.item_id, i.title, i.description, i.brand, i.model, i.year, i.starting_price, i.end_date, " +
            "COALESCE(MAX(b.bid_amount), i.starting_price) as current_price, " +
            "COUNT(DISTINCT b.buyer_id) as total_bidders, " +
            "CASE WHEN i.end_date > NOW() THEN 'ACTIVE' ELSE 'ENDED' END as status, " +
            "seller_u.username as seller_name " +
            "FROM Items i " +
            "LEFT JOIN Bids b ON i.item_id = b.item_id " +
            "JOIN Users seller_u ON i.seller_id = seller_u.user_id "
        );
        
        // Add buyer filter if specified
        if (searchBuyer != null && !searchBuyer.isEmpty()) {
            sql.append("JOIN Bids buyer_b ON i.item_id = buyer_b.item_id " +
                      "JOIN Users buyer_u ON buyer_b.buyer_id = buyer_u.user_id ");
        }
        
        sql.append("WHERE 1=1");

        if (searchTitle != null && !searchTitle.isEmpty()) {
            sql.append(" AND i.title LIKE ?");
        }
        if (searchBrand != null && !searchBrand.isEmpty()) {
            sql.append(" AND i.brand LIKE ?");
        }
        if (searchModel != null && !searchModel.isEmpty()) {
            sql.append(" AND i.model LIKE ?");
        }
        if (searchYear != null && !searchYear.isEmpty()) {
            sql.append(" AND i.year = ?");
        }
        if (searchColor != null && !searchColor.isEmpty()) {
            sql.append(" AND i.color LIKE ?");
        }
        if (searchBuyer != null && !searchBuyer.isEmpty()) {
            sql.append(" AND buyer_u.username LIKE ?");
        }
        if (searchSeller != null && !searchSeller.isEmpty()) {
            sql.append(" AND seller_u.username LIKE ?");
        }

        sql.append(" GROUP BY i.item_id");

        // Add sorting
        if ("price_high".equals(sortBy)) {
            sql.append(" ORDER BY current_price DESC");
        } else if ("price_low".equals(sortBy)) {
            sql.append(" ORDER BY current_price ASC");
        } else if ("brand".equals(sortBy)) {
            sql.append(" ORDER BY i.brand, i.model");
        } else {
            sql.append(" ORDER BY i.end_date ASC");
        }

        pstmt = conn.prepareStatement(sql.toString());

        // Set parameters
        int paramIndex = 1;
        if (searchTitle != null && !searchTitle.isEmpty()) {
            pstmt.setString(paramIndex++, "%" + searchTitle + "%");
        }
        if (searchBrand != null && !searchBrand.isEmpty()) {
            pstmt.setString(paramIndex++, "%" + searchBrand + "%");
        }
        if (searchModel != null && !searchModel.isEmpty()) {
            pstmt.setString(paramIndex++, "%" + searchModel + "%");
        }
        if (searchYear != null && !searchYear.isEmpty()) {
            pstmt.setInt(paramIndex++, Integer.parseInt(searchYear));
        }
        if (searchColor != null && !searchColor.isEmpty()) {
            pstmt.setString(paramIndex++, "%" + searchColor + "%");
        }
        if (searchBuyer != null && !searchBuyer.isEmpty()) {
            pstmt.setString(paramIndex++, "%" + searchBuyer + "%");
        }
        if (searchSeller != null && !searchSeller.isEmpty()) {
            pstmt.setString(paramIndex++, "%" + searchSeller + "%");
        }

        rs = pstmt.executeQuery();

        while (rs.next()) {
            int itemId = rs.getInt("item_id");
            String status = rs.getString("status");
%>
        <tr>
            <td><%= itemId %></td>
            <td><%= rs.getString("title") %></td>
            <td><%= rs.getString("brand") %></td>
            <td><%= rs.getString("model") %></td>
            <td><%= rs.getInt("year") %></td>
            <td>$<%= String.format("%.2f", rs.getBigDecimal("current_price")) %></td>
            <td><%= rs.getInt("total_bidders") %></td>
            <td><%= rs.getString("seller_name") %></td>
            <td><%= rs.getTimestamp("end_date") %></td>
            <td class="<%= status.equals("ACTIVE") ? "status-active" : "status-ended" %>"><%= status %></td>
            <td>
                <a href="itemDetails.jsp?item_id=<%= itemId %>">View Details</a>
            </td>
        </tr>
<%
        }
    } catch (Exception e) {
        out.println("<tr><td colspan='11'>Error: " + e.getMessage() + "</td></tr>");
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
    
    <a href="welcome.jsp" class="back-btn">← Back to Dashboard</a>
</body>
</html>
