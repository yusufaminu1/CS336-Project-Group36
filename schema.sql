CREATE USER IF NOT EXISTS 'cs336user'@'localhost' IDENTIFIED BY 'cs336pass';
GRANT ALL PRIVILEGES ON BuyMeAuction.* TO 'cs336user'@'localhost';

-- ==========================================
-- 0. CLEANUP
-- ==========================================
DROP DATABASE IF EXISTS buymeauction;
CREATE DATABASE buymeauction;
USE buymeauction;

-- ==========================================
-- 1. SUPERTYPES (Base Entities)
-- ==========================================

-- Users Supertype
-- Constraint: {overlapping, complete} -> Users must be Buyer or Seller (or both).
CREATE TABLE Users (
    user_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL, 
    name VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    phone VARCHAR(20),
    user_type ENUM('end_user','customer_rep','admin') NOT NULL,
    created_at TIMESTAMP NULL DEFAULT CURRENT_TIMESTAMP
);

-- Staff Supertype
-- Constraint: {disjoint, complete} -> Staff must be Admin OR Customer Rep (not both).
CREATE TABLE Staff (
    employee_id INT AUTO_INCREMENT PRIMARY KEY,
    username VARCHAR(50) NOT NULL UNIQUE,
    password VARCHAR(255) NOT NULL,
    hire_date DATE NOT NULL
);

-- ==========================================
-- 2. SUBTYPES (Roles)
-- ==========================================

