<%@ page import="java.sql.*" %>
<%@ page import="database.ErrorUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="conexion.jsp" %>

<%!
    // Arma la URL de vuelta a habitaciones.jsp conservando el filtro de estado y/o la
    // búsqueda por número, si estaban activos. La búsqueda se codifica por si el usuario
    // escribió caracteres especiales (espacios, &, etc.).
    private String construirDestino(String estado, String busqueda) {
        StringBuilder sb = new StringBuilder("habitaciones.jsp");
        boolean primero = true;
        if (estado != null && !estado.isEmpty()) {
            sb.append(primero ? "?" : "&").append("estado=").append(estado);
            primero = false;
        }
        if (busqueda != null && !busqueda.isEmpty()) {
            try {
                sb.append(primero ? "?" : "&").append("buscar=")
                  .append(java.net.URLEncoder.encode(busqueda, "UTF-8"));
            } catch (java.io.UnsupportedEncodingException ignored) {
                // UTF-8 siempre está disponible en la JVM; esto nunca debería ocurrir
            }
        }
        return sb.toString();
    }
%>

<%
    // Validación de sesión
    String rol = (String) session.getAttribute("rol");
    String usuarioLogueado = (String) session.getAttribute("usuario");

	// Redireccionando al login si no se ha encontrado un rol (no logeado)
    if (rol == null) {
        response.sendRedirect("login.jsp");
        return;
    }

    // Procesar acciones dadas por los botones
    String accion = request.getParameter("accion");

	// Acción cambiar estado de habitación
    if ("cambiarEstado".equals(accion)) {
		// Declaración de variables inicializadas por lo obtenido en el modal
        String numeroHabitacion = request.getParameter("habitacion");
        String estado = request.getParameter("estado");

		// Si alguien que no es ADMIN o RECEPCION intenta cambiar el estado de la habitación,
		// Se recarga la página.
		if (!rol.equals("ADMIN") && !rol.equals("RECEPCION")) {
			response.sendRedirect("habitaciones.jsp");
			return;
		}

		// sp_cambiar_estado_habitacion reemplaza el UPDATE directo: valida el rol otra vez a
		// nivel de base de datos y devuelve un mensaje claro si el estado no es válido o la
		// habitación no existe.
        try {
            CallableStatement cs = con.prepareCall("{call sp_cambiar_estado_habitacion(?, ?, ?)}");
            cs.setString(1, numeroHabitacion);
            cs.setString(2, estado);
            cs.setString(3, usuarioLogueado != null ? usuarioLogueado : "admin");
            cs.execute();
            cs.close();

    		// Volver a cargar la página, conservando el filtro y la búsqueda actuales si había
            String filtroActual = request.getParameter("filtroActual");
            String busquedaActual = request.getParameter("busquedaActual");
            String destino = construirDestino(filtroActual, busquedaActual);
            response.sendRedirect(destino);
            return;
        } catch (SQLException e) {
            // No se pudo cambiar el estado (rol no autorizado, estado inválido, etc.):
            // se vuelve a abrir el mismo modal mostrando el motivo.
            session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
            String filtroActual = request.getParameter("filtroActual");
            String busquedaActual = request.getParameter("busquedaActual");
            response.sendRedirect(construirDestino(filtroActual, busquedaActual) + "#cambiar-estado-" + numeroHabitacion);
            return;
        }
    }

    // Mensaje de error de la acción anterior, si lo hay (se muestra una sola vez)
    String error = (String) session.getAttribute("error");
    if (error != null) {
        session.removeAttribute("error");
    }

    // Filtro de habitaciones (filtrar por estados y/o buscar por número) — vía
    // sp_listar_habitaciones, que recibe ambos como bind variables en vez de concatenarlos.
    String filtroEstado = request.getParameter("estado");
    String busqueda = request.getParameter("buscar");

    CallableStatement csListar = con.prepareCall("{call sp_listar_habitaciones(?, ?, ?)}");
    if (filtroEstado != null && !filtroEstado.equals("todos")) {
        csListar.setString(1, filtroEstado);
    } else {
        csListar.setNull(1, Types.VARCHAR);
    }
    if (busqueda != null && !busqueda.trim().isEmpty()) {
        csListar.setString(2, busqueda.trim());
    } else {
        csListar.setNull(2, Types.VARCHAR);
    }
    csListar.registerOutParameter(3, oracle.jdbc.OracleTypes.CURSOR);
    csListar.execute();
    ResultSet rs = (ResultSet) csListar.getObject(3);
%>

