<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("loggedIn") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
    String username = (String) session.getAttribute("username");
    String userType = (String) session.getAttribute("userType");
%>
<%-- Automatically close ended auctions --%>
<jsp:include page="autoCloseAuctions.jsp" />
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Welcome - BuyMe Auction</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .welcome-container {
            max-width: 1000px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 { color: #28a745; text-align: center; }
        .user-info {
            margin: 20px 0;
            padding: 15px;
            background-color: #f8f9fa;
            border-radius: 4px;
            text-align: center;
        }
        .actions {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(250px, 1fr));
            gap: 20px;
            margin: 30px 0;
        }
        .action-card {
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            padding: 30px;
            border-radius: 8px;
            text-align: center;
            color: white;
            text-decoration: none;
            transition: transform 0.3s;
        }
        .action-card:hover {
            transform: translateY(-5px);
            box-shadow: 0 5px 20px rgba(0, 0, 0, 0.2);
        }
        .action-card.browse {
            background: linear-gradient(135deg, #4CAF50 0%, #45a049 100%);
        }
        .action-card.sell {
            background: linear-gradient(135deg, #FF9800 0%, #F57C00 100%);
        }
        .action-card.my-bids {
            background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
        }
        .action-card.my-auctions {
            background: linear-gradient(135deg, #9C27B0 0%, #7B1FA2 100%);
        }
        .action-card h3 {
            margin: 0 0 10px 0;
            font-size: 24px;
        }
        .action-card p {
            margin: 0;
            font-size: 14px;
            opacity: 0.9;
        }
        .logout-btn {
            display: block;
            width: 200px;
            margin: 30px auto 0;
            padding: 12px 20px;
            background-color: #dc3545;
            color: white;
            text-decoration: none;
            border-radius: 4px;
            text-align: center;
        }
        .logout-btn:hover { background-color: #c82333; }
    </style>
</head>
<body>
    <div class="welcome-container">
        <h2>Welcome to BuyMe Auction!</h2>
        <div class="user-info">
            <p><strong>Username:</strong> <%= username %></p>
            <p><strong>User Type:</strong> <%= userType %></p>
        </div>

        <div class="actions">
            <a href="browseAuctions.jsp" class="action-card browse">
                <h3>Browse Auctions</h3>
                <p>View and bid on active auctions</p>
            </a>

            <a href="createAuction.jsp" class="action-card sell">
                <h3>Sell an Item</h3>
                <p>Create a new auction listing</p>
            </a>

            <a href="myBids.jsp" class="action-card my-bids">
                <h3>My Bids</h3>
                <p>View auctions you're bidding on</p>
            </a>

            <a href="myAuctions.jsp" class="action-card my-auctions">
                <h3>My Auctions</h3>
                <p>Manage your auction listings</p>
            </a>

            <a href="askQuestion.jsp" class="action-card" style="background: linear-gradient(135deg, #17a2b8 0%, #138496 100%);">
                <h3>Ask a Question</h3>
                <p>Get help from customer service</p>
            </a>

            <a href="notifications.jsp" class="action-card" style="background: linear-gradient(135deg, #ff5e62 0%, #ff9966 100%);">
                <h3>Notifications</h3>
                <p>View your alerts and updates</p>
            </a>
        </div>

        <!-- Item Alerts Management -->
        <div style="margin: 40px 0; padding: 30px; background: #f8f9fa; border-radius: 8px;">
            <h3 style="color: #28a745; margin-top: 0;">🔔 Manage Item Alerts</h3>
            <p style="color: #666; margin-bottom: 20px;">
                Set up alerts to be notified when new items matching your criteria are listed.
            </p>
            
            <form method="post" action="welcome.jsp" style="margin-bottom: 30px;">
                <input type="hidden" name="action" value="create_alert">
                <div style="display: grid; grid-template-columns: 1fr 1fr 1fr auto; gap: 10px; align-items: end;">
                    <div>
                        <label style="display: block; margin-bottom: 5px; font-weight: bold;">Keyword (optional):</label>
                        <input type="text" name="keyword" placeholder="Brand, model, title..." 
                               style="width: 100%; padding: 10px; border: 1px solid #ddd; border-radius: 4px;">
                    </div>
                    <div>
                        <label style="display: block; margin-bottom: 5px; font-weight: bold;">Max Price (optional):</label>
                        <input type="number" name="max_price" step="0.01" placeholder="Max price..." 
                               style="width: 100%; padding: 10px; border: 1px solid #ddd; border-radius: 4px;">
                    </div>
                    <div>
                        <label style="display: block; margin-bottom: 5px; font-weight: bold;">&nbsp;</label>
                        <button type="submit" style="width: 100%; padding: 10px 20px; background: #28a745; color: white; border: none; border-radius: 4px; cursor: pointer;">
                            Create Alert
                        </button>
                    </div>
                </div>
            </form>
            
            <%
                java.sql.Connection conn = null;
                java.sql.PreparedStatement pstmt = null;
                java.sql.ResultSet rs = null;
                Integer userId = (Integer) session.getAttribute("user_id");
                String action = request.getParameter("action");
                
                // Handle alert actions
                if (userId != null && action != null) {
                    try {
                        com.cs336.pkg.ApplicationDB dao = new com.cs336.pkg.ApplicationDB();
                        conn = dao.getConnection();
                        
                        if ("create_alert".equals(action)) {
                            String keyword = request.getParameter("keyword");
                            String maxPriceStr = request.getParameter("max_price");
                            
                            // First, get any valid item_id to satisfy the foreign key constraint
                            String getItemSql = "SELECT item_id FROM Items LIMIT 1";
                            java.sql.PreparedStatement itemStmt = conn.prepareStatement(getItemSql);
                            java.sql.ResultSet itemRs = itemStmt.executeQuery();
                            int itemId = 0;
                            if (itemRs.next()) {
                                itemId = itemRs.getInt("item_id");
                            }
                            itemRs.close();
                            itemStmt.close();
                            
                            String insertSql = "INSERT INTO Alerts (buyer_id, item_id, keyword, max_price) VALUES (?, ?, ?, ?)";
                            pstmt = conn.prepareStatement(insertSql);
                            pstmt.setInt(1, userId);
                            pstmt.setInt(2, itemId);
                            pstmt.setString(3, (keyword != null && !keyword.trim().isEmpty()) ? keyword : null);
                            if (maxPriceStr != null && !maxPriceStr.trim().isEmpty()) {
                                pstmt.setBigDecimal(4, new java.math.BigDecimal(maxPriceStr));
                            } else {
                                pstmt.setNull(4, java.sql.Types.DECIMAL);
                            }
                            pstmt.executeUpdate();
                            pstmt.close();
                            out.println("<div style='padding: 15px; background: #d4edda; color: #155724; border-radius: 4px; margin-bottom: 20px;'>Alert created successfully!</div>");
                        } else if ("delete_alert".equals(action)) {
                            int alertId = Integer.parseInt(request.getParameter("alert_id"));
                            String deleteSql = "DELETE FROM Alerts WHERE alert_id = ? AND buyer_id = ?";
                            pstmt = conn.prepareStatement(deleteSql);
                            pstmt.setInt(1, alertId);
                            pstmt.setInt(2, userId);
                            pstmt.executeUpdate();
                            pstmt.close();
                            out.println("<div style='padding: 15px; background: #d4edda; color: #155724; border-radius: 4px; margin-bottom: 20px;'>Alert deleted successfully!</div>");
                        }
                        
                        if (conn != null) {
                            dao.closeConnection(conn);
                            conn = null;
                        }
                    } catch (Exception e) {
                        out.println("<div style='padding: 15px; background: #f8d7da; color: #721c24; border-radius: 4px; margin-bottom: 20px;'>Error: " + e.getMessage() + "</div>");
                    } finally {
                        if (pstmt != null) try { pstmt.close(); } catch (Exception e) {}
                        if (conn != null) try { new com.cs336.pkg.ApplicationDB().closeConnection(conn); } catch (Exception e) {}
                    }
                }
                
                // Display existing alerts
                if (userId != null) {
                    try {
                        com.cs336.pkg.ApplicationDB dao = new com.cs336.pkg.ApplicationDB();
                        conn = dao.getConnection();
                        
                        String alertsSql = "SELECT alert_id, keyword, max_price FROM Alerts WHERE buyer_id = ? ORDER BY alert_id DESC";
                        pstmt = conn.prepareStatement(alertsSql);
                        pstmt.setInt(1, userId);
                        rs = pstmt.executeQuery();
                        
                        out.println("<h4 style='margin-top: 0;'>Your Active Alerts:</h4>");
                        out.println("<div style='max-height: 300px; overflow-y: auto;'>");
                        
                        boolean hasAlerts = false;
                        while (rs.next()) {
                            hasAlerts = true;
                            int alertId = rs.getInt("alert_id");
                            String keyword = rs.getString("keyword");
                            java.math.BigDecimal maxPrice = rs.getBigDecimal("max_price");
            %>
                <div style="padding: 15px; margin: 10px 0; background: white; border: 1px solid #ddd; border-radius: 4px; display: flex; justify-content: space-between; align-items: center;">
                    <div>
                        <strong>Keyword:</strong> <%= keyword != null ? keyword : "Any" %> | 
                        <strong>Max Price:</strong> <%= maxPrice != null ? "$" + maxPrice : "Any" %>
                    </div>
                    <form method="post" action="welcome.jsp" style="margin: 0;">
                        <input type="hidden" name="action" value="delete_alert">
                        <input type="hidden" name="alert_id" value="<%= alertId %>">
                        <button type="submit" style="padding: 8px 15px; background: #dc3545; color: white; border: none; border-radius: 4px; cursor: pointer;">Delete</button>
                    </form>
                </div>
            <%
                        }
                        
                        if (!hasAlerts) {
                            out.println("<div style='text-align: center; padding: 30px; color: #666; font-style: italic;'>No active alerts. Create one above!</div>");
                        }
                        
                        out.println("</div>");
                    } catch (Exception e) {
                        out.println("<div style='padding: 15px; background: #f8d7da; color: #721c24; border-radius: 4px;'>Error loading alerts: " + e.getMessage() + "</div>");
                    } finally {
                        if (rs != null) try { rs.close(); } catch (Exception e) {}
                        if (pstmt != null) try { pstmt.close(); } catch (Exception e) {}
                        if (conn != null) try { new com.cs336.pkg.ApplicationDB().closeConnection(conn); } catch (Exception e) {}
                    }
                }
            %>
        </div>

        <a href="logout.jsp" class="logout-btn">Logout</a>
    </div>
</body>
</html>