-- Buyer Subtype
-- References Users.user_id directly.
CREATE TABLE Buyers (
    user_id INT PRIMARY KEY,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- Seller Subtype
-- References Users.user_id directly.
CREATE TABLE Sellers (
    user_id INT PRIMARY KEY,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- Admin Subtype
-- References Staff.employee_id
CREATE TABLE Admins (
    admin_id INT PRIMARY KEY,
    FOREIGN KEY (admin_id) REFERENCES Staff(employee_id) ON DELETE CASCADE
);

-- Customer Rep Subtype
-- References both Staff.employee_id and Users.user_id
CREATE TABLE Customer_Reps (
    rep_id INT PRIMARY KEY,
    user_id INT NOT NULL,
    FOREIGN KEY (rep_id) REFERENCES Staff(employee_id) ON DELETE CASCADE,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- ==========================================
-- 3. CORE ENTITIES
-- ==========================================

-- Category hierarchy (Vehicle -> Car/Truck/Motorbike/ForeignCar)
CREATE TABLE Categories (
    category_id INT AUTO_INCREMENT PRIMARY KEY,
    name        VARCHAR(50) NOT NULL,
    parent_id   INT NULL,
    FOREIGN KEY (parent_id) REFERENCES Categories(category_id)
);

-- Seed category hierarchy
INSERT INTO Categories (name, parent_id)
VALUES ('Vehicle', NULL);

-- All children use the Vehicle row as parent
INSERT INTO Categories (name, parent_id)
VALUES
  ('Car',        LAST_INSERT_ID()),
  ('Truck',      LAST_INSERT_ID()),
  ('Motorbike',  LAST_INSERT_ID()),
  ('ForeignCar', LAST_INSERT_ID());

-- Items Table (vehicles as items, linked to category)
CREATE TABLE Items (
    item_id INT AUTO_INCREMENT PRIMARY KEY,
    seller_id INT NOT NULL,

    -- Category requirement
    category_id INT NOT NULL,

    -- Item Details (vehicle-specific)
    title VARCHAR(255) NOT NULL,
    description TEXT,
    brand VARCHAR(100),
    model VARCHAR(100),
    year INT,
    vin VARCHAR(50) UNIQUE,
    mileage INT,
    color VARCHAR(50),
    brakes VARCHAR(100),

    -- Auction Details
    starting_price DECIMAL(10, 2) NOT NULL,
    min_price DECIMAL(10, 2),
    bid_increment DECIMAL(10, 2) DEFAULT 1.00,
    start_date DATETIME NOT NULL,
    end_date DATETIME NOT NULL,

    CONSTRAINT fk_items_seller
        FOREIGN KEY (seller_id) REFERENCES Sellers(user_id),
    CONSTRAINT fk_items_category
        FOREIGN KEY (category_id) REFERENCES Categories(category_id)
);


-- ==========================================
-- 4. RELATIONSHIPS (Diamonds)
-- ==========================================

-- Bids Relationship
-- Connects Buyer and Item (M:N)
CREATE TABLE Bids (
    bid_id INT AUTO_INCREMENT PRIMARY KEY,
    item_id INT NOT NULL,
    buyer_id INT NOT NULL,
    
    bid_amount DECIMAL(10, 2) NOT NULL,
    bid_time DATETIME DEFAULT CURRENT_TIMESTAMP,
    auto_bid_limit DECIMAL(10, 2), -- Attribute from diagram
    
    FOREIGN KEY (item_id) REFERENCES Items(item_id),
    FOREIGN KEY (buyer_id) REFERENCES Buyers(user_id)
);

-- Alerts Relationship
-- Connects Buyer and Item (M:N)
-- Interpretation: A buyer sets an alert for a specific item with specific criteria
CREATE TABLE Alerts (
    alert_id INT AUTO_INCREMENT PRIMARY KEY,
    buyer_id INT NOT NULL,
    item_id INT NOT NULL,
    
    -- Attributes from the 'Alerts' diamond
    keyword VARCHAR(100),
    max_price DECIMAL(10, 2),
    min_price DECIMAL(10, 2),
    
    FOREIGN KEY (buyer_id) REFERENCES Buyers(user_id),
    FOREIGN KEY (item_id) REFERENCES Items(item_id)
);


-- Questions Table
-- Stores customer questions and customer representative answers
CREATE TABLE Questions (
    question_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    rep_id INT,
    question_text TEXT NOT NULL,
    answer_text TEXT,
    asked_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    answered_at DATETIME,
    
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE,
    FOREIGN KEY (rep_id) REFERENCES Customer_Reps(rep_id) ON DELETE SET NULL
);

-- ==========================================
-- 5. NOTIFICATIONS
-- ==========================================

-- Notifications Table
-- Stores alerts for users (bidding, outbid, etc.)
CREATE TABLE Notifications (
    notification_id INT AUTO_INCREMENT PRIMARY KEY,
    user_id INT NOT NULL,
    message TEXT NOT NULL,
    is_read BOOLEAN DEFAULT FALSE,
    created_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (user_id) REFERENCES Users(user_id) ON DELETE CASCADE
);

-- Auction Winners Table
-- Records the winner of each closed auction
CREATE TABLE Auction_Winners (
    item_id INT PRIMARY KEY,
    winner_id INT,
    winning_bid DECIMAL(10, 2),
    closed_at DATETIME DEFAULT CURRENT_TIMESTAMP,
    reserve_met BOOLEAN NOT NULL,
    FOREIGN KEY (item_id) REFERENCES Items(item_id) ON DELETE CASCADE,
    FOREIGN KEY (winner_id) REFERENCES Buyers(user_id) ON DELETE SET NULL
);

-- ==========================================
-- 5. SEED DATA
-- ==========================================

-- Admin user (for login via Users)
INSERT INTO Users (username, password, name, email, user_type)
VALUES ("admin", "admin123", "admin", "admin123@gmail.com", "admin");

-- Admin as staff
INSERT INTO Staff (username, password, hire_date)
VALUES ("admin", "admin123", "2025-11-07");

-- Make that staff member an Admin
INSERT INTO Admins (admin_id)
SELECT employee_id FROM Staff WHERE username = "admin";

-- Customer rep user (for login via Users)
INSERT INTO Users (username, password, name, email, user_type)
VALUES ("rep", "rep123", "rep", "rep123@gmail.com", "customer_rep");

-- Customer Rep as staff
INSERT INTO Staff (username, password, hire_date)
VALUES ("rep", "rep123", "2025-11-07");

-- Make that staff member an Customer rep
INSERT INTO Customer_Reps (rep_id, user_id)
SELECT s.employee_id, u.user_id 
FROM Staff s, Users u 
WHERE s.username = "rep" AND u.username = "rep";


