<%@ page import="java.sql.*" %>
<%@ page import="database.ErrorUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="conexion.jsp" %>

<%
// Validación de sesión
String rol = (String) session.getAttribute("rol");
String usuarioLogueado = (String) session.getAttribute("usuario");

//Redireccionando al login si no se ha encontrado un rol (no logeado)
if (rol == null) {
    response.sendRedirect("login.jsp");
    return;
}
//Página solo accesible por ADMIN y RECEPCION
if (!rol.equals("ADMIN") && !rol.equals("RECEPCION")) {
    response.sendRedirect("home.jsp");
    return;
}

//Procesar acciones dadas por los botones
String accion = request.getParameter("accion");

// Check-in (Activar reserva)
if ("activar".equals(accion)) {
    int idReserva = Integer.parseInt(request.getParameter("idReserva"));
    int idHuesped = Integer.parseInt(request.getParameter("idHuesped"));
    int idHabitacion = Integer.parseInt(request.getParameter("idHabitacion"));

    // sp_check_in reemplaza el UPDATE directo que había antes: valida que la garantía
    // esté pagada y que la habitación esté realmente DISPONIBLE antes de activar la
    // reserva (el UPDATE anterior no comprobaba ninguna de las dos cosas). El cambio de
    // estado de la habitación a OCUPADA lo sigue haciendo el trigger, igual que antes.
    try {
        CallableStatement csActivar = con.prepareCall("{call sp_check_in(?, ?, ?, SYSDATE, ?)}");
        csActivar.setInt(1, idHuesped);
        csActivar.setInt(2, idHabitacion);
        csActivar.setInt(3, idReserva);
        csActivar.setString(4, usuarioLogueado != null ? usuarioLogueado : "admin");
        csActivar.execute();
        csActivar.close();

        // Modal de confirmación de check-in
        response.sendRedirect("reservas.jsp?mensaje=activado");
        return;
    } catch (SQLException e) {
        // No se pudo activar (garantía sin pagar, habitación no disponible, fecha no
        // coincide, etc.): se reabre el mismo modal mostrando el motivo.
        session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
        response.sendRedirect("reservas.jsp#confirmar-activar-" + idReserva);
        return;
    }
}

// Check-out
if ("checkout".equals(accion)) {
 int idReserva = Integer.parseInt(request.getParameter("idReserva"));
 int idHabitacion = Integer.parseInt(request.getParameter("idHabitacion"));
 int idHuesped = Integer.parseInt(request.getParameter("idHuesped"));

 try {
     // Llamada al procedimiento check out de la base de datos
     CallableStatement csOut = con.prepareCall("{call sp_check_out(?, ?, ?, SYSDATE, ?)}");
     csOut.setInt(1, idHuesped);
     csOut.setInt(2, idHabitacion);
     csOut.setInt(3, idReserva);
     csOut.setString(4, usuarioLogueado != null ? usuarioLogueado : "admin");
     csOut.execute();
     csOut.close();

     // Modal de confirmación de check-out
     response.sendRedirect("reservas.jsp?mensaje=checkout");
     return;
 } catch (SQLException e) {
     session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
     response.sendRedirect("reservas.jsp#confirmar-checkout-" + idReserva);
     return;
 }
}

// Cancelar reserva
if ("cancelar".equals(accion)) {
    int idReserva = Integer.parseInt(request.getParameter("id"));
    int idHuesped = Integer.parseInt(request.getParameter("huesped"));

    try {
        CallableStatement csCancelar = con.prepareCall("{call sp_cancelar_reserva(?, ?)}");
        csCancelar.setInt(1, idReserva);
        csCancelar.setInt(2, idHuesped);
        csCancelar.execute();
        csCancelar.close();

        // Modal de confirmación de cancelación
        response.sendRedirect("reservas.jsp?mensaje=cancelado");
        return;
    } catch (SQLException e) {
        session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
        response.sendRedirect("reservas.jsp#confirmar-cancelar-" + idReserva);
        return;
    }
}

