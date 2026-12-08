<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*"%>
<%@ page import="com.cs336.pkg.ApplicationDB"%>
<%
    // Check if user is logged in and is an Admin
    if (session.getAttribute("loggedIn") == null || 
        !"Admin".equalsIgnoreCase((String) session.getAttribute("userType"))) {
        response.sendRedirect("index.jsp");
        return;
    }
    
    String searchUsername = request.getParameter("searchUsername");
    String filterType = request.getParameter("filterType");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Manage Users</title>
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
        h2 { color: #dc3545; }
        .search-section {
            background-color: #f8f9fa;
            padding: 20px;
            margin: 20px 0;
            border-radius: 4px;
        }
        .search-form {
            display: flex;
            gap: 10px;
            align-items: flex-end;
        }
        .form-group {
            flex: 1;
        }
        label {
            display: block;
            margin-bottom: 5px;
            font-weight: bold;
        }
        input[type="text"], select {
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
        .badge {
            padding: 4px 8px;
            border-radius: 4px;
            font-size: 12px;
            font-weight: bold;
        }
        .badge-buyer { background-color: #28a745; color: white; }
        .badge-seller { background-color: #ffc107; color: black; }
        .badge-admin { background-color: #dc3545; color: white; }
        .badge-rep { background-color: #17a2b8; color: white; }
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
        .stats {
            display: flex;
            gap: 20px;
            margin: 20px 0;
        }
        .stat-card {
            flex: 1;
            padding: 20px;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            color: white;
            border-radius: 8px;
            text-align: center;
        }
        .stat-card h3 { margin: 0 0 10px 0; font-size: 32px; }
        .stat-card p { margin: 0; font-size: 14px; }
    </style>
</head>
<body>
    <div class="container">
        <h2>Manage Users</h2>
        
        <!-- User Statistics -->
        <div class="stats">
            <%
                Connection conn = null;
                PreparedStatement pstmt = null;
                ResultSet rs = null;
                int totalUsers = 0, totalBuyers = 0, totalSellers = 0, totalReps = 0;
                
                try {
                    ApplicationDB dao = new ApplicationDB();
                    conn = dao.getConnection();
                    
                    // Total users
                    pstmt = conn.prepareStatement("SELECT COUNT(*) as count FROM Users WHERE user_type = 'Buyer'");
                    rs = pstmt.executeQuery();
                    if (rs.next()) totalUsers = rs.getInt("count");
                    rs.close(); pstmt.close();
                    
                    // Total buyers
                    pstmt = conn.prepareStatement("SELECT COUNT(*) FROM Buyers");
                    rs = pstmt.executeQuery();
                    if (rs.next()) totalBuyers = rs.getInt(1);
                    rs.close(); pstmt.close();
                    
                    // Total sellers
                    pstmt = conn.prepareStatement("SELECT COUNT(*) FROM Sellers");
                    rs = pstmt.executeQuery();
                    if (rs.next()) totalSellers = rs.getInt(1);
                    rs.close(); pstmt.close();
                    
                    // Total reps
                    pstmt = conn.prepareStatement("SELECT COUNT(*) FROM Customer_Reps");
                    rs = pstmt.executeQuery();
                    if (rs.next()) totalReps = rs.getInt(1);
                    
                } catch (Exception e) {
                    out.println("<p>Error loading stats: " + e.getMessage() + "</p>");
                } finally {
                    if (rs != null) try { rs.close(); } catch (SQLException e) {}
                    if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
                    if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
                }
            %>
            <div class="stat-card">
                <h3><%= totalUsers %></h3>
                <p>Total Users</p>
            </div>
            <div class="stat-card">
                <h3><%= totalBuyers %></h3>
                <p>Buyers</p>
            </div>
            <div class="stat-card">
                <h3><%= totalSellers %></h3>
                <p>Sellers</p>
            </div>
            <div class="stat-card">
                <h3><%= totalReps %></h3>
                <p>Customer Reps</p>
            </div>
        </div>
        
        <!-- Search Form -->
        <div class="search-section">
            <h3>Search Users</h3>
            <form method="get" action="manageUsers.jsp" class="search-form">
                <div class="form-group">
                    <label for="searchUsername">Username:</label>
                    <input type="text" id="searchUsername" name="searchUsername" 
                           value="<%= searchUsername != null ? searchUsername : "" %>" 
                           placeholder="Search by username...">
                </div>
                <div class="form-group">
                    <label for="filterType">User Type:</label>
                    <select id="filterType" name="filterType">
                        <option value="">All Types</option>
                        <option value="Buyer" <%= "Buyer".equals(filterType) ? "selected" : "" %>>Buyer</option>
                        <option value="Admin" <%= "Admin".equals(filterType) ? "selected" : "" %>>Admin</option>
                        <option value="Customer_Rep" <%= "Customer_Rep".equals(filterType) ? "selected" : "" %>>Customer Rep</option>
                    </select>
                </div>
                <button type="submit">Search</button>
            </form>
        </div>
        
        <!-- User List -->
        <h3>User Accounts</h3>
        <table>
            <thead>
                <tr>
                    <th>User ID</th>
                    <th>Username</th>
                    <th>Email</th>
                    <th>Name</th>
                    <th>Phone</th>
                    <th>User Type</th>
                    <th>Created At</th>
                </tr>
            </thead>
            <tbody>
                <%
                    conn = null;
                    pstmt = null;
                    rs = null;
                    
                    try {
                        ApplicationDB dao = new ApplicationDB();
                        conn = dao.getConnection();
                        
                        StringBuilder query = new StringBuilder(
                            "SELECT user_id, username, email, name, phone, user_type, created_at " +
                            "FROM Users WHERE 1=1"
                        );
                        
                        if (searchUsername != null && !searchUsername.isEmpty()) {
                            query.append(" AND username LIKE ?");
                        }
                        if (filterType != null && !filterType.isEmpty()) {
                            query.append(" AND user_type = ?");
                        }
                        query.append(" ORDER BY created_at DESC");
                        
                        pstmt = conn.prepareStatement(query.toString());
                        
                        int paramIndex = 1;
                        if (searchUsername != null && !searchUsername.isEmpty()) {
                            pstmt.setString(paramIndex++, "%" + searchUsername + "%");
                        }
                        if (filterType != null && !filterType.isEmpty()) {
                            pstmt.setString(paramIndex++, filterType);
                        }
                        
                        rs = pstmt.executeQuery();
                        
                        while (rs.next()) {
                            String userType = rs.getString("user_type");
                            String badgeClass = "";
                            if ("Buyer".equals(userType)) badgeClass = "badge-buyer";
                            else if ("Admin".equals(userType)) badgeClass = "badge-admin";
                            else if ("Customer_Rep".equals(userType)) badgeClass = "badge-rep";
                %>
                    <tr>
                        <td><%= rs.getInt("user_id") %></td>
                        <td><%= rs.getString("username") %></td>
                        <td><%= rs.getString("email") %></td>
                        <td><%= rs.getString("name") != null ? rs.getString("name") : "N/A" %></td>
                        <td><%= rs.getString("phone") != null ? rs.getString("phone") : "N/A" %></td>
                        <td><span class="badge <%= badgeClass %>"><%= userType %></span></td>
                        <td><%= rs.getTimestamp("created_at") %></td>
                    </tr>
                <%
                        }
                    } catch (Exception e) {
                        out.println("<tr><td colspan='7'>Error loading users: " + e.getMessage() + "</td></tr>");
                    } finally {
                        if (rs != null) try { rs.close(); } catch (SQLException e) {}
                        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
                        if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
                    }
                %>
            </tbody>
        </table>
        
        <a href="adminDashboard.jsp" class="back-btn">← Back to Dashboard</a>
    </div>
</body>
</html>
