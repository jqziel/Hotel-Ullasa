<%@ page import="java.sql.*" %>
<%@ page import="database.ErrorUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="conexion.jsp" %>

<%
    // Validación de sesión
    String rol = (String) session.getAttribute("rol");

	// Redireccionando al login si no se ha encontrado un rol (no logeado)
    if (rol == null) {
        response.sendRedirect("login.jsp");
        return;
    // Página solo accesible por ADMIN y RECEPCION
    } else if (!rol.equals("ADMIN") && !rol.equals("RECEPCION")) {
        response.sendRedirect("home.jsp");
        return;
    }

    // Procesar acciones dadas por los botones
    String accion = request.getParameter("accion");

    // Acción modificar huésped
    if ("modificar".equals(accion)) {
    	// Obteniendo los datos del formulario de actualización
        int idHuesped = Integer.parseInt(request.getParameter("id_huesped")); // Enviado desde la acción (botón)
        String nombre = request.getParameter("nombre");
        String apellido = request.getParameter("apellido");
        String email = request.getParameter("email");
        String telefono = request.getParameter("telefono");

        // sp_modificar_huesped reemplaza el UPDATE directo: si el nuevo correo ya
        // pertenece a otro huésped, devuelve un mensaje claro en vez de un error de Oracle.
        try {
            CallableStatement cs = con.prepareCall("{call sp_modificar_huesped(?, ?, ?, ?, ?)}");
            cs.setInt(1, idHuesped);
            cs.setString(2, nombre);
            cs.setString(3, apellido);
            cs.setString(4, email);
            cs.setString(5, telefono);
            cs.execute();
            cs.close();

            response.sendRedirect("huespedes.jsp");
            return;
        } catch (SQLException e) {
            session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
            response.sendRedirect("huespedes.jsp#modificar-huesped-" + idHuesped);
            return;
        }
    }

    // Acción eliminar huésped
    if ("eliminar".equals(accion)) {
    	// Obteniendo los datos del formulario de eliminación
        int idHuesped = Integer.parseInt(request.getParameter("id_huesped")); // Obtenido desde la acción (botón)

        // sp_eliminar_huesped reemplaza el DELETE directo: si el huésped tiene reservas
        // asociadas, la violación de la llave foránea se traduce en un mensaje de negocio
        // en vez de un ORA-02292 crudo.
        try {
            CallableStatement cs = con.prepareCall("{call sp_eliminar_huesped(?)}");
            cs.setInt(1, idHuesped);
            cs.execute();
            cs.close();

            // Abrir modal de éxito
            response.sendRedirect("huespedes.jsp?eliminado=ok#eliminado-exito");
            return;
        } catch (SQLException e) {
            session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
            response.sendRedirect("huespedes.jsp#confirmar-eliminar-huesped-" + idHuesped);
            return;
        }
    }

    // Mensaje de error de la acción anterior, si lo hay (se muestra una sola vez)
    String error = (String) session.getAttribute("error");
    if (error != null) {
        session.removeAttribute("error");
    }

    // Filtro de búsqueda — ahora vía sp_buscar_huespedes, que recibe el término como
    // bind variable en vez de concatenarlo directamente en el SQL.
    String busqueda = request.getParameter("buscar");

    CallableStatement csBuscar = con.prepareCall("{call sp_buscar_huespedes(?, ?)}");
    if (busqueda != null && !busqueda.trim().isEmpty()) {
        csBuscar.setString(1, busqueda);
    } else {
        csBuscar.setNull(1, Types.VARCHAR);
    }
    csBuscar.registerOutParameter(2, oracle.jdbc.OracleTypes.CURSOR);
    csBuscar.execute();
    ResultSet rs = (ResultSet) csBuscar.getObject(2);
%>

<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Hotel Ullasa - Huéspedes</title>
    <link rel="stylesheet" href="style.css" />
