<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*"%>
<%@ page import="com.cs336.pkg.ApplicationDB"%>
<%
    // Check if user is logged in
    if (session.getAttribute("loggedIn") == null) {
        response.sendRedirect("index.jsp");
        return;
    }
    
    Integer userId = (Integer) session.getAttribute("user_id");
    String username = (String) session.getAttribute("username");
    String action = request.getParameter("action");
    String message = "";
    
    // Handle question submission
    if ("submit".equals(action)) {
        String questionText = request.getParameter("question_text");
        
        if (questionText != null && !questionText.trim().isEmpty()) {
            Connection conn = null;
            PreparedStatement pstmt = null;
            
            try {
                ApplicationDB dao = new ApplicationDB();
                conn = dao.getConnection();
                
                String insertQuery = "INSERT INTO Questions (user_id, question_text) VALUES (?, ?)";
                pstmt = conn.prepareStatement(insertQuery);
                pstmt.setInt(1, userId);
                pstmt.setString(2, questionText.trim());
                
                int rows = pstmt.executeUpdate();
                if (rows > 0) {
                    message = "Your question has been submitted! A customer representative will answer it soon.";
                } else {
                    message = "Error: Failed to submit question.";
                }
            } catch (SQLException e) {
                message = "Error submitting question: " + e.getMessage();
            } finally {
                if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
                if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
            }
        } else {
            message = "Error: Question cannot be empty.";
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Ask a Question - BuyMe Auction</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .container {
            max-width: 1000px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 { 
            color: #28a745; 
            text-align: center;
        }
        .message {
            padding: 15px;
            margin: 20px 0;
            border-radius: 4px;
            background-color: #d4edda;
            color: #155724;
            border: 1px solid #c3e6cb;
        }
        .error {
            background-color: #f8d7da;
            color: #721c24;
            border-color: #f5c6cb;
        }
        .form-section {
            background-color: #f8f9fa;
            padding: 30px;
            margin: 20px 0;
            border-radius: 4px;
        }
        .form-group {
            margin-bottom: 20px;
        }
        label {
            display: block;
            margin-bottom: 8px;
            font-weight: bold;
            color: #333;
        }
        textarea {
            width: 100%;
            padding: 12px;
            border: 1px solid #ddd;
            border-radius: 4px;
            box-sizing: border-box;
            min-height: 150px;
            font-family: Arial, sans-serif;
            font-size: 14px;
        }
        button {
            padding: 12px 30px;
            background-color: #28a745;
            color: white;
            border: none;
            border-radius: 4px;
            cursor: pointer;
            font-size: 16px;
        }
        button:hover { background-color: #218838; }
        .back-btn {
            display: inline-block;
            margin-top: 20px;
            padding: 10px 20px;
            background-color: #6c757d;
            color: white;
            text-decoration: none;
            border-radius: 4px;
        }
        .back-btn:hover { background-color: #5a6268; }
        .questions-section {
            margin-top: 40px;
        }
        .question-card {
            background-color: #fff;
            padding: 20px;
            margin: 15px 0;
            border-radius: 4px;
            border: 1px solid #ddd;
            box-shadow: 0 1px 3px rgba(0,0,0,0.1);
        }
        .question-header {
            display: flex;
            justify-content: space-between;
            margin-bottom: 10px;
            padding-bottom: 10px;
            border-bottom: 1px solid #eee;
        }
        .question-meta {
            font-size: 13px;
            color: #666;
        }
        .question-text {
            font-size: 15px;
            margin: 15px 0;
            color: #333;
            line-height: 1.6;
        }
        .answer-section {
            margin-top: 15px;
            padding: 15px;
            background-color: #e7f3ff;
            border-radius: 4px;
            border-left: 4px solid #0066cc;
        }
        .answer-label {
            font-weight: bold;
            color: #0066cc;
            margin-bottom: 8px;
        }
        .answer-text {
            color: #333;
            line-height: 1.6;
        }
        .badge {
            padding: 4px 10px;
            border-radius: 4px;
            font-size: 12px;
            font-weight: bold;
        }
        .badge-pending {
            background-color: #ffc107;
            color: black;
        }
        .badge-answered {
            background-color: #28a745;
            color: white;
        }
        .no-questions {
            text-align: center;
            padding: 40px;
            color: #666;
            font-style: italic;
        }
    </style>
</head>
<body>
    <div class="container">
        <h2>❓ Ask a Question</h2>
        
        <% if (!message.isEmpty()) { %>
            <div class="message <%= message.contains("Error") ? "error" : "" %>">
                <%= message %>
            </div>
        <% } %>
        
        <!-- Ask Question Form -->
        <div class="form-section">
            <h3>Submit Your Question</h3>
            <p style="color: #666; margin-bottom: 20px;">
                Have a question about our auction system? Ask here and our customer service team will respond as soon as possible.
            </p>
            <form method="post" action="askQuestion.jsp">
                <input type="hidden" name="action" value="submit">
                <div class="form-group">
                    <label for="question_text">Your Question:</label>
                    <textarea id="question_text" name="question_text" required 
                              placeholder="Type your question here..."></textarea>
                </div>
                <button type="submit">Submit Question</button>
            </form>
        </div>
      
        <!-- Browse All Q&A Section -->
        <div class="form-section" style="margin: 40px 0;">
            <h3>🔍 Browse All Questions & Answers</h3>
            <p style="color: #666; margin-bottom: 20px;">
                Search through all questions and answers from the community.
            </p>
            <form method="get" action="askQuestion.jsp" style="margin-bottom: 20px;">
                <input type="text" name="search_keyword" placeholder="Search by keyword..." 
                       value="<%= request.getParameter("search_keyword") != null ? request.getParameter("search_keyword") : "" %>"
                       style="width: 70%; padding: 10px; border: 1px solid #ddd; border-radius: 4px;">
                <button type="submit" style="padding: 10px 20px;">Search</button>
                <% if (request.getParameter("search_keyword") != null && !request.getParameter("search_keyword").trim().isEmpty()) { %>
                    <a href="askQuestion.jsp" style="padding: 10px 20px; background: #6c757d; color: white; text-decoration: none; border-radius: 4px; margin-left: 10px; display: inline-block;">Clear</a>
                <% } %>
            </form>
            
            <%
                String searchKeyword = request.getParameter("search_keyword");
                {
                    Connection connBrowse = null;
                    PreparedStatement pstmtBrowse = null;
                    ResultSet rsBrowse = null;
                    int browseCount = 0;
                    
                    try {
                        ApplicationDB dao = new ApplicationDB();
                        connBrowse = dao.getConnection();
                        
                        String browseQuery;
                        if (searchKeyword != null && !searchKeyword.trim().isEmpty()) {
                            browseQuery = "SELECT q.question_id, q.question_text, q.answer_text, " +
                                        "q.asked_at, q.answered_at, " +
                                        "u.username as asker, rep_u.username as rep_username " +
                                        "FROM Questions q " +
                                        "JOIN Users u ON q.user_id = u.user_id " +
                                        "LEFT JOIN Customer_Reps cr ON q.rep_id = cr.rep_id " +
                                        "LEFT JOIN Staff s ON cr.rep_id = s.employee_id " +
                                        "LEFT JOIN Users rep_u ON s.username = rep_u.username " +
                                        "WHERE (q.question_text LIKE ? OR q.answer_text LIKE ?) " +
                                        "ORDER BY q.asked_at DESC LIMIT 50";
                            pstmtBrowse = connBrowse.prepareStatement(browseQuery);
                            String keyword = "%" + searchKeyword.trim() + "%";
                            pstmtBrowse.setString(1, keyword);
                            pstmtBrowse.setString(2, keyword);
                        } else {
                            browseQuery = "SELECT q.question_id, q.question_text, q.answer_text, " +
                                        "q.asked_at, q.answered_at, " +
                                        "u.username as asker, rep_u.username as rep_username " +
                                        "FROM Questions q " +
                                        "JOIN Users u ON q.user_id = u.user_id " +
                                        "LEFT JOIN Customer_Reps cr ON q.rep_id = cr.rep_id " +
                                        "LEFT JOIN Staff s ON cr.rep_id = s.employee_id " +
                                        "LEFT JOIN Users rep_u ON s.username = rep_u.username " +
                                        "WHERE q.answer_text IS NOT NULL " +
                                        "ORDER BY q.asked_at DESC LIMIT 50";
                            pstmtBrowse = connBrowse.prepareStatement(browseQuery);
                        }
                        
                        rsBrowse = pstmtBrowse.executeQuery();
                        
                        out.println("<div style='max-height: 600px; overflow-y: auto; border: 1px solid #ddd; border-radius: 4px; padding: 15px;'>");
                        
                        while (rsBrowse.next()) {
                            browseCount++;
                            String questionText = rsBrowse.getString("question_text");
                            String answerText = rsBrowse.getString("answer_text");
                            Timestamp askedAt = rsBrowse.getTimestamp("asked_at");
                            Timestamp answeredAt = rsBrowse.getTimestamp("answered_at");
                            String asker = rsBrowse.getString("asker");
                            String repUsername = rsBrowse.getString("rep_username");
                            boolean isAnswered = answerText != null && !answerText.isEmpty();
            %>
                <div class="question-card" style="margin: 10px 0;">
                    <div class="question-header">
                        <div class="question-meta">
                            <strong>Asked by:</strong> <%= asker %> | <strong>Date:</strong> <%= askedAt %>
                        </div>
                        <span class="badge <%= isAnswered ? "badge-answered" : "badge-pending" %>">
                            <%= isAnswered ? "Answered" : "Pending" %>
                        </span>
                    </div>
                    
                    <div class="question-text">
                        <strong>Q:</strong> <%= questionText %>
                    </div>
                    
                    <% if (isAnswered) { %>
                        <div class="answer-section">
                            <div class="answer-label">Answer from <%= repUsername %>:</div>
                            <div class="answer-text">
                                <%= answerText %>
                            </div>
                            <div class="question-meta" style="margin-top: 10px;">
                                <strong>Answered:</strong> <%= answeredAt %>
                            </div>
                        </div>
                    <% } %>
                </div>
            <%
                        }
                        
                        if (browseCount == 0) {
                            if (searchKeyword != null && !searchKeyword.trim().isEmpty()) {
                                out.println("<div class='no-questions'>No questions found matching your search.</div>");
                            } else {
                                out.println("<div class='no-questions'>No questions have been answered yet.</div>");
                            }
                        }
                        
                        out.println("</div>");
                    } catch (Exception e) {
                        out.println("<div class='message error'>Error loading Q&A: " + e.getMessage() + "</div>");
                    } finally {
                        if (rsBrowse != null) try { rsBrowse.close(); } catch (SQLException e) {}
                        if (pstmtBrowse != null) try { pstmtBrowse.close(); } catch (SQLException e) {}
                        if (connBrowse != null) try { new ApplicationDB().closeConnection(connBrowse); } catch (Exception e) {}
                    }
                }
            %>
        </div>
        
        <!-- My Questions History -->
        <div class="questions-section">
            <h3>Your Previous Questions</h3>
            <%
                Connection conn = null;
                PreparedStatement pstmt = null;
                ResultSet rs = null;
                boolean hasQuestions = false;
                
                try {
                    ApplicationDB dao = new ApplicationDB();
                    conn = dao.getConnection();
                    
                    String query = "SELECT q.question_id, q.question_text, q.answer_text, " +
                                  "q.asked_at, q.answered_at, " +
                                  "rep_u.username as rep_username " +
                                  "FROM Questions q " +
                                  "LEFT JOIN Customer_Reps cr ON q.rep_id = cr.rep_id " +
                                  "LEFT JOIN Staff s ON cr.rep_id = s.employee_id " +
                                  "LEFT JOIN Users rep_u ON s.username = rep_u.username " +
                                  "WHERE q.user_id = ? " +
                                  "ORDER BY q.asked_at DESC";
                    pstmt = conn.prepareStatement(query);
                    pstmt.setInt(1, userId);
                    rs = pstmt.executeQuery();
                    
                    while (rs.next()) {
                        hasQuestions = true;
                        String questionText = rs.getString("question_text");
                        String answerText = rs.getString("answer_text");
                        Timestamp askedAt = rs.getTimestamp("asked_at");
                        Timestamp answeredAt = rs.getTimestamp("answered_at");
                        String repUsername = rs.getString("rep_username");
                        
                        boolean isAnswered = answerText != null && !answerText.isEmpty();
            %>
                <div class="question-card">
                    <div class="question-header">
                        <div class="question-meta">
                            <strong>Asked:</strong> <%= askedAt %>
                        </div>
                        <span class="badge <%= isAnswered ? "badge-answered" : "badge-pending" %>">
                            <%= isAnswered ? "Answered" : "Pending" %>
                        </span>
                    </div>
                    
                    <div class="question-text">
                        <strong>Q:</strong> <%= questionText %>
                    </div>
                    
                    <% if (isAnswered) { %>
                        <div class="answer-section">
                            <div class="answer-label">Answer from <%= repUsername %>:</div>
                            <div class="answer-text">
                                <%= answerText %>
                            </div>
                            <div class="question-meta" style="margin-top: 10px;">
                                <strong>Answered:</strong> <%= answeredAt %>
                            </div>
                        </div>
                    <% } else { %>
                        <div style="color: #856404; font-style: italic; margin-top: 10px;">
                            ⏳ Waiting for customer service response...
                        </div>
                    <% } %>
                </div>
            <%
                    }
                    
                    if (!hasQuestions) {
            %>
                <div class="no-questions">
                    You haven't asked any questions yet.
                </div>
            <%
                    }
                } catch (Exception e) {
                    out.println("<div class='message error'>Error loading questions: " + e.getMessage() + "</div>");
                } finally {
                    if (rs != null) try { rs.close(); } catch (SQLException e) {}
                    if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
                    if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
                }
            %>
        </div>
        
        <a href="welcome.jsp" class="back-btn">← Back to Dashboard</a>
    </div>
</body>
</html>
