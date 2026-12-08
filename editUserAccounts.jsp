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

    // Message from query param (if you ever redirect back with msg=...)
    String urlMsg = request.getParameter("msg");
    if (urlMsg != null && !urlMsg.isEmpty()) {
        message = urlMsg;
    }
    
    // Handle update operation (edit account info + optional password)
    if ("update".equals(action)) {
        int userId = Integer.parseInt(request.getParameter("user_id"));
        String username = request.getParameter("username");
        String email = request.getParameter("email");
        String name = request.getParameter("name");
        String phone = request.getParameter("phone");
        String newPassword = request.getParameter("password");   // optional
        
        Connection conn = null;
        PreparedStatement pstmt = null;
        
        try {
            ApplicationDB dao = new ApplicationDB();
            conn = dao.getConnection();
            
            String updateQuery;
            boolean hasPassword = (newPassword != null && !newPassword.trim().isEmpty());
            
            if (hasPassword) {
                // Update all fields including password
                updateQuery = "UPDATE Users SET username = ?, email = ?, name = ?, phone = ?, password = ? WHERE user_id = ?";
                pstmt = conn.prepareStatement(updateQuery);
                pstmt.setString(1, username);
                pstmt.setString(2, email);
                pstmt.setString(3, name);
                pstmt.setString(4, phone);
                pstmt.setString(5, newPassword);
                pstmt.setInt(6, userId);
            } else {
                // Update everything except password
                updateQuery = "UPDATE Users SET username = ?, email = ?, name = ?, phone = ? WHERE user_id = ?";
                pstmt = conn.prepareStatement(updateQuery);
                pstmt.setString(1, username);
                pstmt.setString(2, email);
                pstmt.setString(3, name);
                pstmt.setString(4, phone);
                pstmt.setInt(5, userId);
            }
            
            int rows = pstmt.executeUpdate();
            if (rows > 0) {
                if (hasPassword) {
                    message = "User account updated successfully (password changed).";
                } else {
                    message = "User account updated successfully (password unchanged).";
                }
            } else {
                message = "Error: User not found.";
            }
        } catch (SQLException e) {
            message = "Error updating account: " + e.getMessage();
        } finally {
            if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
            if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
        }
    }
    
    // Get user to edit if specified
    String editUserId = request.getParameter("edit_user_id");
    String editUsername = "", editEmail = "", editName = "", editPhone = "";
    
    if (editUserId != null && !editUserId.isEmpty()) {
        Connection conn = null;
        PreparedStatement pstmt = null;
        ResultSet rs = null;
        
        try {
            ApplicationDB dao = new ApplicationDB();
            conn = dao.getConnection();
            
            String query = "SELECT username, email, name, phone FROM Users WHERE user_id = ?";
            pstmt = conn.prepareStatement(query);
            pstmt.setInt(1, Integer.parseInt(editUserId));
            rs = pstmt.executeQuery();
            
            if (rs.next()) {
                editUsername = rs.getString("username");
                editEmail = rs.getString("email");
                editName = rs.getString("name") != null ? rs.getString("name") : "";
                editPhone = rs.getString("phone") != null ? rs.getString("phone") : "";
            }
        } catch (Exception e) {
            message = "Error loading user: " + e.getMessage();
        } finally {
            if (rs != null) try { rs.close(); } catch (SQLException e) {}
            if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
            if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
        }
    }

    // Decide message CSS class
    String msgClass = "";
    if (!message.isEmpty()) {
        msgClass = "message";
        if (message.startsWith("Error")) {
            msgClass += " error";
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Edit User Accounts</title>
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
        .form-group {
            margin-bottom: 15px;
        }
        label {
            display: block;
            margin-bottom: 5px;
            font-weight: bold;
        }
        input[type="text"], input[type="email"], input[type="password"] {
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
        .edit-btn {
            padding: 5px 10px;
            background-color: #007bff;
            color: white;
            border: none;
            border-radius: 4px;
            cursor: pointer;
            text-decoration: none;
            display: inline-block;
        }
        .edit-btn:hover { background-color: #0056b3; }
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
        .edit-form {
            background-color: #fff3cd;
            padding: 20px;
            margin: 20px 0;
            border-radius: 4px;
            border: 2px solid #ffc107;
        }
        .help-text {
            font-size: 12px;
            color: #777;
        }
    </style>
</head>
<body>
    <div class="container">
        <h2>Edit User Accounts</h2>
        
        <% if (!message.isEmpty()) { %>
            <div class="<%= msgClass %>">
                <%= message %>
            </div>
        <% } %>
        
        <!-- Edit Form (shown when user is selected) -->
        <% if (editUserId != null && !editUserId.isEmpty()) { %>
        <div class="edit-form">
            <h3>Editing User ID: <%= editUserId %></h3>
            <form method="post" action="editUserAccounts.jsp">
                <input type="hidden" name="action" value="update">
                <input type="hidden" name="user_id" value="<%= editUserId %>">
                
                <div class="form-group">
                    <label for="username">Username:</label>
                    <input type="text" id="username" name="username" value="<%= editUsername %>" required>
                </div>
                
                <div class="form-group">
                    <label for="email">Email:</label>
                    <input type="email" id="email" name="email" value="<%= editEmail %>" required>
                </div>
                
                <div class="form-group">
                    <label for="name">Name:</label>
                    <input type="text" id="name" name="name" value="<%= editName %>">
                </div>
                
                <div class="form-group">
                    <label for="phone">Phone:</label>
                    <input type="text" id="phone" name="phone" value="<%= editPhone %>">
                </div>

                <div class="form-group">
                    <label for="password">New Password (optional):</label>
                    <input type="password" id="password" name="password">
                    <div class="help-text">Leave blank to keep the current password.</div>
                </div>
                
                <button type="submit">Update Account</button>
                <a href="editUserAccounts.jsp" style="margin-left: 10px; color: #6c757d;">Cancel</a>
            </form>
        </div>
        <% } %>
        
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
                        
                        // Get all regular users (end users)
                        String query = "SELECT user_id, username, email, name, phone, user_type " +
                                       "FROM Users " +
                                       "WHERE user_type = 'end_user' " +
                                       "ORDER BY username";
                        pstmt = conn.prepareStatement(query);
                        rs = pstmt.executeQuery();
                        
                        while (rs.next()) {
                            int uid = rs.getInt("user_id");
                            boolean isEditingRow = (editUserId != null && editUserId.equals(String.valueOf(uid)));
                %>
                    <tr <% if (isEditingRow) { %>style="background-color: #fff3cd;"<% } %>>
                        <td><%= uid %></td>
                        <td><%= rs.getString("username") %></td>
                        <td><%= rs.getString("email") %></td>
                        <td><%= rs.getString("name") != null ? rs.getString("name") : "N/A" %></td>
                        <td><%= rs.getString("phone") != null ? rs.getString("phone") : "N/A" %></td>
                        <td><%= rs.getString("user_type") %></td>
                        <td>
                            <!-- Edit account info -->
                            <a href="editUserAccounts.jsp?edit_user_id=<%= uid %>" class="edit-btn">Edit</a>
                        </td>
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
        
        <a href="repDashboard.jsp" class="back-btn">← Back to Dashboard</a>
    </div>
</body>
</html>
