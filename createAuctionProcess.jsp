<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*, com.cs336.pkg.ApplicationDB"%>
<%
    // Get seller_id from session
    Integer sellerId = (Integer) session.getAttribute("user_id");
    if (sellerId == null) {
        response.sendRedirect("index.jsp?error=not_logged_in");
        return;
    }

    // Get form parameters
    String categoryIdStr      = request.getParameter("category_id");
    String title              = request.getParameter("title");
    String description        = request.getParameter("description");
    String brand              = request.getParameter("brand");
    String model              = request.getParameter("model");
    String yearStr            = request.getParameter("year");
    String vin                = request.getParameter("vin");
    String mileageStr         = request.getParameter("mileage");
    String color              = request.getParameter("color");
    String brakes             = request.getParameter("brakes");
    String startingPriceStr   = request.getParameter("starting_price");
    String minPriceStr        = request.getParameter("min_price");
    String bidIncrementStr    = request.getParameter("bid_increment");
    String endDateStr         = request.getParameter("end_date");

    Connection conn = null;
    PreparedStatement pstmt = null;

    try {
        ApplicationDB db = new ApplicationDB();
        conn = db.getConnection();

        // Make user a seller if not already
        String sellerInsert = "INSERT IGNORE INTO Sellers (user_id) VALUES (?)";
        pstmt = conn.prepareStatement(sellerInsert);
        pstmt.setInt(1, sellerId);
        pstmt.executeUpdate();
        pstmt.close();

        // Parse numeric / datetime fields
        int categoryId = Integer.parseInt(categoryIdStr);

        Integer year = (yearStr != null && !yearStr.isEmpty())
                       ? Integer.parseInt(yearStr)
                       : null;

        Integer mileage = (mileageStr != null && !mileageStr.isEmpty())
                         ? Integer.parseInt(mileageStr)
                         : null;

        java.math.BigDecimal startingPrice = new java.math.BigDecimal(startingPriceStr);

        java.math.BigDecimal minPrice = null;
        if (minPriceStr != null && !minPriceStr.isEmpty()) {
            minPrice = new java.math.BigDecimal(minPriceStr);
        }

        java.math.BigDecimal bidIncrement =
            (bidIncrementStr != null && !bidIncrementStr.isEmpty())
                ? new java.math.BigDecimal(bidIncrementStr)
                : new java.math.BigDecimal("1.00");

        // Convert HTML datetime-local (YYYY-MM-DDTHH:MM) to Timestamp
        Timestamp endTimestamp = null;
        if (endDateStr != null && !endDateStr.isEmpty()) {
            String normalized = endDateStr.replace("T", " ") + ":00";
            endTimestamp = Timestamp.valueOf(normalized);
        }

        // Insert new auction item (now with category_id)
        String sql = "INSERT INTO Items (" +
                     "seller_id, category_id, title, description, brand, model, year, vin, " +
                     "mileage, color, brakes, starting_price, min_price, bid_increment, start_date, end_date" +
                     ") VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, NOW(), ?)";

        pstmt = conn.prepareStatement(sql, Statement.RETURN_GENERATED_KEYS);
        int idx = 1;

        pstmt.setInt(idx++, sellerId);
        pstmt.setInt(idx++, categoryId);
        pstmt.setString(idx++, title);
        pstmt.setString(idx++, description);
        pstmt.setString(idx++, brand);
        pstmt.setString(idx++, model);

        if (year != null) {
            pstmt.setInt(idx++, year);
        } else {
            pstmt.setNull(idx++, java.sql.Types.INTEGER);
        }

        pstmt.setString(idx++, vin);

        if (mileage != null) {
            pstmt.setInt(idx++, mileage);
        } else {
            pstmt.setNull(idx++, java.sql.Types.INTEGER);
        }

        pstmt.setString(idx++, color);
        pstmt.setString(idx++, brakes);
        pstmt.setBigDecimal(idx++, startingPrice);

        if (minPrice != null) {
            pstmt.setBigDecimal(idx++, minPrice);
        } else {
            pstmt.setNull(idx++, java.sql.Types.DECIMAL);
        }

        pstmt.setBigDecimal(idx++, bidIncrement);
        pstmt.setTimestamp(idx++, endTimestamp);

        int rowsInserted = pstmt.executeUpdate();
        
        // Get the generated item_id
        int newItemId = 0;
        ResultSet generatedKeys = pstmt.getGeneratedKeys();
        if (generatedKeys.next()) {
            newItemId = generatedKeys.getInt(1);
        }
        generatedKeys.close();
        pstmt.close();

        if (rowsInserted > 0 && newItemId > 0) {
            // Check for users with alerts matching this item
            String alertSql = "SELECT DISTINCT a.buyer_id, a.keyword, a.max_price FROM Alerts a " +
                            "WHERE (a.keyword IS NULL " +
                            "   OR LOWER(?) LIKE LOWER(CONCAT('%', a.keyword, '%')) " +
                            "   OR LOWER(?) LIKE LOWER(CONCAT('%', a.keyword, '%')) " +
                            "   OR LOWER(?) LIKE LOWER(CONCAT('%', a.keyword, '%'))) " +
                            "AND (a.max_price IS NULL OR a.max_price >= ?)";
            pstmt = conn.prepareStatement(alertSql);
            pstmt.setString(1, title);
            pstmt.setString(2, brand != null ? brand : "");
            pstmt.setString(3, model != null ? model : "");
            pstmt.setBigDecimal(4, startingPrice);
            ResultSet rsAlerts = pstmt.executeQuery();
            
            // Send notifications to users with matching alerts
            while (rsAlerts.next()) {
                int buyerId = rsAlerts.getInt("buyer_id");
                String alertKeyword = rsAlerts.getString("keyword");
                String notifMsg = "🔔 New auction matching your alert" +
                                (alertKeyword != null ? " ('" + alertKeyword + "')" : "") + 
                                ": " + title;
                if (brand != null && !brand.isEmpty()) {
                    notifMsg += " - " + brand;
                }
                if (model != null && !model.isEmpty()) {
                    notifMsg += " " + model;
                }
                notifMsg += " | Starting at $" + startingPriceStr + 
                           " | [VIEW_ITEM:" + newItemId + "]";
                
                PreparedStatement notifStmt = conn.prepareStatement(
                    "INSERT INTO Notifications (user_id, message) VALUES (?, ?)"
                );
                notifStmt.setInt(1, buyerId);
                notifStmt.setString(2, notifMsg);
                notifStmt.executeUpdate();
                notifStmt.close();
            }
            rsAlerts.close();
            pstmt.close();
            
            response.sendRedirect("myAuctions.jsp?success=auction_created");
        } else {
            response.sendRedirect("createAuction.jsp?error=failed");
        }

    } catch (Exception e) {
        out.println("<h3>Error creating auction:</h3>");
        out.println("<p>" + e.getMessage() + "</p>");
        e.printStackTrace();
    } finally {
        if (pstmt != null) try { pstmt.close(); } catch (Exception e) {}
        if (conn != null) {
            ApplicationDB db = new ApplicationDB();
            db.closeConnection(conn);
        }
    }
%>
