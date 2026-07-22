<%@ page import="java.sql.*" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="conexion.jsp" %>

<%
    // Declaración de variables
		// Recibiendo los datos del formulario
        String usuario = request.getParameter("usuario");
        String contrasena = request.getParameter("contrasena");
        String rol;
        CallableStatement cs = null;

    try {
        if(usuario != null && contrasena != null){
            // Llamada al procedimiento sp_comprobar_usuario para buscar a un 
            // usuario con el nombre de usuario y contraseña proporcionados
            
                cs = con.prepareCall("{call sp_comprobar_usuario(?, ?)}");
                cs.setString(1, usuario);
                cs.setString(2, contrasena);
                cs.execute();
                cs.close();
                cs = null;

            // Llamada a la función fn_obtener_rol_usuario para obtener el rol 
            // de ese usuario
 
                cs = con.prepareCall("{? = call fn_obtener_rol_usuario(?, ?)}");
                cs.registerOutParameter(1, Types.VARCHAR);
                cs.setString(2, usuario);
                cs.setString(3, contrasena);
                cs.execute();

            // Asignando el rol a la variable
                rol = cs.getString(1);

            // Guardar el usuario y el rol para la sesión
                session.setAttribute("usuario", usuario);
                session.setAttribute("rol", rol);

            // Enviamos a la página de home si todo salió correctamente
                response.sendRedirect("home.jsp");
                return;
        }
    } catch(Exception e){
		// Si hay un error, genera un mensaje que se mostrará en el formulario
        	request.setAttribute("mensaje", "Usuario o contraseña incorrectos.");
    } finally {
		// Se cierra la conexión y el callable statement
        	if(cs != null) cs.close();
        	if(con != null) con.close();
    }
%>

<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Inicio de Sesión</title>
    <link rel="stylesheet" href="style.css">
</head>
<body class="login-page">

    <main class="login-glass-card">
        <!-- HEADER -->
        <header class="login-header">
            <img src="img/logos/hotelullasa.png" alt="Icono de la empresa" height="100" class="login-logo">
        </header>
		<br>
        <h2> Inicia sesión </h2>
        <p>  Por favor ingrese sus datos para ingresar.  </p>
		<br>
		<!-- FORMULARIO DE LOGIN -->
        <form class="login-form" action="login.jsp" method="post">
            
            <p>
            	<!-- Campo de usuario conservando el input del usuario -->
                <label for="usuario">Nombre de usuario</label>
                <input type="text" id="usuario" name="usuario" value="<%= usuario != null ? usuario : ""%>" placeholder="Ingrese su nombre de usuario." >
            </p>
            
            <p>
                <!-- Campo de contraseña -->            
                <label for="contrasena">Contraseña</label>
                <input type="password" id="contrasena" name="contrasena" placeholder="Ingrese su contraseña.">
            </p>

            <%
				// Impresión del mensaje de error solo si 
                String mensaje = (String) request.getAttribute("mensaje");
                if(mensaje != null){
            %>
                	<p style="color:red;"><%= mensaje %></p>
            <%
                }
            %>
            
            <p><button type="submit" class="btn-primary">Ingrese</button></p>
        </form>
    </main>
</body>
</html>