</head>
<body>
    <!-- HEADER -->
    <header class="header-hotel" style="display:flex; justify-content:space-between; align-items:center; padding: 15px 40px; box-sizing: border-box; height: auto;">
      <!-- Logo de Hotel Ullasa -->
      <div class="logo-container" style="display:flex; align-items:center; gap: 15px;">
        <img src="img/logos/hotelullasa.png" alt="Hotel Ullasa" style="height: 70px;">
        <!-- Nombre del hotel -->
        <div class="nombre-hotel" style="margin:0; font-size: 26px;">Hotel Ullasa</div>
      </div>
      
      <!-- Acciones del header (sociales, búsqueda) -->
      <div class="header-actions" style="display:flex; align-items:center; gap: 30px;">
        <!-- Icono de búsqueda -->
        <a href="https://www.google.com" target="_blank" title="Buscar en Google" style="transition: transform 0.3s; display: flex; align-items: center;" onmouseover="this.style.transform='scale(1.1)'" onmouseout="this.style.transform='scale(1)'">
          <img src="img/logos/lupa.png" alt="Buscar" style="height: 35px;">
        </a>
        
        <!-- Redes Sociales -->
        <div class="redes-sociales" style="display:flex; gap:20px; align-items: center;">
        	<!-- Facebook -->
          	<a href="#" title="Facebook" style="transition: transform 0.3s; display: flex;" onmouseover="this.style.transform='scale(1.1)'" onmouseout="this.style.transform='scale(1)'">
            	<img src="img/logos/facebook.png" alt="Facebook" style="height: 35px;">
          	</a>
          	<!-- Instagram -->
          	<a href="#" title="Instagram" style="transition: transform 0.3s; display: flex;" onmouseover="this.style.transform='scale(1.1)'" onmouseout="this.style.transform='scale(1)'">
            	<img src="img/logos/instagram.png" alt="Instagram" style="height: 35px;">
          	</a>
          	<!-- X -->
          	<a href="#" title="X" style="transition: transform 0.3s; display: flex;" onmouseover="this.style.transform='scale(1.1)'" onmouseout="this.style.transform='scale(1)'">
            	<img src="img/logos/x.png" alt="X" style="height: 35px;">
          	</a>
          	<!-- YouTube -->
          	<a href="#" title="YouTube" style="transition: transform 0.3s; display: flex;" onmouseover="this.style.transform='scale(1.1)'" onmouseout="this.style.transform='scale(1)'">
            	<img src="img/logos/youtube.png" alt="YouTube" style="height: 35px;">
          	</a>
        </div>
        
        <!-- Usuario con rol activo y cerrar sesión -->
        <div class="usuario" style="display:flex; align-items:center; gap: 15px;">
        	<p style="margin:0; color:#a0aec0; font-weight:bold; text-transform: uppercase; font-size: 14px; letter-spacing: 1px;"><%= rol %></p>
        	<a href="logout.jsp" class="btn-primary" style="padding: 12px 25px; font-size: 16px;">CERRAR SESIÓN</a>
        </div>
      </div>
    </header>

    <!-- MENÚ DE NAVEGACIÓN filtrado por el rol -->
    <nav class="nav-hotel">
        <a href="home.jsp">Inicio</a>
        <a href="habitaciones.jsp">Habitaciones</a>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="reservas.jsp">Reservas</a>
            <a href="huespedes.jsp" class="activo">Huéspedes</a>
        <% } %>
        <% if(rol.equals("ADMIN")) { %>
            <a href="reportes.jsp">Reportes</a>
        <% } %>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="roomservice.jsp">Room Service</a>
        <% } %>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="pagos.jsp">Pagos</a>
        <% } %>
    </nav>

	<!-- Cabecera -->
    <section class="seccion-pagina">
        <div class="cabecera-seccion">
            <h2>Gestión de Huéspedes</h2>
        </div>
        <p class="subtitulo">Administra la información básica de los clientes del hotel.</p>

        <!-- Filtros de búsqueda de huésped -->
        <form action="huespedes.jsp" method="get" class="barra-filtros" style="display: flex; gap: 15px; margin-bottom: 20px;">
            <input type="text" name="buscar" value="<%= busqueda != null ? busqueda : "" %>" placeholder="Buscar por nombre o apellido..." style="padding: 10px; border-radius: 6px; border: 1px solid rgba(255,255,255,0.2); background: rgba(255,255,255,0.05); color: white; width: 300px;" />
            <button type="submit" class="btn-primary" style="padding: 10px 20px; cursor: pointer;">Buscar</button>
            <% if (busqueda != null && !busqueda.isEmpty()) { %>
                <a href="huespedes.jsp" class="btn-secondary" style="padding: 10px 20px;">Limpiar</a>
            <% } %>
        </form>

		<!-- Tabla de huéspedes -->
        <div class="tabla-responsive">
            <table>
                <thead>
                    <tr>
                        <th>ID Huésped</th>
                        <th>Nombre</th>
                        <th>Apellido</th>
                        <th>Email</th>
                        <th>Teléfono</th>
                        <th>Acciones</th>
                    </tr>
                </thead>
                <tbody>
                	<!-- Se repite por cantidad de huésped de la base de datos -->
                    <% while(rs.next()) { 
                        int idHuesped = rs.getInt("id_huesped");
                    %>
                    <tr>
                    	<!-- Datos de las columnas obtenidos de la consulta de los modales (más abajo) -->
                        <td><%= idHuesped %></td>
                        <td><%= rs.getString("nombre") %></td>
                        <td><%= rs.getString("apellido1") %></td>
                        <td><%= rs.getString("email") %></td>
                        <td><%= rs.getString("telefono") %></td>
                        <td>
                        <!-- Botones que abren los modales de modificación y eliminación -->
                            <a href="#modificar-huesped-<%= idHuesped %>" class="btn-editar">Editar</a>
                            <a href="#confirmar-eliminar-huesped-<%= idHuesped %>" class="btn-danger">Eliminar</a>
                        </td>
                    </tr>
                    <% } %>
                    <% rs.close(); csBuscar.close(); %>
                </tbody>
            </table>
        </div>
    </section>

    <% 
        // Consulta para Modales (usa el mismo procedimiento de búsqueda que la tabla)
        CallableStatement csModales = con.prepareCall("{call sp_buscar_huespedes(?, ?)}");
        if (busqueda != null && !busqueda.trim().isEmpty()) {
            csModales.setString(1, busqueda);
        } else {
            csModales.setNull(1, Types.VARCHAR);
        }
        csModales.registerOutParameter(2, oracle.jdbc.OracleTypes.CURSOR);
        csModales.execute();
        ResultSet rsModales = (ResultSet) csModales.getObject(2);
        while(rsModales.next()) { 
            int idHuesped = rsModales.getInt("id_huesped");
            String nombre = rsModales.getString("nombre");
            String apellido = rsModales.getString("apellido1");
            String email = rsModales.getString("email");
            String telefono = rsModales.getString("telefono");
    %>
    <!-- MODAL Modificar Huésped -->
    <div class="modal-overlay" id="modificar-huesped-<%= idHuesped %>">
        <div class="modal">
        	<!-- Header del modal -->
            <div class="modal-header">
                <h3>Editar Huésped</h3>
                <a href="#" class="modal-cerrar">&times;</a> <!-- Regresa a la página original -->
            </div>
            <!-- Cuerpo del modal -->
            <form class="modal-body" action="huespedes.jsp" method="post">
                <input type="hidden" name="accion" value="modificar">
                <input type="hidden" name="id_huesped" value="<%= idHuesped %>">
                <% if (error != null) { %>
                    <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
                <% } %>
                <!-- Fila 1 del modal -->
                <div class="form-row">
                    <div class="form-group">
                        <label>Nombre</label>
                        <input type="text" name="nombre" value="<%= nombre %>" required />
                    </div>
                    <div class="form-group">
                        <label>Apellido</label>
                        <input type="text" name="apellido" value="<%= apellido %>" required />
                    </div>
                </div>
                <!-- Fila 2 del modal -->
                <div class="form-row">
	                <div class="form-group">
	                    <label>Correo Electrónico</label>
	                    <input type="email" name="email" value="<%= email %>" required />
	                </div>
	                <div class="form-group">
	                    <label>Teléfono</label>
	                    <input type="tel" name="telefono" value="<%= telefono %>" required />
	                </div>
	            </div>
                <!-- Footer del modal -->
                <div class="modal-footer" style="padding: 10px 0 0 0; border-top: none;">
                    <a href="#" class="btn-secondary" style="margin-right: 10px;">Cancelar</a>
                    <button type="submit" class="btn-primary">Guardar Cambios</button>
                </div>
            </form>
        </div>
    </div>

    <!-- MODAL Confirmar Eliminación -->
    <div class="modal-overlay" id="confirmar-eliminar-huesped-<%= idHuesped %>">
        <div class="modal">
            <div class="modal-header">
                <h3>Eliminar Huésped</h3>
                <a href="#" class="modal-cerrar">&times;</a> <!-- Regresa a la página original -->
            </div>
            <!-- Cuerpo del modal -->
            <div class="modal-body">
                <% if (error != null) { %>
                    <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
                <% } %>
                <p style="color: white; font-size: 15px; margin: 0 0 20px 0;">
                    ¿Está seguro de que desea eliminar este huésped del sistema?
                </p>
                <div style="background: rgba(255,255,255,0.05); padding: 12px; border-radius: 6px; border: 1px solid rgba(255,255,255,0.1);">
                    <strong>Huésped:</strong> <%= nombre %> <%= apellido %><br>
                    <strong>Email:</strong> <%= email %>
                </div>
            </div>
            <!-- Footer del modal -->
            <div class="modal-footer">
                <a href="#" class="btn-secondary">Cancelar</a>
                <a href="huespedes.jsp?accion=eliminar&id_huesped=<%= idHuesped %>" class="btn-danger" style="display: inline-block; padding: 10px 24px; font-size: 14px;">Sí, eliminar</a>
            </div>
        </div>
    </div>
    <% } 
        rsModales.close();
        csModales.close();
    %>

    <!-- MODAL Confirmación de eliminación con éxito -->
    <div class="modal-overlay" id="eliminado-exito">
        <div class="modal" style="max-width: 400px; text-align: center;">
        	<!-- Cabecera del modal -->
            <div class="modal-header" style="justify-content: center; border-bottom: none; padding-bottom: 0;">
                <h3 style="color: #4ade80;">✔ Eliminado</h3>
            </div>
            <!-- Cuerpo del modal -->
            <div class="modal-body" style="padding-top: 10px;">
                <p style="color: white; font-size: 15px; margin-bottom: 20px;">
                    El huésped ha sido eliminado con éxito.
                </p>
                <a href="huespedes.jsp" class="btn-primary" style="width: 100%; box-sizing: border-box; text-align: center;">Aceptar</a>
            </div>
        </div>
    </div>

	<!-- PIE DE PÁGINA filtrado por rol -->
    <footer class="footer-home">
        <a href="home.jsp">Inicio</a>
        <a href="habitaciones.jsp">Habitaciones</a>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="reservas.jsp">Reservas</a>
            <a href="pagos.jsp">Pagos</a>
        <% } %>
        <% if(rol.equals("ADMIN")) {%>
            <a href="reportes.jsp">Reportes</a>
        <% } %>
        <a href="about.jsp">Sobre nosotros</a>
        <p>&copy; 2026 Hotel Ullasa. Todos los derechos reservados.</p>
    </footer>
</body>
</html>
<%
	// Cierre de conexión (rs/csBuscar y rsModales/csModales ya se cerraron arriba)
    if (con != null) {
        con.close();
    }
%>
