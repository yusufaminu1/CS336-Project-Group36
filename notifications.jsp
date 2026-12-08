<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB" %>
<%
    Integer userId = (Integer) session.getAttribute("user_id");
    if (userId == null) {
        response.sendRedirect("index.jsp?error=not_logged_in");
        return;
    }
    
    // Handle mark as read action
    String action = request.getParameter("action");
    if ("mark_read".equals(action)) {
        String notifId = request.getParameter("notif_id");
        Connection connUpdate = null;
        PreparedStatement pstmtUpdate = null;
        try {
            ApplicationDB dbUpdate = new ApplicationDB();
            connUpdate = dbUpdate.getConnection();
            String updateSql = "UPDATE Notifications SET is_read = TRUE WHERE notification_id = ? AND user_id = ?";
            pstmtUpdate = connUpdate.prepareStatement(updateSql);
            pstmtUpdate.setInt(1, Integer.parseInt(notifId));
            pstmtUpdate.setInt(2, userId);
            pstmtUpdate.executeUpdate();
        } catch (Exception e) {
        } finally {
            if (pstmtUpdate != null) try { pstmtUpdate.close(); } catch (Exception e) {}
            if (connUpdate != null) { new ApplicationDB().closeConnection(connUpdate); }
        }
    } else if ("mark_all_read".equals(action)) {
        Connection connUpdate = null;
        PreparedStatement pstmtUpdate = null;
        try {
            ApplicationDB dbUpdate = new ApplicationDB();
            connUpdate = dbUpdate.getConnection();
            String updateSql = "UPDATE Notifications SET is_read = TRUE WHERE user_id = ?";
            pstmtUpdate = connUpdate.prepareStatement(updateSql);
            pstmtUpdate.setInt(1, userId);
            pstmtUpdate.executeUpdate();
        } catch (Exception e) {
        } finally {
            if (pstmtUpdate != null) try { pstmtUpdate.close(); } catch (Exception e) {}
            if (connUpdate != null) { new ApplicationDB().closeConnection(connUpdate); }
        }
    }

    Connection conn = null;
    PreparedStatement pstmt = null;
    ResultSet rs = null;
    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();
        String sql = "SELECT notification_id, message, is_read, created_at FROM Notifications WHERE user_id = ? ORDER BY is_read ASC, created_at DESC";
        pstmt = conn.prepareStatement(sql);
        pstmt.setInt(1, userId);
        rs = pstmt.executeQuery();
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Notifications</title>
    <style>
        body { font-family: Arial, sans-serif; background: #f0f0f0; margin: 0; padding: 0; }
        .container { max-width: 800px; margin: 40px auto; background: #fff; padding: 30px; border-radius: 8px; box-shadow: 0 2px 10px rgba(0,0,0,0.1); }
        h2 { color: #007bff; }
        .mark-all-btn { display: inline-block; margin: 20px 0; padding: 10px 20px; background: #28a745; color: #fff; text-decoration: none; border-radius: 4px; border: none; cursor: pointer; }
        .mark-all-btn:hover { background: #218838; }
        table { width: 100%; border-collapse: collapse; margin-top: 20px; }
        th, td { padding: 12px; border-bottom: 1px solid #ddd; }
        th { background: #007bff; color: #fff; }
        tr.unread { background: #e3f2fd; font-weight: bold; }
        .timestamp { color: #888; font-size: 12px; }
        .mark-read-btn { padding: 5px 10px; background: #6c757d; color: #fff; border: none; border-radius: 4px; cursor: pointer; font-size: 12px; }
        .mark-read-btn:hover { background: #5a6268; }
        .back-btn { display: inline-block; margin-top: 20px; padding: 10px 20px; background: #6c757d; color: #fff; text-decoration: none; border-radius: 4px; }
        .back-btn:hover { background: #5a6268; }
        .unread-badge { background: #ff5e62; color: white; padding: 2px 8px; border-radius: 10px; font-size: 11px; margin-left: 10px; }
    </style>
</head>
<body>
    <div class="container">
        <h2>Your Notifications <span class="unread-badge">New</span></h2>
        
        <form method="post" action="notifications.jsp" style="display: inline;">
            <input type="hidden" name="action" value="mark_all_read">
            <button type="submit" class="mark-all-btn">Mark All as Read</button>
        </form>
        
        <table>
            <thead>
                <tr>
                    <th>Message</th>
                    <th>Date</th>
                    <th>Action</th>
                </tr>
            </thead>
            <tbody>
            <% boolean hasNotifications = false;
               while (rs.next()) {
                   hasNotifications = true;
                   boolean isRead = rs.getBoolean("is_read");
                   int notifId = rs.getInt("notification_id");
                   String message = rs.getString("message");
                   
                   // Check if message contains [VIEW_ITEM:id] tag and convert to link
                   String displayMessage = message;
                   if (message.contains("[VIEW_ITEM:")) {
                       int startIdx = message.indexOf("[VIEW_ITEM:");
                       int endIdx = message.indexOf("]", startIdx);
                       if (endIdx > startIdx) {
                           String itemIdStr = message.substring(startIdx + 11, endIdx);
                           String beforeTag = message.substring(0, startIdx);
                           displayMessage = beforeTag + 
                               " <a href='itemDetails.jsp?item_id=" + itemIdStr + 
                               "' style='color: #007bff; text-decoration: underline; font-weight: bold;'>View Auction</a>";
                       }
                   }
            %>
                <tr class="<%= isRead ? "" : "unread" %>">
                    <td><%= displayMessage %></td>
                    <td class="timestamp"><%= rs.getTimestamp("created_at") %></td>
                    <td>
                        <% if (!isRead) { %>
                        <form method="post" action="notifications.jsp" style="display: inline;">
                            <input type="hidden" name="action" value="mark_read">
                            <input type="hidden" name="notif_id" value="<%= notifId %>">
                            <button type="submit" class="mark-read-btn">Mark Read</button>
                        </form>
                        <% } else { %>
                        <span style="color: #888;">Read</span>
                        <% } %>
                    </td>
                </tr>
            <% } %>
            <% if (!hasNotifications) { %>
                <tr><td colspan="3">No notifications.</td></tr>
            <% } %>
            </tbody>
        </table>
        <a href="welcome.jsp" class="back-btn">&larr; Back to Dashboard</a>
    </div>
</body>
</html>
<%
    } catch (Exception e) {
        out.println("<h3>Error loading notifications:</h3>");
        out.println("<p>" + e.getMessage() + "</p>");
    } finally {
        if (rs != null) try { rs.close(); } catch (Exception e) {}
        if (pstmt != null) try { pstmt.close(); } catch (Exception e) {}
        if (conn != null) { new ApplicationDB().closeConnection(conn); }
    }
%>
