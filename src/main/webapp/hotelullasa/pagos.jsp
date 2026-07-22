<%@ page import="java.sql.*" %>
<%@ page import="database.ErrorUtil" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="conexion.jsp" %>

<%!
    // Arma la URL de vuelta a pagos.jsp conservando el filtro de estado y/o la búsqueda,
    // si estaban activos. mensajeExtra (puede ser null) se antepone como primer parámetro,
    // por ejemplo "mensaje=pagado".
    private String construirDestinoPagos(String mensajeExtra, String estado, String busqueda) {
        StringBuilder sb = new StringBuilder("pagos.jsp");
        boolean primero = true;
        if (mensajeExtra != null && !mensajeExtra.isEmpty()) {
            sb.append("?").append(mensajeExtra);
            primero = false;
        }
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
            primero = false;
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
	// Página solo accesible por ADMIN y RECEPCION
    } else if (!rol.equals("ADMIN") && !rol.equals("RECEPCION")) {
        response.sendRedirect("home.jsp");
        return;
    }

    // Procesar cobro de pago
    String accion = request.getParameter("accion");

    if ("procesarPago".equals(accion)) {
        int idReserva = Integer.parseInt(request.getParameter("id_reserva"));
        double monto = Double.parseDouble(request.getParameter("monto"));
        String tipoPago = request.getParameter("tipo_pago");
        String metodoPago = request.getParameter("metodo_pago");
        int idPago = Integer.parseInt(request.getParameter("id_pago"));
        String filtroActual = request.getParameter("filtroActual");
        String busquedaActual = request.getParameter("busquedaActual");

        try {
            if ("GARANTIA".equals(tipoPago)) {
                // Llamada a SP: Pago de garantía
                CallableStatement cs = con.prepareCall("{call sp_pagar_garantia(?, ?)}");
                cs.setInt(1, idReserva);
                cs.setString(2, metodoPago);
                cs.execute();
                cs.close();
            } else {
                // Llamada a SP: Registro de pago final
                CallableStatement cs = con.prepareCall("{call sp_registrar_pago(?, ?, ?, ?)}");
                cs.setInt(1, idReserva);
                cs.setDouble(2, monto);
                cs.setString(3, metodoPago);
                cs.setString(4, usuarioLogueado != null ? usuarioLogueado : "admin");
                cs.execute();
                cs.close();
            }

            response.sendRedirect(construirDestinoPagos("mensaje=pagado", filtroActual, busquedaActual));
            return;
        } catch (SQLException e) {
            // No se pudo procesar el pago (pago parcial, método inválido, garantía ya
            // pagada, etc.): se vuelve a abrir el mismo modal mostrando el motivo.
            session.setAttribute("error", ErrorUtil.mensajeAmigable(e));
            response.sendRedirect(construirDestinoPagos(null, filtroActual, busquedaActual) + "#modal-pagar-" + idPago);
            return;
        }
    }

    // Mensaje de error de la acción anterior, si lo hay (se muestra una sola vez)
    String error = (String) session.getAttribute("error");
    if (error != null) {
        session.removeAttribute("error");
    }

    // Preparar filtro de estado y búsqueda — ahora vía sp_listar_pagos, que recibe ambos
    // como bind variables en vez de concatenarlos directamente en el SQL.
    String filtroEstado = request.getParameter("estado");
    String busqueda = request.getParameter("buscar");

    CallableStatement csListar = con.prepareCall("{call sp_listar_pagos(?, ?, ?)}");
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
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Hotel Ullasa - Pagos</title>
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
            <a href="roomservice.jsp">Room Service</a>
            <a href="pagos.jsp" class="activo">Pagos</a>
        <% } %>
    </nav>

    <section class="seccion-pagina">
        <h2>Gestión de Pagos</h2>
        <p class="subtitulo">Registra el cobro de garantías y liquidaciones finales.</p>

        <% if ("pagado".equals(request.getParameter("mensaje"))) { %>
            <div class="mensaje-exito" style="color:#4ade80;">✔ El pago ha sido registrado correctamente y la transacción quedó auditada.</div>
        <% } %>

        <form class="barra-filtros" method="get" action="pagos.jsp">
            <select id="filtroEstado" name="estado" onchange="this.form.submit()">
                <option value="todos" <%= (filtroEstado == null || filtroEstado.equals("todos")) ? "selected" : "" %>>Todos los Estados</option>
                <option value="PENDIENTE" <%= "PENDIENTE".equals(filtroEstado) ? "selected" : "" %>>PENDIENTE</option>
                <option value="PAGADO" <%= "PAGADO".equals(filtroEstado) ? "selected" : "" %>>PAGADO</option>
                <option value="CANCELADO" <%= "CANCELADO".equals(filtroEstado) ? "selected" : "" %>>CANCELADO</option>
                <option value="REEMBOLSADO" <%= "REEMBOLSADO".equals(filtroEstado) ? "selected" : "" %>>REEMBOLSADO</option>
                <option value="RETENIDO" <%= "RETENIDO".equals(filtroEstado) ? "selected" : "" %>>RETENIDO</option>
            </select>
            <input type="text" name="buscar" value="<%= busqueda != null ? busqueda : "" %>" placeholder="Buscar por huésped, habitación o ID de reserva...">
            <button type="submit" class="btn-primary">Buscar</button>
            <% if (busqueda != null && !busqueda.isEmpty()) { %>
                <a href="<%= construirDestinoPagos(null, filtroEstado, null) %>" class="btn-secondary">Limpiar búsqueda</a>
            <% } %>
        </form>

        <div class="tabla-responsive">
            <table style="width: 100%; min-width: 900px;">
                <thead>
                    <tr>
                        <th>Reserva</th>
                        <th>Huésped</th>
                        <th>Concepto</th>
                        <th>Monto</th>
                        <th>Fecha Pago</th>
                        <th>Método</th>
                        <th>Estado</th>
                        <th>Acción</th>
                    </tr>
                </thead>
                <tbody>
                    <% boolean hayPagos = false;
                       while(rs.next()) { 
                        hayPagos = true;
                        int idPago = rs.getInt("id_pago");
                        int idReserva = rs.getInt("id_reserva");
                        String estadoActual = rs.getString("estado");
                        String tipoPago = rs.getString("tipo_pago");
                        double montoTotal = rs.getDouble("monto_total");
                    %>
                    <tr>
                        <td>#<%= idReserva %></td>
                        <td><%= rs.getString("nombre") %> <%= rs.getString("apellido1") %></td>
                        <td><%= tipoPago %></td>
                        <td><strong>$<%= String.format("%.2f", montoTotal) %></strong></td>
                        <td><%= rs.getDate("fecha_pago") != null ? rs.getDate("fecha_pago") : "-" %></td>
                        <td><%= rs.getString("metodo_pago") != null ? rs.getString("metodo_pago") : "-" %></td>
                        <td><span class="badge-<%= estadoActual.toLowerCase().replace(" ", "-") %>"><%= estadoActual %></span></td>
                        <td>
                            <% if ("PENDIENTE".equals(estadoActual)) { %>
                                <!-- Acción: Cobrar -->
                                <a href="#modal-pagar-<%= idPago %>" class="btn-primary" style="background-color: #22c55e; padding: 6px 14px; font-size: 12px; border:none; text-decoration:none;">Cobrar</a>
                            <% } else { %>
                                <span style="color:#a0aec0; font-size:12px;">Completado</span>
                            <% } %>
                        </td>
                    </tr>
                    <% } %>
                    <% rs.close(); csListar.close(); %>
                </tbody>
            </table>
            <% if (!hayPagos) { %>
                <p style="color:#a0aec0; padding: 10px 0;">No se encontraron pagos que coincidan con la búsqueda o el filtro aplicado.</p>
            <% } %>
        </div>
    </section>

    <!-- Modales de Pago -->
    <%
        CallableStatement csModales = con.prepareCall("{call sp_listar_pagos(?, ?, ?)}");
        if (filtroEstado != null && !filtroEstado.equals("todos")) {
            csModales.setString(1, filtroEstado);
        } else {
            csModales.setNull(1, Types.VARCHAR);
        }
        if (busqueda != null && !busqueda.trim().isEmpty()) {
            csModales.setString(2, busqueda.trim());
        } else {
            csModales.setNull(2, Types.VARCHAR);
        }
        csModales.registerOutParameter(3, oracle.jdbc.OracleTypes.CURSOR);
        csModales.execute();
        ResultSet rsModales = (ResultSet) csModales.getObject(3);
        while(rsModales.next()) {
            if ("PENDIENTE".equals(rsModales.getString("estado"))) {
                int idPagoM = rsModales.getInt("id_pago");
                int idReservaM = rsModales.getInt("id_reserva");
                String tipoPagoM = rsModales.getString("tipo_pago");
                double montoM = rsModales.getDouble("monto_total");
    %>
    <div class="modal-overlay" id="modal-pagar-<%= idPagoM %>">
        <div class="modal" style="max-width: 400px;">
            <div class="modal-header">
                <h3>Procesar Pago</h3>
                <a href="#" class="modal-cerrar">&times;</a>
            </div>
            <form class="modal-body" action="pagos.jsp" method="post">
                <input type="hidden" name="accion" value="procesarPago">
                <input type="hidden" name="id_reserva" value="<%= idReservaM %>">
                <input type="hidden" name="id_pago" value="<%= idPagoM %>">
                <input type="hidden" name="tipo_pago" value="<%= tipoPagoM %>">
                <input type="hidden" name="monto" value="<%= montoM %>">
                <input type="hidden" name="filtroActual" value="<%= filtroEstado != null ? filtroEstado : "" %>">
                <input type="hidden" name="busquedaActual" value="<%= busqueda != null ? busqueda : "" %>">

                <% if (error != null) { %>
                    <p class="mensaje-exito" style="color:#f87171;">⚠ <%= error %></p>
                <% } %>

                <p style="color: white; margin-bottom: 20px; font-size: 14px;">
                    Se registrará el cobro de <strong>$<%= String.format("%.2f", montoM) %></strong> por concepto de <strong><%= tipoPagoM %></strong> para la Reserva #<%= idReservaM %>.
                </p>

                <div class="form-group">
                    <label>Método de Pago del Cliente</label>
                    <select name="metodo_pago" required style="width:100%; padding:10px; border-radius:6px; background:rgba(255,255,255,0.08); color:white; border:1px solid rgba(255,255,255,0.2);">
                        <option value="TARJETA">Tarjeta de Crédito / Débito</option>
                        <option value="EFECTIVO">Efectivo</option>
                        <option value="TRANSFERENCIA">Transferencia Bancaria</option>
                    </select>
                </div>
                
                <div class="modal-footer" style="padding: 10px 0 0 0; border-top: none; margin-top:20px;">
                    <a href="#" class="btn-secondary" style="margin-right: 10px; text-decoration:none;">Cancelar</a>
                    <button type="submit" class="btn-primary" style="background-color: #22c55e;">Confirmar Pago</button>
                </div>
            </form>
        </div>
    </div>
    <% 
            }
        } 
        rsModales.close();
        csModales.close();
    %>
	<!-- PIE DE PÁGINA filtrado por rol -->
    <footer class="footer-home">
        <a href="home.jsp">Inicio</a>
        <a href="habitaciones.jsp">Habitaciones</a>
        <a href="reservas.jsp">Reservas</a>
        <a href="pagos.jsp">Pagos</a>
        <a href="reportes.jsp">Reportes</a>
        <a href="about.jsp">Sobre nosotros</a>
        <p>&copy; 2026 Hotel Ullasa. Todos los derechos reservados.</p>
    </footer>
</body>
</html>
<%
	// Cierre de conexión
    if (con != null) {
        con.close();
    }
%>
