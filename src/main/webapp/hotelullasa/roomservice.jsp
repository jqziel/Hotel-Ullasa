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

    // Procesamiento de creación de pedido
    String accion = request.getParameter("accion");

    if ("crearPedido".equals(accion)) {
        String numeroHabitacion = request.getParameter("numero_habitacion");
        int idEmployee = Integer.parseInt(request.getParameter("id_employee"));

        // Recepción de arrays del formulario
        String[] servicios = request.getParameterValues("id_service");
        String[] cantidades = request.getParameterValues("cantidad");

        // La recepcionista identifica al huésped por número de habitación (así es como
        // realmente preguntan por teléfono/en persona), no por ID de reserva. Se resuelve
        // primero cuál es la reserva ACTIVA de esa habitación, y de ahí en adelante el
        // flujo es el mismo de antes con sp_registrar_servicio.
        try {
            CallableStatement csResolver = con.prepareCall("{? = call fn_reserva_activa_por_habitacion(?)}");
            csResolver.registerOutParameter(1, Types.INTEGER);
            csResolver.setString(2, numeroHabitacion);
            csResolver.execute();
            int idReserva = csResolver.getInt(1);
            csResolver.close();

            if (servicios != null && cantidades != null) {
                for (int i = 0; i < servicios.length; i++) {
                    int cantidad = Integer.parseInt(cantidades[i]);
                    if (cantidad > 0) {
                        CallableStatement cs = con.prepareCall("{call sp_registrar_servicio(?, ?, ?, ?)}");
                        cs.setInt(1, Integer.parseInt(servicios[i]));
                        cs.setInt(2, idReserva);
                        cs.setInt(3, cantidad);
                        cs.setInt(4, idEmployee);
                        cs.execute();
                        cs.close();
                    }
                }
            }

            response.sendRedirect("roomservice.jsp?pedido=ok#pedido-confirmado");
            return;
        } catch (SQLException e) {
            // No se pudo registrar el pedido (no hay reserva activa en esa habitación, o
            // la reserva encontrada no está ACTIVA): se muestra el motivo justo encima del
            // formulario en vez de un error 500.
            session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
            response.sendRedirect("roomservice.jsp");
            return;
        }
    }

    // Mensaje de error de la acción anterior, si lo hay (se muestra una sola vez)
    String error = (String) session.getAttribute("error");
    if (error != null) {
        session.removeAttribute("error");
    }

    // Búsqueda en el historial de consumos (por habitación, ID de reserva o servicio)
    String busquedaConsumo = request.getParameter("buscarConsumo");

    // Carga de datos para la vista
    Statement st = con.createStatement();
    ResultSet rsMenu = st.executeQuery("SELECT * FROM room_service ORDER BY id_service");

    // Empleados de Room Service disponibles para asignar al pedido (no tiene sentido
    // ofrecer, por ejemplo, al Chef para entregar un pedido en la habitación)
    Statement stEmp = con.createStatement();
    ResultSet rsEmpleados = stEmp.executeQuery("SELECT id_employee, nombre, apellido1, cargo FROM empleado WHERE cargo LIKE 'Servicio de Habitaciones' ORDER BY nombre");
%>

