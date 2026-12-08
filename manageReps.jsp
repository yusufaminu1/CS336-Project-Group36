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
    
    String action = request.getParameter("action");
    String message = "";
    
    // Handle Create/Update/Delete operations
    if ("create".equals(action)) {
        String username = request.getParameter("username");
        String password = request.getParameter("password");
        String email = request.getParameter("email");
        String name = request.getParameter("name");
        String phone = request.getParameter("phone");
        
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        
        try {
            ApplicationDB dao = new ApplicationDB();
            conn = dao.getConnection();
            
            // First create user account
            String insertUser = "INSERT INTO Users (username, password, email, name, phone, user_type) VALUES (?, ?, ?, ?, ?, 'Customer_Rep')";
            pstmt = conn.prepareStatement(insertUser, Statement.RETURN_GENERATED_KEYS);
            pstmt.setString(1, username);
            pstmt.setString(2, password);
            pstmt.setString(3, email);
            pstmt.setString(4, name);
            pstmt.setString(5, phone);
            pstmt.executeUpdate();
            
            rs = pstmt.getGeneratedKeys();
            if (rs.next()) {
                int userId = rs.getInt(1);
                pstmt.close();
                rs.close();
                
                // Create staff entry
                String insertStaff = "INSERT INTO Staff (username, password, hire_date) VALUES (?, ?, CURDATE())";
                pstmt = conn.prepareStatement(insertStaff, Statement.RETURN_GENERATED_KEYS);
                pstmt.setString(1, username);
                pstmt.setString(2, password);
                pstmt.executeUpdate();
                
                rs = pstmt.getGeneratedKeys();
                if (rs.next()) {
                    int employeeId = rs.getInt(1);
                    pstmt.close();
                    rs.close();
                    
                    // Create customer rep entry referencing both user_id and employee_id
                    String insertRep = "INSERT INTO Customer_Reps (rep_id, user_id) VALUES (?, ?)";
                    pstmt = conn.prepareStatement(insertRep);
                    pstmt.setInt(1, employeeId);
                    pstmt.setInt(2, userId);
                    pstmt.executeUpdate();
                    
                    message = "Customer Representative created successfully!";
                }
            }
        } catch (SQLException e) {
            message = "Error creating rep: " + e.getMessage();
        } finally {
            if (rs != null) try { rs.close(); } catch (SQLException e) {}
            if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
            if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
        }
    } else if ("delete".equals(action)) {
        int repId = Integer.parseInt(request.getParameter("rep_id"));
        
        Connection conn = null;
        PreparedStatement pstmt = null;
        
        try {
            ApplicationDB dao = new ApplicationDB();
            conn = dao.getConnection();
            
            // Get user_id first
            String getUserId = "SELECT user_id FROM Customer_Reps WHERE rep_id = ?";
            pstmt = conn.prepareStatement(getUserId);
            pstmt.setInt(1, repId);
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                int userId = rs.getInt("user_id");
                rs.close();
                pstmt.close();
                
                // Delete from Customer_Reps first
                String deleteRep = "DELETE FROM Customer_Reps WHERE rep_id = ?";
                pstmt = conn.prepareStatement(deleteRep);
                pstmt.setInt(1, repId);
                pstmt.executeUpdate();
                pstmt.close();
                
                // Delete from Staff
                String deleteStaff = "DELETE FROM Staff WHERE employee_id = ?";
                pstmt = conn.prepareStatement(deleteStaff);
                pstmt.setInt(1, repId);
                pstmt.executeUpdate();
                pstmt.close();
                
                // Delete from Users
                String deleteUser = "DELETE FROM Users WHERE user_id = ?";
                pstmt = conn.prepareStatement(deleteUser);
                pstmt.setInt(1, userId);
                pstmt.executeUpdate();
                
                message = "Customer Representative deleted successfully!";
            }
        } catch (SQLException e) {
            message = "Error deleting rep: " + e.getMessage();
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
    <title>Manage Customer Representatives</title>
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
        h2 { color: #dc3545; }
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
        .form-section {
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
        input[type="text"], input[type="password"], input[type="email"] {
            width: 100%;
            padding: 10px;
            border: 1px solid #ddd;
            border-radius: 4px;
            box-sizing: border-box;
        }
        button {
            padding: 10px 20px;
            background-color: #28a745;
            color: white;
            border: none;
            border-radius: 4px;
            cursor: pointer;
        }
        button:hover { background-color: #218838; }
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
    </style>
</head>
<body>
    <div class="container">
        <h2>Manage Customer Representatives</h2>
        
        <% if (!message.isEmpty()) { %>
            <div class="message <%= message.contains("Error") ? "error" : "" %>">
                <%= message %>
            </div>
        <% } %>
        
        <!-- Create New Rep Form -->
        <div class="form-section">
            <h3>Create New Customer Representative</h3>
            <form method="post" action="manageReps.jsp">
                <input type="hidden" name="action" value="create">
                <div class="form-group">
                    <label for="username">Username:</label>
                    <input type="text" id="username" name="username" required>
                </div>
                <div class="form-group">
                    <label for="password">Password:</label>
                    <input type="password" id="password" name="password" required>
                </div>
                <div class="form-group">
                    <label for="email">Email:</label>
                    <input type="email" id="email" name="email" required>
                </div>
                <div class="form-group">
                    <label for="name">Full Name:</label>
                    <input type="text" id="name" name="name" required>
                </div>
                <div class="form-group">
                    <label for="phone">Phone Number:</label>
                    <input type="text" id="phone" name="phone">
                </div>
                <button type="submit">Create Customer Representative</button>
            </form>
        </div>
        
        <!-- List of Existing Reps -->
        <h3>Existing Customer Representatives</h3>
        <table>
            <thead>
                <tr>
                    <th>Rep ID</th>
                    <th>Username</th>
                    <th>Name</th>
                    <th>Email</th>
                    <th>Phone</th>
                    <th>Created Date</th>
                    <th>Actions</th>
                </tr>
            </thead>
            <tbody>
                <%
                    Connection conn = null;
                    PreparedStatement pstmt = null;
                    ResultSet rs = null;
                    
                    try {
                        ApplicationDB dao = new ApplicationDB();
                        conn = dao.getConnection();
                        
                        String query = "SELECT cr.rep_id, u.username, u.name, u.email, u.phone, u.created_at " +
                                      "FROM Customer_Reps cr " +
                                      "JOIN Users u ON cr.user_id = u.user_id " +
                                      "ORDER BY cr.rep_id";
                        pstmt = conn.prepareStatement(query);
                        rs = pstmt.executeQuery();
                        
                        while (rs.next()) {
                %>
                    <tr>
                        <td><%= rs.getInt("rep_id") %></td>
                        <td><%= rs.getString("username") %></td>
                        <td><%= rs.getString("name") != null ? rs.getString("name") : "N/A" %></td>
                        <td><%= rs.getString("email") %></td>
                        <td><%= rs.getString("phone") != null ? rs.getString("phone") : "N/A" %></td>
                        <td><%= rs.getTimestamp("created_at") %></td>
                        <td>
                            <form method="post" action="manageReps.jsp" style="display: inline;">
                                <input type="hidden" name="action" value="delete">
                                <input type="hidden" name="rep_id" value="<%= rs.getInt("rep_id") %>">
                                <button type="submit" class="delete-btn" onclick="return confirm('Are you sure you want to delete this rep?')">Delete</button>
                            </form>
                        </td>
                    </tr>
                <%
                        }
                    } catch (Exception e) {
                        out.println("<tr><td colspan='5'>Error loading reps: " + e.getMessage() + "</td></tr>");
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
