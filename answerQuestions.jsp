<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8"%>
<%@ page import="java.sql.*"%>
<%@ page import="com.cs336.pkg.ApplicationDB"%>
<%
    // Check if user is logged in and is a Customer Rep
    if (session.getAttribute("loggedIn") == null || 
        !"Customer_Rep".equalsIgnoreCase((String) session.getAttribute("userType"))) {
        response.sendRedirect("index.jsp");
        return;
    }
    
    Integer userId = (Integer) session.getAttribute("user_id");
    String action = request.getParameter("action");
    String message = "";
    
    // Handle answer submission
    if ("answer".equals(action)) {
        int questionId = Integer.parseInt(request.getParameter("question_id"));
        String answerText = request.getParameter("answer_text");
        
        Connection conn = null;
        PreparedStatement pstmt = null;
        
        try {
            ApplicationDB dao = new ApplicationDB();
            conn = dao.getConnection();
            
            // Get rep_id from user_id
            String getRepId = "SELECT rep_id FROM Customer_Reps WHERE user_id = ?";
            pstmt = conn.prepareStatement(getRepId);
            pstmt.setInt(1, userId);
            ResultSet rs = pstmt.executeQuery();
            
            if (rs.next()) {
                int repId = rs.getInt("rep_id");
                rs.close();
                pstmt.close();
                
                // Update the question with answer
                String updateQuery = "UPDATE Questions SET answer_text = ?, rep_id = ?, answered_at = NOW() WHERE question_id = ?";
                pstmt = conn.prepareStatement(updateQuery);
                pstmt.setString(1, answerText);
                pstmt.setInt(2, repId);
                pstmt.setInt(3, questionId);
                pstmt.executeUpdate();
                
                message = "Answer submitted successfully!";
            }
        } catch (SQLException e) {
            message = "Error submitting answer: " + e.getMessage();
        } finally {
            if (pstmt != null) try { pstmt.close(); } catch (SQLException e) {}
            if (conn != null) try { new ApplicationDB().closeConnection(conn); } catch (Exception e) {}
        }
    }
%>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>Answer Customer Questions</title>
    <style>
        body {
            font-family: Arial, sans-serif;
            margin: 0;
            padding: 20px;
            background-color: #f0f0f0;
        }
        .container {
            max-width: 1200px;
            margin: 0 auto;
            background-color: white;
            padding: 40px;
            border-radius: 8px;
            box-shadow: 0 2px 10px rgba(0, 0, 0, 0.1);
        }
        h2 { color: #0066cc; }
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
        .question-card {
            background-color: #f8f9fa;
            padding: 20px;
            margin: 20px 0;
            border-radius: 4px;
            border-left: 4px solid #0066cc;
        }
        .question-header {
            display: flex;
            justify-content: space-between;
            margin-bottom: 10px;
        }
        .question-meta {
            font-size: 14px;
            color: #666;
        }
        .question-text {
            font-size: 16px;
            margin: 15px 0;
            color: #333;
        }
        .answer-section {
            margin-top: 15px;
            padding-top: 15px;
            border-top: 1px solid #ddd;
        }
        .answered {
            border-left-color: #28a745;
        }
        .answer-text {
            background-color: #e7f3ff;
            padding: 15px;
            border-radius: 4px;
            margin: 10px 0;
        }
        textarea {
            width: 100%;
            padding: 10px;
            border: 1px solid #ddd;
            border-radius: 4px;
            box-sizing: border-box;
            min-height: 100px;
            font-family: Arial, sans-serif;
        }
        button {
            padding: 10px 20px;
            background-color: #28a745;
            color: white;
            border: none;
            border-radius: 4px;
            cursor: pointer;
            margin-top: 10px;
        }
        button:hover { background-color: #218838; }
        .badge {
            padding: 4px 8px;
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
        .no-questions {
            text-align: center;
            padding: 40px;
            color: #666;
        }
    </style>
</head>
<body>
    <div class="container">
        <h2>Customer Questions</h2>
        
        <% if (!message.isEmpty()) { %>
            <div class="message <%= message.contains("Error") ? "error" : "" %>">
                <%= message %>
            </div>
        <% } %>
        
        <%
            Connection conn = null;
            PreparedStatement pstmt = null;
            ResultSet rs = null;
            boolean hasQuestions = false;
            
            try {
                ApplicationDB dao = new ApplicationDB();
                conn = dao.getConnection();
                
                // Get all questions with user info, ordered by unanswered first
                String query = "SELECT q.question_id, q.question_text, q.answer_text, q.asked_at, q.answered_at, " +
                              "u.username, u.email, " +
                              "rep_u.username as rep_username " +
                              "FROM Questions q " +
                              "JOIN Users u ON q.user_id = u.user_id " +
                              "LEFT JOIN Customer_Reps cr ON q.rep_id = cr.rep_id " +
                              "LEFT JOIN Staff s ON cr.rep_id = s.employee_id " +
                              "LEFT JOIN Users rep_u ON s.username = rep_u.username " +
                              "ORDER BY CASE WHEN q.answer_text IS NULL THEN 0 ELSE 1 END, q.asked_at DESC";
                pstmt = conn.prepareStatement(query);
                rs = pstmt.executeQuery();
                
                while (rs.next()) {
                    hasQuestions = true;
                    int questionId = rs.getInt("question_id");
                    String questionText = rs.getString("question_text");
                    String answerText = rs.getString("answer_text");
                    Timestamp askedAt = rs.getTimestamp("asked_at");
                    Timestamp answeredAt = rs.getTimestamp("answered_at");
                    String username = rs.getString("username");
                    String email = rs.getString("email");
                    String repUsername = rs.getString("rep_username");
                    
                    boolean isAnswered = answerText != null && !answerText.isEmpty();
        %>
            <div class="question-card <%= isAnswered ? "answered" : "" %>">
                <div class="question-header">
                    <div class="question-meta">
                        <strong>From:</strong> <%= username %> (<%= email %>)<br>
                        <strong>Asked:</strong> <%= askedAt %>
                    </div>
                    <span class="badge <%= isAnswered ? "badge-answered" : "badge-pending" %>">
                        <%= isAnswered ? "Answered" : "Pending" %>
                    </span>
                </div>
                
                <div class="question-text">
                    <strong>Question:</strong> <%= questionText %>
                </div>
                
                <% if (isAnswered) { %>
                    <div class="answer-section">
                        <strong>Answer:</strong>
                        <div class="answer-text">
                            <%= answerText %>
                        </div>
                        <div class="question-meta">
                            <strong>Answered by:</strong> <%= repUsername %> on <%= answeredAt %>
                        </div>
                    </div>
                <% } else { %>
                    <div class="answer-section">
                        <form method="post" action="answerQuestions.jsp">
                            <input type="hidden" name="action" value="answer">
                            <input type="hidden" name="question_id" value="<%= questionId %>">
                            <label for="answer_<%= questionId %>"><strong>Your Answer:</strong></label>
                            <textarea id="answer_<%= questionId %>" name="answer_text" required placeholder="Type your answer here..."></textarea>
                            <button type="submit">Submit Answer</button>
                        </form>
                    </div>
                <% } %>
            </div>
        <%
                }
                
                if (!hasQuestions) {
        %>
            <div class="no-questions">
                <h3>No questions yet</h3>
                <p>Customer questions will appear here when they are submitted.</p>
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
        
        <a href="repDashboard.jsp" class="back-btn">← Back to Dashboard</a>
    </div>
</body>
</html>
