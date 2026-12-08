<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*"%>
<%@ page import="com.cs336.pkg.ApplicationDB"%>
<%
    String username = request.getParameter("username");
    String password = request.getParameter("password");
    
    boolean isValidUser = false;
    String userType = "";
    
    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    
    try {
        // Use ApplicationDB to obtain the database connection
        ApplicationDB dao = new ApplicationDB();
        conn = dao.getConnection();
        
        // Query the Users table (capital U to match your schema)
        String sql = "SELECT * FROM Users WHERE username = ? AND password = ?";
        pstmt = conn.prepareStatement(sql);
        pstmt.setString(1, username);
        pstmt.setString(2, password);
        
        rs = pstmt.executeQuery();
        
        if (rs.next()) {
            isValidUser = true;
            userType = rs.getString("user_type");
            int userId = rs.getInt("user_id");
            
            // Create session with user details
            session.setAttribute("username", username);
            session.setAttribute("userType", userType);
            session.setAttribute("user_id", userId);
            session.setAttribute("loggedIn", true);
        }
        
    } catch (Exception e) {
        out.println("Error: " + e.getMessage());
    } finally {
        if (rs != null) try { rs.close(); } catch (SQLException e) {}
        if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
        // Close connection via ApplicationDB helper if possible
        try {
            if (conn != null) {
                ApplicationDB dao = new ApplicationDB();
                dao.closeConnection(conn);
            }
        } catch (Exception e) {
            // ignore
        }
    }
    
    if (isValidUser) {
        // Redirect based on user type
        if ("Admin".equalsIgnoreCase(userType)) {
            response.sendRedirect("adminDashboard.jsp");
        } else if ("Customer_Rep".equalsIgnoreCase(userType)) {
            response.sendRedirect("repDashboard.jsp");
        } else {
            response.sendRedirect("welcome.jsp");
        }
    } else {
        response.sendRedirect("index.jsp?error=1");
    }
%>