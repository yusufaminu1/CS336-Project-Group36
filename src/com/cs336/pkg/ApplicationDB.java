package com.cs336.pkg;

import java.sql.Connection;
import java.sql.DriverManager;
import java.sql.SQLException;

public class ApplicationDB {
	
	public ApplicationDB(){
		
	}

	public Connection getConnection(){
		
		//Create a connection string
		String connectionUrl = "jdbc:mysql://localhost:3306/BuyMeAuction";
		Connection connection = null;
		
		// Try loading the modern driver classname, fall back to the older one for older connector versions.
		try {
			Class.forName("com.mysql.cj.jdbc.Driver");
		} catch (ClassNotFoundException e1) {
			try {
				Class.forName("com.mysql.jdbc.Driver");
			} catch (ClassNotFoundException e2) {
				// If both classnames aren't found, print a helpful message so it's clear that the JDBC driver
				// is not on the application's runtime classpath.
				System.err.println("MySQL JDBC Driver not found on classpath. Make sure the connector jar is in WEB-INF/lib or the runtime classpath.");
				e2.printStackTrace();
			}
		}
		try {
			//Create a connection to your DB
			connection = DriverManager.getConnection(connectionUrl,"cs336user", "cs336pass");
		} catch (SQLException e) {
			// TODO Auto-generated catch block
			e.printStackTrace();
		}
		
		return connection;
		
	}
	
	public void closeConnection(Connection connection){
		if (connection != null) {
			try {
				connection.close();
			} catch (SQLException e) {
				// TODO Auto-generated catch block
				e.printStackTrace();
			}
		} else {
			// nothing to close
		}
	}
	
	
	
	
	
	public static void main(String[] args) {
		ApplicationDB dao = new ApplicationDB();
		Connection connection = dao.getConnection();
		
		System.out.println(connection);		
		dao.closeConnection(connection);
	}
	
	

}