// Agregar acompañante
if ("agregarAcompanante".equals(accion)) {
    int idReserva = Integer.parseInt(request.getParameter("idReserva"));
    String nombreAcompanante = request.getParameter("nombreAcompanante");
    String apellidoAcompanante = request.getParameter("apellidoAcompanante");
    String tipoDocumentoAcompanante = request.getParameter("tipoDocumentoAcompanante");
    String documentoAcompanante = request.getParameter("documentoAcompanante");

    // sp_registrar_acompanante ya valida internamente el cupo de la habitación y el
    // estado de la reserva, así que ya no hace falta repetir esa consulta aquí antes de
    // llamarlo (como se hacía antes con una verificación de cupo por separado).
    try {
        CallableStatement csAcompanante = con.prepareCall("{call sp_registrar_acompanante(?, ?, ?, ?, ?)}");
        csAcompanante.setInt(1, idReserva);
        csAcompanante.setString(2, nombreAcompanante);
        csAcompanante.setString(3, apellidoAcompanante);
        csAcompanante.setString(4, tipoDocumentoAcompanante);
        csAcompanante.setString(5, documentoAcompanante);
        csAcompanante.execute();
        csAcompanante.close();

        // Regresar a modal de acompañantes
        response.sendRedirect("reservas.jsp#acompanantes-" + idReserva);
        return;
    } catch (SQLException e) {
        session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
        response.sendRedirect("reservas.jsp#acompanantes-" + idReserva);
        return;
    }
}

// Eliminar acompañante
if ("eliminarAcompanante".equals(accion)) {
    int idReserva = Integer.parseInt(request.getParameter("idReserva"));
    int idAcompanante = Integer.parseInt(request.getParameter("idAcompanante"));

    // sp_eliminar_acompanante reemplaza el DELETE directo: confirma que el acompañante
    // pertenece a esta reserva (no solo el id suelto) y que la reserva sigue en un
    // estado en el que se pueden modificar acompañantes.
    try {
        CallableStatement csEliminar = con.prepareCall("{call sp_eliminar_acompanante(?, ?)}");
        csEliminar.setInt(1, idAcompanante);
        csEliminar.setInt(2, idReserva);
        csEliminar.execute();
        csEliminar.close();

        // Regresar a modal de acompañantes
        response.sendRedirect("reservas.jsp#acompanantes-" + idReserva);
        return;
    } catch (SQLException e) {
        session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
        response.sendRedirect("reservas.jsp#acompanantes-" + idReserva);
        return;
    }
}

// Mensaje de error de la acción anterior, si lo hay (se muestra una sola vez)
String error = (String) session.getAttribute("error");
if (error != null) {
    session.removeAttribute("error");
}

// Crear nueva reserva
// Obtención de datos del formulario de creación de reserva
String nombre = request.getParameter("nombre");
String apellido = request.getParameter("apellido");
String email = request.getParameter("email");
String telefono = request.getParameter("telefono");
String tipoDocumento = request.getParameter("tipoDocumento");
String documento = request.getParameter("documento");
String numeroHabitacionParam = request.getParameter("numeroHabitacion");
String fechaInicio = request.getParameter("fechaInicio");
String fechaFin = request.getParameter("fechaFin");

