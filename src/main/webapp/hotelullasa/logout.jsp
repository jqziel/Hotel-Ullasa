<%@ page language="java" contentType="text/html; charset=UTF-8"
    pageEncoding="UTF-8"%>
<%
	// Se borran las variables de sesión y redirecciona al login
	session.invalidate(); 
	response.sendRedirect("login.jsp");
%>