<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%
    if (session.getAttribute("loggedIn") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
    String username = (String) session.getAttribute("username");
%>
<!DOCTYPE html>
<html>
<head>
    <title>Create Auction</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .container {
            max-width: 800px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 {
            color: #FF9800;
            text-align: center;
        }
        .form-group {
            margin-bottom: 20px;
        }
        label {
            display: block;
            margin-bottom: 5px;
            color: #555;
            font-weight: bold;
        }
        input[type="text"],
        input[type="number"],
        input[type="datetime-local"],
        textarea,
        select {
            width: 100%;
            padding: 10px;
            border: 1px solid #ddd;
            border-radius: 4px;
            box-sizing: border-box;
            font-size: 14px;
        }
        textarea {
            min-height: 100px;
            resize: vertical;
        }
        .form-row {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 15px;
        }
        button {
            width: 100%;
            padding: 12px;
            background-color: #FF9800;
            color: white;
            border: none;
            border-radius: 4px;
            cursor: pointer;
            font-size: 16px;
            margin-top: 10px;
        }
        button:hover {
            background-color: #F57C00;
        }
        .back-link {
            display: inline-block;
            margin-bottom: 20px;
            color: #2196F3;
            text-decoration: none;
        }
        .back-link:hover {
            text-decoration: underline;
        }
        .help-text {
            font-size: 12px;
            color: #777;
            margin-top: 3px;
        }
    </style>
</head>
<body>
    <div class="container">
        <a href="welcome.jsp" class="back-link">← Back to Dashboard</a>
        <h2>Create New Auction</h2>
        
        <form action="createAuctionProcess.jsp" method="post">
            <!-- NEW: Category dropdown to satisfy hierarchy requirement -->
            <div class="form-group">
                <label for="category_id">Vehicle Type:</label>
                <select id="category_id" name="category_id" required>
                    <!--
                        These IDs assume:
                        1 = Vehicle (parent, not selectable here)
                        2 = Car
                        3 = Truck
                        4 = Motorbike
                        5 = ForeignCar
                    -->
                    <option value="" disabled selected>Select a type</option>
                    <option value="2">Car</option>
                    <option value="3">Truck</option>
                    <option value="4">Motorbike</option>
                    <option value="5">Foreign Car</option>
                </select>
                <div class="help-text">
                    All items are Vehicles; choose a specific subcategory.
                </div>
            </div>
            <!-- END NEW -->

            <div class="form-group">
                <label for="title">Item Title:</label>
                <input type="text" id="title" name="title" required maxlength="255">
            </div>
            
            <div class="form-group">
                <label for="description">Description:</label>
                <textarea id="description" name="description" required></textarea>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="brand">Brand:</label>
                    <input type="text" id="brand" name="brand" maxlength="100">
                </div>
                
                <div class="form-group">
                    <label for="model">Model:</label>
                    <input type="text" id="model" name="model" maxlength="100">
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="year">Year:</label>
                    <input type="number" id="year" name="year" min="1900" max="2025">
                </div>
                
                <div class="form-group">
                    <label for="color">Color:</label>
                    <input type="text" id="color" name="color" maxlength="50">
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="vin">VIN (Vehicle Identification Number):</label>
                    <input type="text" id="vin" name="vin" maxlength="50">
                </div>
                
                <div class="form-group">
                    <label for="mileage">Mileage:</label>
                    <input type="number" id="mileage" name="mileage" min="0">
                </div>
            </div>
            
            <div class="form-group">
                <label for="brakes">Brakes:</label>
                <input type="text" id="brakes" name="brakes" maxlength="100">
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="starting_price">Starting Price ($):</label>
                    <input type="number" id="starting_price" name="starting_price" step="0.01" min="0.01" required>
                </div>
                
                <div class="form-group">
                    <label for="min_price">Reserve Price ($):</label>
                    <input type="number" id="min_price" name="min_price" step="0.01" min="0">
                    <div class="help-text">Minimum price to accept (hidden from buyers). Leave empty for no reserve.</div>
                </div>
            </div>
            
            <div class="form-row">
                <div class="form-group">
                    <label for="bid_increment">Bid Increment ($):</label>
                    <input type="number" id="bid_increment" name="bid_increment" step="0.01" value="1.00" min="0.01">
                    <div class="help-text">Minimum amount to increase each bid</div>
                </div>
                
                <div class="form-group">
                    <label for="end_date">Auction End Date & Time:</label>
                    <input type="datetime-local" id="end_date" name="end_date" required>
                </div>
            </div>
            
            <button type="submit">Create Auction</button>
        </form>
    </div>
</body>
</html>
