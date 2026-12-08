<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    // Check if user is logged in and is a Customer Rep
    if (session.getAttribute("loggedIn") == null || 
        !"Customer_Rep".equalsIgnoreCase((String) session.getAttribute("userType"))) {
        response.sendRedirect("index.jsp");
        return;
    }
    String username = (String) session.getAttribute("username");
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Customer Rep Dashboard - BuyMe Auction</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .rep-container {
            max-width: 1200px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 { 
            color: #0066cc; 
            text-align: center;
            margin-bottom: 10px;
        }
        .rep-badge {
            text-align: center;
            color: #004085;
            background-color: #cce5ff;
            border: 1px solid #b8daff;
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
            grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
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
        .action-card.questions {
            background: linear-gradient(135deg, #4CAF50 0%, #45a049 100%);
        }
        .action-card.users {
            background: linear-gradient(135deg, #FF9800 0%, #F57C00 100%);
        }
        .action-card.bids {
            background: linear-gradient(135deg, #2196F3 0%, #1976D2 100%);
        }
        .action-card.auctions {
            background: linear-gradient(135deg, #9C27B0 0%, #7B1FA2 100%);
        }
        .action-card.browse {
            background: linear-gradient(135deg, #00BCD4 0%, #0097A7 100%);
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
    <div class="rep-container">
        <h2>🎧 Customer Representative Dashboard</h2>
        <div class="rep-badge">
            <strong>Customer Support Representative Access</strong>
        </div>
        <div class="user-info">
            <p><strong>Logged in as:</strong> <%= username %></p>
            <p><strong>Role:</strong> Customer Service Representative</p>
        </div>

        <div class="actions">
            <a href="answerQuestions.jsp" class="action-card questions">
                <h3>❓ Answer Questions</h3>
                <p>View and respond to customer questions</p>
            </a>

            <a href="editUserAccounts.jsp" class="action-card users">
                <h3>✏️ Edit User Accounts</h3>
                <p>Modify customer account information</p>
            </a>

            <a href="removeBids.jsp" class="action-card bids">
                <h3>🔨 Remove Bids</h3>
                <p>Delete inappropriate or fraudulent bids</p>
            </a>

            <a href="removeAuctions.jsp" class="action-card auctions">
                <h3>🗑️ Remove Auctions</h3>
                <p>Delete problematic auction listings</p>
            </a>
        </div>

        <a href="logout.jsp" class="logout-btn">Logout</a>
    </div>
</body>
</html>