<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>Hotel Ullasa - Habitaciones</title>
    <link rel="stylesheet" href="style.css">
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
        <a href="habitaciones.jsp" class="activo">Habitaciones</a>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="reservas.jsp">Reservas</a>
            <a href="huespedes.jsp">Huéspedes</a>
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
		<h2>Estado de Habitaciones</h2>
		<p class="subtitulo">Visualiza y gestiona el estado de cada habitación del hotel.</p>

		<!-- Leyenda de los estados -->
		<div class="leyenda">
			<div class="leyenda-item">
				<span class="leyenda-color" style="background:#4ade80"></span>DISPONIBLE
			</div>
			<div class="leyenda-item">
				<span class="leyenda-color" style="background:#f87171"></span>OCUPADA
			</div>
			<div class="leyenda-item">
				<span class="leyenda-color" style="background:#facc15"></span>LIMPIEZA
			</div>
			<div class="leyenda-item">
				<span class="leyenda-color" style="background:#a78bfa"></span>MANTENIMIENTO
			</div>
		</div>

		<!-- Filtro por estado y búsqueda por número -->
		<form class="barra-filtros" method="get" action="habitaciones.jsp">
			<select id="filtroEstado" name="estado" onchange="this.form.submit()">
				<option value="todos" <%= (filtroEstado == null || filtroEstado.equals("todos")) ? "selected" : "" %>>
				    Todos los Estados
				</option>
				<option value="DISPONIBLE" <%= "DISPONIBLE".equals(filtroEstado) ? "selected" : "" %>>
				    Disponible
				</option>
				<option value="OCUPADA" <%= "OCUPADA".equals(filtroEstado) ? "selected" : "" %>>
				    Ocupada
				</option>
				<option value="LIMPIEZA" <%= "LIMPIEZA".equals(filtroEstado) ? "selected" : "" %>>
				    Limpieza
				</option>
				<option value="MANTENIMIENTO" <%= "MANTENIMIENTO".equals(filtroEstado) ? "selected" : "" %>>
				    Mantenimiento
				</option>
			</select>
			<input type="text" name="buscar" value="<%= busqueda != null ? busqueda : "" %>" placeholder="Buscar por número de habitación...">
			<button type="submit" class="btn-primary">Buscar</button>
			<% if (busqueda != null && !busqueda.isEmpty()) { %>
				<a href="<%= construirDestino(filtroEstado, null) %>" class="btn-secondary">Limpiar búsqueda</a>
			<% } %>
		</form>

		<div class="grid-habitaciones">

			<%
				// Se repite por cada habitación de la base de datos
				boolean hayHabitaciones = false;
				while(rs.next()){
					hayHabitaciones = true;

					String tipo = rs.getString("tipo");
					int numero = rs.getInt("numero");
					double precio = rs.getDouble("precio_noche");
					int capacidad = rs.getInt("capacidad");
					String estado = rs.getString("estado");
			%>
			<!-- Tarjeta -->
			<!-- Solo permitir cambiar el estado si se es ADMIN o RECEPCION -->
			<a
			<% if (rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
				href="#cambiar-estado-<%= numero %>"
			<% } %>
			class="habitacion-card">
				<!-- Número de habitación -->
				<div class="numero">
					<%= numero %>
				</div>
				<!-- Información extra de habitación -->
				<div class="tipo">
					<%= tipo %><br>
					<span style="font-size:12px;color:#a0aec0;">
						<%= capacidad %> Pers. | $<%= precio %>/n
					</span>
				</div>
				<!-- Badge dependiendo de estado -->
				<span class="badge-<%= estado.toLowerCase().replace(" ", "-") %>">
					<%= estado %>
				</span>
			</a>

		<!-- Solo abrir modal de cambiar estado si se es ADMIN o RECEPCION -->
		<% if (rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
			<!-- Modal cambiar estado de habitación -->
			<div class="modal-overlay" id="cambiar-estado-<%= numero %>">
				<div class="modal">
					<!-- Cabecera del modal -->
					<div class="modal-header">
						<h3>Habitación <%= numero %></h3>
						<a href="#" class="modal-cerrar">&times;</a>
					</div>
					<!-- Cuerpo del modal -->
					<div class="modal-body">
						<% if (error != null) { %>
							<p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
						<% } %>
						<label>Nuevo estado</label>
						<form action="habitaciones.jsp" method="post">
							<input type="hidden" name="accion" value="cambiarEstado">
							<input type="hidden" name="habitacion" value="<%= numero %>">
							<input type="hidden" name="filtroActual" value="<%= filtroEstado != null ? filtroEstado : "" %>">
							<input type="hidden" name="busquedaActual" value="<%= busqueda != null ? busqueda : "" %>">
							<!-- Misma lógica del filtro -->
							<select name="estado">
								<option value="DISPONIBLE"
									<%= "DISPONIBLE".equals(estado) ? "selected" : "" %>>
									DISPONIBLE
								</option>
								<option value="OCUPADA"
									<%= "OCUPADA".equals(estado) ? "selected" : "" %>>
									OCUPADA
								</option>
								<option value="LIMPIEZA"
									<%= "LIMPIEZA".equals(estado) ? "selected" : "" %>>
									LIMPIEZA
								</option>
								<option value="MANTENIMIENTO"
									<%= "MANTENIMIENTO".equals(estado) ? "selected" : "" %>>
									MANTENIMIENTO
								</option>
							</select>
							<!-- Footer del modal con botones -->
							<div class="modal-footer">
								<a href="#" class="btn-secondary">Cancelar</a>
								<button type="submit" class="btn-primary">Guardar</button>
							</div>
						</form>
					</div>
				</div>
			</div>
		<% } %>
		<%
		}
		rs.close();
		csListar.close();
		if (!hayHabitaciones) {
		%>
			<p style="color:#a0aec0; padding: 20px 0;">No se encontraron habitaciones que coincidan con la búsqueda o el filtro aplicado.</p>
		<%
		}
		%>
		</div>
	</section>

	<!-- FOOTER filtrado por rol -->
	<footer class="footer-home">
		<a href="home.jsp">Inicio</a>
		<a href="habitaciones.jsp">Habitaciones</a>
		<% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
			<a href="reservas.jsp">Reservas</a>
		<% } %>
		<% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
			<a href="pagos.jsp">Pagos</a>
		<% } %>
		<% if(rol.equals("ADMIN")) { %>
			<a href="reportes.jsp">Reportes</a>
		<% } %>
		<a href="about.jsp">Sobre nosotros</a>
		<p>&copy; 2026 Hotel Ullasa. Todos los derechos reservados.</p>
	</footer>

</body>
</html>

<%
	// Cierre de conexión (rs y csListar ya se cerraron arriba, antes de recorrer el loop)
    if (con != null) con.close();
%>
