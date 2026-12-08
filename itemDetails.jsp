<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB"%>
<%-- Automatically close ended auctions --%>
<jsp:include page="autoCloseAuctions.jsp" />
<!DOCTYPE html>
<html>
<head>
    <title>Item Details</title>
    <style>
        body { font-family: Arial; margin: 20px; }
        .container { max-width: 900px; margin: 0 auto; }
        .item-info { background: #f9f9f9; padding: 20px; border-radius: 5px; margin-bottom: 20px; }
        .bid-form { background: #e8f5e9; padding: 20px; border-radius: 5px; margin-bottom: 20px; }
        .bid-history { margin-top: 30px; }
        table { border-collapse: collapse; width: 100%; }
        th, td { border: 1px solid #ddd; padding: 12px; text-align: left; }
        th { background-color: #4CAF50; color: white; }
        input { padding: 8px; margin: 5px; width: 200px; }
        button { padding: 10px 20px; background: #4CAF50; color: white; border: none; cursor: pointer; }
        .error { color: red; padding: 10px; background: #ffebee; }
        .success { color: green; padding: 10px; background: #e8f5e9; }
        .back-btn { display: inline-block; margin-top: 20px; padding: 10px 20px; background: #6c757d; color: white; text-decoration: none; border-radius: 4px; }
        .back-btn:hover { background: #5a6268; }

        /* ---- Auto-bid toggle styles ---- */
        .auto-section {
            margin-top: 20px;
            padding: 15px;
            background: #f5f5f5;
            border-radius: 6px;
        }
        .auto-header {
            display: flex;
            align-items: center;
            justify-content: space-between;
            margin-bottom: 10px;
            font-weight: bold;
            font-size: 16px;
        }
        .switch {
            position: relative;
            display: inline-block;
            width: 46px;
            height: 24px;
        }
        .switch input {
            opacity: 0;
            width: 0;
            height: 0;
        }
        .slider {
            position: absolute;
            cursor: pointer;
            top: 0; left: 0; right: 0; bottom: 0;
            background-color: #ccc;
            transition: .2s;
            border-radius: 34px;
        }
        .slider:before {
            position: absolute;
            content: "";
            height: 18px;
            width: 18px;
            left: 3px;
            bottom: 3px;
            background-color: white;
            transition: .2s;
            border-radius: 50%;
        }
        .switch input:checked + .slider {
            background-color: #4CAF50;
        }
        .switch input:checked + .slider:before {
            transform: translateX(22px);
        }
        .auto-fields {
            display: none;
            margin-top: 10px;
        }
        .auto-fields .hint {
            font-size: 12px;
            color: #666;
            margin-top: 5px;
            width: 80%;
        }
    </style>
</head>
<body>
    <div class="container">
        <h1>Item Details</h1>

        <% 
            String error = request.getParameter("error");
            String success = request.getParameter("success");
            if (error != null) {
                out.println("<div class='error'>Error: " + error + "</div>");
            }
            if (success != null) {
                out.println("<div class='success'>Success! Your bid was placed.</div>");
            }

            String itemIdStr = request.getParameter("item_id");
            if (itemIdStr == null) {
                out.println("<p>Invalid item ID</p>");
                return;
            }

            int itemId = Integer.parseInt(itemIdStr);
            Connection conn = null;
            PreparedStatement pstmt = null;
            ResultSet rs = null;

            try {
                ApplicationDB db = new ApplicationDB();
                conn = db.getConnection();

                // Get item details
                String sql = "SELECT i.*, COALESCE(MAX(b.bid_amount), i.starting_price) as current_price, " +
                           "COUNT(DISTINCT b.buyer_id) as total_bidders, u.username as seller_name " +
                           "FROM Items i " +
                           "LEFT JOIN Bids b ON i.item_id = b.item_id " +
                           "JOIN Users u ON i.seller_id = u.user_id " +
                           "WHERE i.item_id = ? GROUP BY i.item_id";
                
                pstmt = conn.prepareStatement(sql);
                pstmt.setInt(1, itemId);
                rs = pstmt.executeQuery();

                if (rs.next()) {
                    boolean isActive = rs.getTimestamp("end_date").after(new java.util.Date());
        %>
                    <div class="item-info">
                        <h2><%= rs.getString("title") %></h2>
                        <p><strong>Brand:</strong> <%= rs.getString("brand") %></p>
                        <p><strong>Model:</strong> <%= rs.getString("model") %></p>
                        <p><strong>Year:</strong> <%= rs.getInt("year") %></p>
                        <p><strong>Color:</strong> <%= rs.getString("color") %></p>
                        <p><strong>Mileage:</strong> <%= rs.getInt("mileage") %> miles</p>
                        <p><strong>VIN:</strong> <%= rs.getString("vin") %></p>
                        <p><strong>Description:</strong> <%= rs.getString("description") %></p>
                        <p><strong>Seller:</strong> <%= rs.getString("seller_name") %></p>
                        <p><strong>Starting Price:</strong> $<%= String.format("%.2f", rs.getBigDecimal("starting_price")) %></p>
                        <p><strong>Current Price:</strong> $<%= String.format("%.2f", rs.getBigDecimal("current_price")) %></p>
                        <p><strong>Bid Increment:</strong> $<%= String.format("%.2f", rs.getBigDecimal("bid_increment")) %></p>
                        <p><strong>Total Bidders:</strong> <%= rs.getInt("total_bidders") %></p>
                        <p><strong>End Date:</strong> <%= rs.getTimestamp("end_date") %></p>
                        <p><strong>Status:</strong> <%= isActive ? "<span style='color:green'>ACTIVE</span>" : "<span style='color:red'>ENDED</span>" %></p>
                    </div>

                    <% if (isActive && session.getAttribute("user_id") != null) { %>
                    <div class="bid-form">
                        <h3>Place Your Bid</h3>

                        <form action="placeBid.jsp" method="post">
                            <input type="hidden" name="item_id" value="<%= itemId %>">

                            <!-- Bid Amount -->
                            <label>Bid Amount ($):</label>
                            <input
                                type="number"
                                name="bid_amount"
                                step="0.01"
                                min="<%= rs.getBigDecimal("current_price").add(rs.getBigDecimal("bid_increment")) %>"
                                required
                            >
                            <br><br>

                            <!-- Automatic Bidding Toggle -->
                            <div class="auto-section">
                                <div class="auto-header">
                                    <span>Automatic Bidding</span>
                                    <label class="switch">
                                        <!-- 如果勾选，request.getParameter("auto_bid_enabled") = "on"；未勾选则为 null -->
                                        <input type="checkbox" id="autoBidToggle" name="auto_bid_enabled" value="on">
                                        <span class="slider"></span>
                                    </label>
                                </div>

                                <div id="autoBidFields" class="auto-fields">
                                    <label>Secret Upper Limit ($):</label>
                                    <input type="number" name="auto_bid_limit" step="0.01">
                                    <p class="hint">
                                        The system will automatically increase your bid by the item's increment
                                        (currently $<%= String.format("%.2f", rs.getBigDecimal("bid_increment")) %>)
                                        up to this secret limit.
                                    </p>
                                </div>
                            </div>

                            <button type="submit">Place Bid</button>
                        </form>
                    </div>

                    <script>
                        document.addEventListener("DOMContentLoaded", function() {
                            var toggle = document.getElementById("autoBidToggle");
                            var fields = document.getElementById("autoBidFields");
                            if (toggle) {
                                toggle.addEventListener("change", function() {
                                    fields.style.display = this.checked ? "block" : "none";
                                });
                            }
                        });
                    </script>
                    <% } %>
        <%
                    rs.close();
                    pstmt.close();

                    // Get bid history
        %>
                    <div class="bid-history">
                        <h3>Bid History</h3>
                        <table>
                            <tr>
                                <th>Bidder</th>
                                <th>Bid Amount</th>
                                <th>Bid Time</th>
                                <th>Type</th>
                            </tr>
        <%
                    String historySql = "SELECT b.bid_amount, b.bid_time, b.auto_bid_limit, u.username " +
                                      "FROM Bids b JOIN Users u ON b.buyer_id = u.user_id " +
                                      "WHERE b.item_id = ? ORDER BY b.bid_amount DESC, b.bid_time ASC";
                    pstmt = conn.prepareStatement(historySql);
                    pstmt.setInt(1, itemId);
                    rs = pstmt.executeQuery();

                    while (rs.next()) {
                        boolean isAuto = rs.getBigDecimal("auto_bid_limit") != null;
        %>
                            <tr>
                                <td><%= rs.getString("username") %></td>
                                <td>$<%= String.format("%.2f", rs.getBigDecimal("bid_amount")) %></td>
                                <td><%= rs.getTimestamp("bid_time") %></td>
                                <td><%= isAuto ? "Automatic" : "Manual" %></td>
                            </tr>
        <%
                    }
        %>
                        </table>
                    </div>

                    <!-- Similar Items Section -->
                    <div class="bid-history" style="margin-top: 40px;">
                        <h3>Similar Items Available</h3>
                        <table>
                            <tr>
                                <th>Title</th>
                                <th>Brand</th>
                                <th>Model</th>
                                <th>Year</th>
                                <th>Current Price</th>
                                <th>End Date</th>
                                <th>Action</th>
                            </tr>
        <%
                    // Find similar items from the past month
                    String similarSql = "SELECT i2.item_id, i2.title, i2.brand, i2.model, i2.year, i2.end_date, " +
                                      "COALESCE(MAX(b2.bid_amount), i2.starting_price) as current_price " +
                                      "FROM Items i1 " +
                                      "JOIN Items i2 ON (i2.brand = i1.brand OR i2.model = i1.model OR i2.title LIKE CONCAT('%', i1.title, '%')) " +
                                      "LEFT JOIN Bids b2 ON i2.item_id = b2.item_id " +
                                      "WHERE i1.item_id = ? AND i2.item_id != ? " +
                                      "AND i2.end_date >= DATE_SUB(NOW(), INTERVAL 1 MONTH) " +
                                      "AND i2.end_date > NOW() " +
                                      "GROUP BY i2.item_id " +
                                      "ORDER BY i2.end_date ASC LIMIT 10";
                    pstmt = conn.prepareStatement(similarSql);
                    pstmt.setInt(1, itemId);
                    pstmt.setInt(2, itemId);
                    rs = pstmt.executeQuery();

                    int similarCount = 0;
                    while (rs.next()) {
                        similarCount++;
        %>
                            <tr>
                                <td><%= rs.getString("title") %></td>
                                <td><%= rs.getString("brand") %></td>
                                <td><%= rs.getString("model") %></td>
                                <td><%= rs.getInt("year") %></td>
                                <td>$<%= String.format("%.2f", rs.getBigDecimal("current_price")) %></td>
                                <td><%= rs.getTimestamp("end_date") %></td>
                                <td><a href="itemDetails.jsp?item_id=<%= rs.getInt("item_id") %>">View</a></td>
                            </tr>
        <%
                    }
                    if (similarCount == 0) {
        %>
                            <tr><td colspan="7" style="text-align:center;">No similar items found</td></tr>
        <%
                    }
        %>
                        </table>
                    </div>
        <%
                } else {
                    out.println("<p>Item not found</p>");
                }
            } catch (Exception e) {
                out.println("<p>Error: " + e.getMessage() + "</p>");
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
        
        <a href="welcome.jsp" class="back-btn">← Back to Dashboard</a>
    </div>
</body>
</html>
