<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*"%>
<%@ page import="com.cs336.pkg.ApplicationDB"%>

<%
    // Get form parameters
    String username = request.getParameter("username");
    String name = request.getParameter("name");
    String email = request.getParameter("email");
    String phone = request.getParameter("phone");
    String password = request.getParameter("password");
    String confirmPassword = request.getParameter("confirmPassword");
    
    // Validate input (phone is optional)
    if (username == null || name == null || email == null || password == null || confirmPassword == null ||
        username.trim().isEmpty() || name.trim().isEmpty() || email.trim().isEmpty() || 
        password.trim().isEmpty() || confirmPassword.trim().isEmpty()) {
        response.sendRedirect("register.jsp?error=empty");
        return;
    }
    
    // Check if passwords match
    if (!password.equals(confirmPassword)) {
        response.sendRedirect("register.jsp?error=password_mismatch");
        return;
    }
    
    Connection conn = null;
    PreparedStatement checkStmt = null;
    PreparedStatement insertStmt = null;
    ResultSet rs = null;
    
    try {
        // Get database connection
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();
        
        // Check if username already exists
        String checkQuery = "SELECT username FROM Users WHERE username = ?";
        checkStmt = conn.prepareStatement(checkQuery);
        checkStmt.setString(1, username);
        rs = checkStmt.executeQuery();
        
        if (rs.next()) {
            // Username already exists
            response.sendRedirect("register.jsp?error=username_exists");
            return;
        }
        
        // Insert new user (as end_user by default)
        String insertQuery = "INSERT INTO Users (username, password, name, email, phone, user_type) VALUES (?, ?, ?, ?, ?, 'end_user')";
        insertStmt = conn.prepareStatement(insertQuery, Statement.RETURN_GENERATED_KEYS);
        insertStmt.setString(1, username);
        insertStmt.setString(2, password);
        insertStmt.setString(3, name);
        insertStmt.setString(4, email);
        insertStmt.setString(5, phone); // phone can be null/empty
        
        int rowsInserted = insertStmt.executeUpdate();
        
        if (rowsInserted > 0) {
            // Get the generated user_id
            rs = insertStmt.getGeneratedKeys();
            if (rs.next()) {
                int userId = rs.getInt(1);
                
                // Automatically create buyer account
                String buyerInsert = "INSERT INTO Buyers (user_id) VALUES (?)";
                PreparedStatement buyerStmt = conn.prepareStatement(buyerInsert);
                buyerStmt.setInt(1, userId);
                buyerStmt.executeUpdate();
                buyerStmt.close();
                
                // Automatically create seller account
                String sellerInsert = "INSERT INTO Sellers (user_id) VALUES (?)";
                PreparedStatement sellerStmt = conn.prepareStatement(sellerInsert);
                sellerStmt.setInt(1, userId);
                sellerStmt.executeUpdate();
                sellerStmt.close();
            }
            
            // Registration successful
            response.sendRedirect("index.jsp?success=registered");
        } else {
            // Registration failed
            response.sendRedirect("register.jsp?error=failed");
        }
        
    } catch (Exception e) {
        out.println("<h3>Error during registration:</h3>");
        out.println("<p>" + e.getMessage() + "</p>");
        e.printStackTrace();
    } finally {
        // Close resources
        try {
            if (rs != null) rs.close();
            if (checkStmt != null) checkStmt.close();
            if (insertStmt != null) insertStmt.close();
            if (conn != null) {
                ApplicationDB db = new ApplicationDB();
                db.closeConnection(conn);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
%>