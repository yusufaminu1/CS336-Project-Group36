<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    // Check if user is logged in and is an Admin
    if (session.getAttribute("loggedIn") == null || 
        !"Admin".equalsIgnoreCase((String) session.getAttribute("userType"))) {
        response.sendRedirect("index.jsp");
        return;
    }
    String username = (String) session.getAttribute("username");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Admin Dashboard - BuyMe Auction</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .admin-container {
            max-width: 1200px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 { 
            color: #dc3545; 
            text-align: center;
            margin-bottom: 10px;
        }
        .admin-badge {
            text-align: center;
            color: #721c24;
            background-color: #f8d7da;
            border: 1px solid #f5c6cb;
            padding: 10px;
            border-radius: 4px;
            margin-bottom: 30px;
        }
        .user-info {
            margin: 20px 0;
            padding: 15px;
            background-color: #f8f9fa;
            border-radius: 4px;
            text-align: center;
        }
        .actions {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(300px, 1fr));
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
            display: block;
        }
        .action-card:hover {
            transform: translateY(-5px);
            box-shadow: 0 5px 20px rgba(0, 0, 0, 0.2);
        }
        .action-card.reports {
            background: linear-gradient(135deg, #4CAF50 0%, #45a049 100%);
        }
        .action-card.reps {
            background: linear-gradient(135deg, #FF9800 0%, #F57C00 100%);
        }
        .action-card.users {
            background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
        }
        .action-card.sales {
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
    <div class="admin-container">
        <h2>🛡️ Admin Dashboard</h2>
        <div class="admin-badge">
            <strong>Administrator Access</strong>
        </div>
        <div class="user-info">
            <p><strong>Logged in as:</strong> <%= username %></p>
            <p><strong>Role:</strong> System Administrator</p>
        </div>

        <div class="actions">
            <a href="adminReports.jsp" class="action-card reports">
                <h3>📊 View Reports</h3>
                <p>Sales reports, earnings per item, best-selling items, and top buyers</p>
            </a>

            <a href="manageReps.jsp" class="action-card reps">
                <h3>👥 Manage Customer Reps</h3>
                <p>Create, view, edit, and delete customer representative accounts</p>
            </a>

            <a href="manageUsers.jsp" class="action-card users">
                <h3>👤 Manage Users</h3>
                <p>View all users and their account details</p>
            </a>
        </div>

        <a href="logout.jsp" class="logout-btn">Logout</a>
    </div>
</body>
</html>