<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Hotel Ullasa - Room Service</title>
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

    <!-- MENÚ DE NAVEGACIÓN filtrado por rol -->
    <nav class="nav-hotel">
        <a href="home.jsp">Inicio</a>
        <a href="habitaciones.jsp">Habitaciones</a>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="reservas.jsp">Reservas</a>
            <a href="huespedes.jsp">Huéspedes</a>
        <% } %>
        <% if(rol.equals("ADMIN")) { %>
            <a href="reportes.jsp">Reportes</a>
        <% } %>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="roomservice.jsp" class="activo">Room Service</a>
        <% } %>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="pagos.jsp">Pagos</a>
        <% } %>
    </nav>

	<!-- Cabecera -->
    <section class="seccion-pagina">
        <h2>Registrar Consumo (Room Service)</h2>
        <p class="subtitulo">Registra pedidos de comida y bebida asociados a una reserva activa.</p>

        <!-- Formulario de Pedido -->
        <form class="resumen-pedido" style="margin-bottom: 30px;" action="roomservice.jsp" method="post">
            <input type="hidden" name="accion" value="crearPedido">

            <h3>Registrar Nuevo Pedido</h3>

            <% if (error != null) { %>
                <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
            <% } %>

            <div class="form-row">
                <div class="form-group">
                    <label>Número de Habitación</label>
                    <input type="number" name="numero_habitacion" min="1" placeholder="Ej. 101" required />
                </div>
                <div class="form-group">
                    <label>Atendido por</label>
                    <select name="id_employee" required>
                        <% while(rsEmpleados.next()) { %>
                            <option value="<%= rsEmpleados.getInt("id_employee") %>">
                                <%= rsEmpleados.getString("nombre") %> <%= rsEmpleados.getString("apellido1") %> — <%= rsEmpleados.getString("cargo") %>
                            </option>
                        <% } 
                           rsEmpleados.close();
                           stEmp.close();
                        %>
                    </select>
                </div>
            </div>

            <!-- Catálogo del Menú -->
            <h4 style="color: white; margin-top: 20px; font-size: 16px;">Servicios y Menú</h4>
            <div class="menu-grid">
                <% while(rsMenu.next()) { 
                    int idService = rsMenu.getInt("id_service");
                    String nombreService = rsMenu.getString("nombre_service");
                    double precio = rsMenu.getDouble("precio");
                %>
                <div class="menu-item" style="display:flex; flex-direction:column; gap:10px;">
                    <div class="menu-info">
                        <div class="nombre-plato"><%= nombreService %></div>
                        <div class="precio-plato">$<%= precio %></div>
                    </div>
                    <div style="display:flex; justify-content:space-between; align-items:center;">
                        <span style="font-size:12px; color:#94a3b8;">Cantidad:</span>
                        <input type="hidden" name="id_service" value="<%= idService %>">
                        <input type="number" name="cantidad" value="0" min="0" max="10" style="width:60px; padding:5px;">
                    </div>
                </div>
                <% } 
                   rsMenu.close();
                   st.close();
                %>
            </div>

            <button type="submit" class="btn-primary" style="width: 100%; box-sizing: border-box; text-align: center; margin-top: 25px; display: block;">Confirmar Pedido</button>
        </form>

        <!-- Historial de Consumos -->
        <h3 style="font-family: Georgia, serif; margin-top: 40px; color: white;">Historial de Consumos Registrados</h3>

        <!-- Búsqueda por habitación, ID de reserva o servicio -->
        <form class="barra-filtros" method="get" action="roomservice.jsp">
            <input type="text" name="buscarConsumo" value="<%= busquedaConsumo != null ? busquedaConsumo : "" %>" placeholder="Buscar por habitación, ID de reserva o servicio...">
            <button type="submit" class="btn-primary">Buscar</button>
            <% if (busquedaConsumo != null && !busquedaConsumo.isEmpty()) { %>
                <a href="roomservice.jsp" class="btn-secondary">Limpiar</a>
            <% } %>
        </form>

        <div class="tabla-responsive">
            <table>
                <thead>
                    <tr>
                        <th>ID Consumo</th>
                        <th>Habitación</th>
                        <th>ID Reserva</th>
                        <th>Servicio Solicitado</th>
                        <th>Cant.</th>
                        <th>Subtotal</th>
                        <th>Fecha y Hora</th>
                        <th>Atendido por</th>
                    </tr>
                </thead>
                <tbody>
                    <% 
                        // Carga de historial consolidado vía sp_buscar_consumos (recibe el
                        // término de búsqueda como bind variable, sin concatenarlo)
                        CallableStatement csConsumos = con.prepareCall("{call sp_buscar_consumos(?, ?)}");
                        if (busquedaConsumo != null && !busquedaConsumo.trim().isEmpty()) {
                            csConsumos.setString(1, busquedaConsumo.trim());
                        } else {
                            csConsumos.setNull(1, Types.VARCHAR);
                        }
                        csConsumos.registerOutParameter(2, oracle.jdbc.OracleTypes.CURSOR);
                        csConsumos.execute();
                        ResultSet rsConsumos = (ResultSet) csConsumos.getObject(2);
                        boolean hayConsumos = false;
                        while (rsConsumos.next()) {
                            hayConsumos = true;
                    %>
                    <tr>
                        <td><%= rsConsumos.getInt("id_servicio_prestado") %></td>
                        <td><%= rsConsumos.getString("numero_habitacion") %></td>
                        <td><%= rsConsumos.getInt("id_reserva") %></td>
                        <td><%= rsConsumos.getInt("id_service") %> - <%= rsConsumos.getString("nombre_service") %></td>
                        <td><%= rsConsumos.getInt("cantidad") %></td>
                        <td>$<%= rsConsumos.getDouble("subtotal") %></td>
                        <td><%= rsConsumos.getDate("fecha_servicio") %></td>
                        <td><%= rsConsumos.getString("emp_nombre") != null ? (rsConsumos.getString("emp_nombre") + " " + rsConsumos.getString("emp_apellido")) : "-" %></td>
                    </tr>
                    <% } 
                        rsConsumos.close();
                        csConsumos.close();
                    %>
                </tbody>
            </table>
            <% if (!hayConsumos) { %>
                <p style="color:#a0aec0; padding: 10px 0;">No se encontraron consumos que coincidan con la búsqueda.</p>
            <% } %>
        </div>
    </section>

    <!-- Modal Confirmación -->
    <div class="modal-overlay" id="pedido-confirmado">
        <div class="modal" style="max-width: 400px; text-align: center;">
        	<!-- Cabecera del modal -->
            <div class="modal-header" style="justify-content: center; border-bottom: none; padding-bottom: 0;">
                <h3 style="color: #4ade80;">✔ ¡Consumo Registrado!</h3>
            </div>
            <!-- Cuerpo del modal -->
            <div class="modal-body" style="padding-top: 10px;">
                <p style="color: white; font-size: 15px; margin-bottom: 20px;">
                    El consumo ha sido cargado exitosamente a la reserva.
                </p>
                <!-- Botón de aceptar -->
                <a href="roomservice.jsp" class="btn-primary" style="width: 100%; box-sizing: border-box; text-align: center;">Aceptar</a>
            </div>
        </div>
    </div>

    <!-- FOOTER filtrado por rol -->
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
	// Cierre de conexión (el resto de statements/resultsets ya se cerraron arriba)
    if (con != null) {
        con.close();
    }
%>