// Solo puede ocurrir si ningún dato del formulario es nulo
if (nombre != null && apellido != null && email != null && telefono != null &&
    tipoDocumento != null && documento != null && numeroHabitacionParam != null &&
    fechaInicio != null && fechaFin != null) {
	
 	// AutoCommit OFF para evitar que el huésped se cree primero que la reserva
    con.setAutoCommit(false);
	try {
		// Conversión a int del número de habitación
	    int numeroHabitacion = Integer.parseInt(numeroHabitacionParam);

		// Llamada al procedimiento sp_registrar_huesped de la base de datos
	    CallableStatement csHuesped = con.prepareCall("{call sp_registrar_huesped(?, ?, ?, ?, ?, ?)}");
	    csHuesped.setString(1, nombre);
	    csHuesped.setString(2, apellido);
	    csHuesped.setString(3, email);
	    csHuesped.setString(4, telefono);
	    csHuesped.setString(5, tipoDocumento);
	    csHuesped.setString(6, documento);
	    csHuesped.execute();
	    csHuesped.close();
	
	 	// Obtención del ID del huesped desde la base de datos
	    PreparedStatement psHuesped = con.prepareStatement("SELECT id_huesped FROM huesped WHERE documento = ?");
	    psHuesped.setString(1, documento);
	    ResultSet rsHuesped = psHuesped.executeQuery();
	    
	    int idHuesped = 0;
	    if (rsHuesped.next()) {
	        idHuesped = rsHuesped.getInt("id_huesped");
	    }
	    rsHuesped.close();
	    psHuesped.close();
	
	 	// Obtención del ID de la habitación desde la base de datos
	    PreparedStatement psHabitacion = con.prepareStatement("SELECT id_habitacion FROM habitacion WHERE numero = ?");
	    psHabitacion.setInt(1, numeroHabitacion);
	    ResultSet rsHabitacion = psHabitacion.executeQuery();
	    int idHabitacion = 0;
	    if (rsHabitacion.next()) {
	        idHabitacion = rsHabitacion.getInt("id_habitacion");
	    }
	    rsHabitacion.close();
	    psHabitacion.close();
	
	 	// Llamada al procedimiento sp_registrar_reserva de la base de datos
	    CallableStatement csReserva = con.prepareCall("{call sp_registrar_reserva(?, ?, ?, ?)}");
	
		csReserva.setInt(1, idHabitacion);
		csReserva.setInt(2, idHuesped);
		csReserva.setDate(3, java.sql.Date.valueOf(fechaInicio));
		csReserva.setDate(4, java.sql.Date.valueOf(fechaFin));
		
		csReserva.execute();
		
	    con.commit();
	    
	 	// Salir del modal
	    response.sendRedirect("reservas.jsp");
	    return;
	} catch (Exception e) {
		// Se captura Exception (no solo SQLException) porque java.sql.Date.valueOf
		// también puede fallar si llega una fecha malformada.
		con.rollback();
		session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
		response.sendRedirect("reservas.jsp#crear-reserva");
		return;
	} finally {
		// Reactivar el AutoCommit
	    con.setAutoCommit(true);
	}
}
	// Búsqueda por huésped, habitación o ID de reserva
	String busqueda = request.getParameter("buscar");
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Hotel Ullasa - Reservas</title>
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
            <a href="reservas.jsp" class="activo">Reservas</a>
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
        <div class="cabecera-seccion">
            <h2>Gestión de Reservas</h2>
            <a href="#crear-reserva" class="btn-primary">+ Nueva Reserva</a>
        </div>
        <p class="subtitulo">Crear, modificar o eliminar reservas de habitaciones.</p>
		<!-- Mensajes de confirmación luego de las acciones -->
        <% if ("activado".equals(request.getParameter("mensaje"))) { %>
            <div class="mensaje-exito" style="color:#4ade80;">✔ Check-in exitoso. La reserva ahora está ACTIVA y la habitación OCUPADA.</div>
        <% } %>
        <% if ("cancelado".equals(request.getParameter("mensaje"))) { %>
            <div class="mensaje-exito">✔ La reserva fue cancelada correctamente.</div>
        <% } %>

		<!-- Búsqueda por huésped, habitación o ID de reserva -->
		<form class="barra-filtros" method="get" action="reservas.jsp">
			<input type="text" name="buscar" value="<%= busqueda != null ? busqueda : "" %>" placeholder="Buscar por huésped, habitación o ID de reserva...">
			<button type="submit" class="btn-primary">Buscar</button>
			<% if (busqueda != null && !busqueda.isEmpty()) { %>
				<a href="reservas.jsp" class="btn-secondary">Limpiar</a>
			<% } %>
		</form>

		<!-- Tabla de reservas obtenidas desde la base de datos -->
        <div class="tabla-responsive">
            <table>
                <thead>
                    <tr>
                        <th>ID Reserva</th>
                        <th>Huésped (ID)</th>
                        <th>Habitación</th>
                        <th>Capacidad</th>
                        <th>Fecha Check-in</th>
                        <th>Fecha Check-out</th>
                        <th>Estado</th>
                        <th>Acciones</th>
                    </tr>
                </thead>
                <tbody>
                <%
                	// Obtención de los datos desde la base de datos, vía sp_buscar_reservas
                    // (recibe el término de búsqueda como bind variable, sin concatenarlo)
                    CallableStatement csBuscar = con.prepareCall("{call sp_buscar_reservas(?, ?)}");
                    if (busqueda != null && !busqueda.trim().isEmpty()) {
                        csBuscar.setString(1, busqueda.trim());
                    } else {
                        csBuscar.setNull(1, Types.VARCHAR);
                    }
                    csBuscar.registerOutParameter(2, oracle.jdbc.OracleTypes.CURSOR);
                    csBuscar.execute();
                    ResultSet rsTabla = (ResultSet) csBuscar.getObject(2);
                    boolean hayReservas = false;
                	// Crear una fila en la interfaz por cada fila de la base de datos
                    while (rsTabla.next()) {
                        hayReservas = true;
                        String estadoReserva = rsTabla.getString("estado");
                %>
                    <tr>
                    	<!-- Impresión de datos obtenidos de la base de datos -->
                        <td><%= rsTabla.getInt("id_reserva") %></td>
                        <td><%= rsTabla.getInt("id_huesped") %> - <%= rsTabla.getString("nombre") %></td>
                        <td><%= rsTabla.getInt("numero") %></td>
                        <td><%= rsTabla.getInt("capacidad") %> persona(s)</td>
                        <td><%= rsTabla.getDate("fecha_inicio") %></td>
                        <td><%= rsTabla.getDate("fecha_fin") %></td>
                        <td><span class="badge-<%= estadoReserva.toLowerCase().replace(" ", "-") %>"><%= estadoReserva %></span></td>
                        <td>
                        	<div class="acciones-reserva">
	                        	<!-- Solo permitir acceder al modal de acompañantes si la reserva está PENDIENTE o ACTIVA -->
	                            <% if ("PENDIENTE".equals(estadoReserva) || "ACTIVA".equals(estadoReserva)) { %>
	                                <a href="#acompanantes-<%= rsTabla.getInt("id_reserva") %>" class="btn-primary btn-small">Acompañantes</a>
	                            <% } %>
								<!-- Solo permitir CHECK-IN y cancelar si la reserva está PENDIENTE -->
	                            <% if ("PENDIENTE".equals(estadoReserva)) { %>
	                                <a href="#confirmar-activar-<%= rsTabla.getInt("id_reserva") %>" class="btn-editar btn-small" style="padding: 6px 14px; font-size: 12px; margin: 0 5px; border: 1px solid #00a8cc;">Check-In</a>
	                                <br><br>
	                                <a href="#confirmar-cancelar-<%= rsTabla.getInt("id_reserva") %>" class="btn-danger btn-small">Cancelar</a>
	                            <!-- Solo permitir CHECK-OUT si la reserva está activa -->
	                            <% } else if ("ACTIVA".equals(estadoReserva)) { %>
	                                <!-- Acciones: Activas -->
	                                <a href="#confirmar-checkout-<%= rsTabla.getInt("id_reserva") %>" class="btn-primary" style="background-color: #f59e0b; padding: 6px 14px; font-size: 12px; margin: 0 5px; border: none;">Check-Out</a>
	                            <% } %>
                            </div>
                        </td>
                    </tr>
                <%
                    }
                    rsTabla.close();
                    csBuscar.close();
                %>
                </tbody>
            </table>
        </div>
        <% if (!hayReservas) { %>
            <p style="color:#a0aec0; padding: 10px 0;">No se encontraron reservas que coincidan con la búsqueda.</p>
        <% } %>
    </section>

    <%
    // Modales dinámicos por reserva (misma búsqueda que la tabla, para no generar
    // modales de filas que no se están mostrando)
    CallableStatement csModales = con.prepareCall("{call sp_buscar_reservas(?, ?)}");
    if (busqueda != null && !busqueda.trim().isEmpty()) {
        csModales.setString(1, busqueda.trim());
    } else {
        csModales.setNull(1, Types.VARCHAR);
    }
    csModales.registerOutParameter(2, oracle.jdbc.OracleTypes.CURSOR);
    csModales.execute();
    ResultSet rsModales = (ResultSet) csModales.getObject(2);
    while (rsModales.next()) {
        int idReservaActual = rsModales.getInt("id_reserva");
        int idHuespedActual = rsModales.getInt("id_huesped");
        int idHabitacionActual = rsModales.getInt("id_habitacion");
    %>
		<!-- Doble verificación de que la reserva está pendiente para el Check-In y cancelar -->
        <% if ("PENDIENTE".equals(rsModales.getString("estado"))) { %>
        
        <!-- Modal: Check-In -->
        <div class="modal-overlay" id="confirmar-activar-<%= idReservaActual %>">
            <div class="modal">
            <!-- Cabecera del modal -->
                <div class="modal-header">
                    <h3>Realizar Check-In</h3>
                    <a href="#" class="modal-cerrar">&times;</a>
                </div>
                <!-- Cuerpo del modal -->
                <div class="modal-body">
                    <% if (error != null) { %>
                        <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
                    <% } %>
                    <p style="color: white; font-size: 15px; margin: 0 0 20px 0;">
                        ¿Desea registrar la llegada del huésped y cambiar la reserva a estado <strong>ACTIVA</strong>?
                    </p>
                    <div style="background: rgba(255,255,255,0.05); padding: 12px; border-radius: 6px; border: 1px solid rgba(34, 197, 94, 0.4);">
                        <strong>Huésped: </strong><%= rsModales.getString("nombre") %><br>
                        <strong>Habitación asignada: </strong><%= rsModales.getInt("numero") %>
                    </div>
                </div>
                <div class="modal-footer">
                <!-- Botones -->
                    <a href="#" class="btn-secondary">Regresar</a>
                    <form action="reservas.jsp" method="post" style="margin:0; padding:0; border:none; background:transparent; box-shadow:none; max-width:none;">
                        <input type="hidden" name="accion" value="activar">
                        <input type="hidden" name="idReserva" value="<%= idReservaActual %>">
                        <input type="hidden" name="idHuesped" value="<%= idHuespedActual %>">
                        <input type="hidden" name="idHabitacion" value="<%= idHabitacionActual %>">
                        <button type="submit" class="btn-primary" style="background-color: #22c55e;">Sí, Activar Reserva</button>
                    </form>
                </div>
            </div>
        </div>

        <!-- Modal: Cancelar -->
        <div class="modal-overlay" id="confirmar-cancelar-<%= idReservaActual %>">
            <div class="modal">
            <!-- Cabecera del modal -->
                <div class="modal-header">
                    <h3>Cancelar Reserva</h3>
                    <a href="#" class="modal-cerrar">&times;</a>
                </div>
                <!-- Cuerpo del modal -->
                <div class="modal-body">
                    <% if (error != null) { %>
                        <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
                    <% } %>
                    <p style="color: white; font-size: 15px; margin: 0 0 20px 0;">
                        ¿Está seguro de que desea cancelar esta reserva?
                    </p>
                    <div style="background: rgba(255,255,255,0.05); padding: 12px; border-radius: 6px; border: 1px solid rgba(255,255,255,0.1);">
                        <strong>ID Reserva: </strong><%= idReservaActual %><br>
                        <strong>Nombre de huésped: </strong><%= rsModales.getString("nombre") %><br>
                        <strong>Número de habitación: </strong><%= rsModales.getInt("numero") %>
                    </div>
                </div>
                <!-- Footer del modal (botones) -->
                <div class="modal-footer">
                    <a href="#" class="btn-secondary">Regresar</a>
                    <a href="reservas.jsp?accion=cancelar&id=<%= idReservaActual %>&huesped=<%= rsModales.getInt("id_huesped") %>" class="btn-danger">Sí, cancelar</a>
                </div>
            </div>
        </div>
        <% } %>

        <!-- Modal: Acompañantes -->
        <div class="modal-overlay" id="acompanantes-<%= idReservaActual %>">
            <div class="modal" style="max-width: 800px;">
            <!-- Cabecera del modal -->
                <div class="modal-header">
                    <h3>Acompañantes de la Reserva #<%= idReservaActual %></h3>
                    <a href="#" class="modal-cerrar">&times;</a>
                </div>

                <%
                	// Conteo de los acompañantes de la reserva
                    PreparedStatement psConteo = con.prepareStatement(
                        "SELECT COUNT(*) AS total FROM acompanante WHERE id_reserva = ?"
                    );
                    psConteo.setInt(1, idReservaActual);
                    ResultSet rsConteo = psConteo.executeQuery();
                    // Verificación si hay cupo en la reserva
                    int totalAcompanantes = 0;
                    if (rsConteo.next()) {
                        totalAcompanantes = rsConteo.getInt("total");
                    }
                    rsConteo.close();
                    psConteo.close();

                    int capacidadHabitacion = rsModales.getInt("capacidad");
                    int ocupacionActual = totalAcompanantes + 1;
                    boolean hayCupo = ocupacionActual < capacidadHabitacion;
                %>
				
				<!-- Cuerpo del modal -->
                <p class="modal-body" style="padding-top:0; padding-bottom:0; color: rgba(255,255,255,.7);">
                    Ocupación: <%= ocupacionActual %> / <%= capacidadHabitacion %> persona(s)
                </p>

                <% if (error != null) { %>
                    <p class="modal-body mensaje-exito" style="padding-top:0; padding-bottom:0; color:#f87171;">⚠ <%= error %></p>
                <% } %>

				<!-- Si hay cupo, permite añadir acompañante -->
                <% if (hayCupo) { %>
                <form class="modal-body" action="reservas.jsp" method="post">
                    <input type="hidden" name="accion" value="agregarAcompanante">
                    <input type="hidden" name="idReserva" value="<%= idReservaActual %>">
                    <div class="form-row">
                    <!-- Formulario de añadir acompañante -->
                        <div class="form-group">
                            <label>Nombre</label>
                            <input type="text" name="nombreAcompanante" required>
                        </div>
                        <div class="form-group">
                            <label>Apellido</label>
                            <input type="text" name="apellidoAcompanante" required>
                        </div>
                    </div>
                    <div class="form-row">
                        <div class="form-group">
                            <label>Tipo de documento</label>
                            <select name="tipoDocumentoAcompanante" required>
                                <option value="CEDULA">CEDULA</option>
                                <option value="PASAPORTE">PASAPORTE</option>
                                <option value="LICENCIA">LICENCIA</option>
                                <option value="OTRO">OTRO</option>
                            </select>
                        </div>
                        <div class="form-group">
                            <label>Número de documento</label>
                            <input type="text" name="documentoAcompanante" required>
                        </div>
                    </div>
                    <!-- Footer del modal (botón) -->
                    <div class="modal-footer" style="padding:10px 0;">
                        <button type="submit" class="btn-primary">Añadir acompañante</button>
                    </div>
                </form>
                <!-- Si no hay cupo, mensaje al usuario -->
                <% } else { %>
                <div class="modal-body">
                    <p style="color:#f87171;">
                        Esta habitación ya está a su capacidad máxima (<%= capacidadHabitacion %> persona(s)). No se pueden agregar más acompañantes.
                    </p>
                </div>
                <% } %>

                <hr style="margin:20px 0; border-color: rgba(255,255,255,.15);">
				<!-- Tabla listando los acompañantes ya registrados para la reserva -->
                <div class="modal-body">
                    <h4 style="margin-bottom:15px;">Acompañantes registrados</h4>
                    <table style="width:100%;">
                        <thead>
                            <tr>
                                <th>Nombre</th>
                                <th>Documento</th>
                                <th>Acción</th>
                            </tr>
                        </thead>
                        <tbody>
                        <%
                        	// Obteniendo a los acompañantes de la reserva
                            PreparedStatement psAcomp = con.prepareStatement(
                                "SELECT * FROM acompanante WHERE id_reserva = ? ORDER BY nombre"
                            );
                            psAcomp.setInt(1, idReservaActual);
                            ResultSet rsAcomp = psAcomp.executeQuery();
                            while (rsAcomp.next()) {
                        %>
                            <tr>
                                <td><%= rsAcomp.getString("nombre") %> <%= rsAcomp.getString("apellido1") %></td>
                                <td><%= rsAcomp.getString("tipo_documento") %> - <%= rsAcomp.getString("documento") %></td>
                                <!-- Botón de eliminar acompañante -->
                                <td>
                                    <a class="btn-danger" href="reservas.jsp?accion=eliminarAcompanante&idReserva=<%= idReservaActual %>&idAcompanante=<%= rsAcomp.getInt("id_acompanante") %>">Eliminar</a>
                                </td>
                            </tr>
                        <%
                            }
                            rsAcomp.close();
                            psAcomp.close();
                        %>
                        </tbody>
                    </table>
                </div>
            </div>
        </div>

		<!-- Doble verificación de reserva activa para check-out -->
        <% if ("ACTIVA".equals(rsModales.getString("estado"))) { %>
        <!-- Modal: Check-Out -->
        <div class="modal-overlay" id="confirmar-checkout-<%= idReservaActual %>">
            <div class="modal">
            	<!-- Cabecera del modal -->
                <div class="modal-header">
                    <h3>Realizar Check-Out</h3>
                    <a href="#" class="modal-cerrar">&times;</a>
                </div>
                <!-- Cuerpo del modal -->
                <div class="modal-body">
                    <% if (error != null) { %>
                        <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
                    <% } %>
                    <p style="color: white; font-size: 15px; margin: 0 0 20px 0;">
                        ¿Desea finalizar la estadía del huésped? Se liberará la habitación y se generará la factura final en el módulo de Pagos.
                    </p>
                    <div style="background: rgba(255,255,255,0.05); padding: 12px; border-radius: 6px; border: 1px solid #f59e0b;">
                        <strong>Huésped: </strong><%= rsModales.getString("nombre") %><br>
                        <strong>Habitación: </strong><%= rsModales.getInt("numero") %>
                    </div>
                </div>
                <!-- Footer del modal -->
                <div class="modal-footer">
                    <a href="#" class="btn-secondary">Regresar</a>
                    <form action="reservas.jsp" method="post" style="margin:0; padding:0; background:none; border:none;">
                        <input type="hidden" name="accion" value="checkout">
                        <input type="hidden" name="idReserva" value="<%= idReservaActual %>">
                        <input type="hidden" name="idHabitacion" value="<%= idHabitacionActual %>">
                        <input type="hidden" name="idHuesped" value="<%= idHuespedActual %>">
                        <button type="submit" class="btn-primary" style="background-color: #f59e0b;">Finalizar Estadía</button>
                    </form>
                </div>
            </div>
        </div>
        <% } %>

    <%
    } // Fin ciclo de modales
    rsModales.close();
    csModales.close();
    %>

    <!-- MODAL nueva reserva -->
    <div class="modal-overlay" id="crear-reserva">
        <div class="modal">
        	<!-- Cabecera del modal -->
            <div class="modal-header">
                <h3>Nueva Reserva</h3>
                <a href="#" class="modal-cerrar">&times;</a>
            </div>
            <!-- Cuerpo del modal -->
            <form class="modal-body" action="reservas.jsp" method="post">
                <% if (error != null) { %>
                    <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
                <% } %>
            	<!-- Fila 1 -->
                <div class="form-row">
                    <div class="form-group">
                        <label>Nombre de huésped</label>
                        <input type="text" name="nombre" required />
                    </div>
                    <div class="form-group">
                        <label>Apellido de huésped</label>
                        <input type="text" name="apellido" required />
                    </div>
                </div>
                <!-- Fila 2 -->
                <div class="form-row">
                    <div class="form-group">
                        <label>E-mail de huésped</label>
                        <input type="email" name="email" required />
                    </div>
                    <div class="form-group">
                        <label>Número de teléfono de huésped</label>
                        <input type="text" name="telefono" required />
                    </div>
                </div>
                <!-- Fila 3 -->
                <div class="form-row">
                    <div class="form-group">
                        <label>Tipo de documento</label>
                        <select name="tipoDocumento" required>
                            <option value="CEDULA">CEDULA</option>
                            <option value="PASAPORTE">PASAPORTE</option>
                            <option value="LICENCIA">LICENCIA</option>
                            <option value="OTRO">OTRO</option>
                        </select>
                    </div>
                    <div class="form-group">
                        <label>Número de documento</label>
                        <input type="text" name="documento" required />
                    </div>
                </div>
                <!-- Fila 4 -->
                <div class="form-row">
                    <div class="form-group">
                        <label>Número de Habitación</label>
                        <input type="number" name="numeroHabitacion" placeholder="Ej. 101" required />
                    </div>
                </div>
                <!-- Fila 5 -->
                <div class="form-row">
                    <div class="form-group">
                        <label>Fecha Inicio (Check-in)</label>
                        <input type="date" name="fechaInicio" required />
                    </div>
                    <div class="form-group">
                        <label>Fecha Fin (Check-out)</label>
                        <input type="date" name="fechaFin" required />
                    </div>
                </div>
                <!-- Footer del modal -->
                <div class="modal-footer" style="padding: 10px 0 0 0; border-top: none;">
                    <a href="#" class="btn-secondary" style="margin-right: 10px;">Cancelar</a>
                    <button type="submit" class="btn-primary">Guardar</button>
                </div>
            </form>
        </div>
    </div>

	<!-- FOOTER filtrado por rol -->
    <footer class="footer-home">
        <a href="home.jsp">Inicio</a>
        <a href="habitaciones.jsp">Habitaciones</a>
        <% if (rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="reservas.jsp">Reservas</a>
        <% } %>
        <% if (rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="pagos.jsp">Pagos</a>
        <% } %>
        <% if (rol.equals("ADMIN")) { %>
            <a href="reportes.jsp">Reportes</a>
        <% } %>
        <a href="about.jsp">Sobre nosotros</a>
        <p>&copy; 2026 Hotel Ullasa. Todos los derechos reservados.</p>
    </footer>
</body>
</html>
<%
//Cierre de conexión
if (con != null) con.close();
%>
