<%@ page language="java" contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" isErrorPage="true" %>
<%@ page import="database.ErrorUtil" %>
<%
	// Red de seguridad: cualquier excepción no capturada explícitamente en una página
	// (ver web.xml) termina aquí en lugar de mostrar el stack trace de Tomcat.
	String mensaje = ErrorUtil.mensajeAmigable(exception);
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Hotel Ullasa - Ocurrió un problema</title>
    <link rel="stylesheet" href="style.css">
</head>
<body class="login-page">

    <main class="login-glass-card">
        <header class="login-header">
            <img src="img/logos/hotelullasa.png" alt="Icono de la empresa" height="100" class="login-logo">
        </header>
        <br>
        <h2>Ocurrió un problema</h2>
        <p><%= mensaje %></p>
        <br>
        <p><a href="home.jsp" class="btn-primary">Volver al inicio</a></p>
    </main>

</body>
</html>
