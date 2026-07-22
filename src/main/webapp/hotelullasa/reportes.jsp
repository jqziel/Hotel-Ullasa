<%@ page import="java.sql.*" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%@ include file="conexion.jsp" %>
<%
    // Validación de sesión
    String rol = (String) session.getAttribute("rol");

	//Redireccionando al login si no se ha encontrado un rol (no logeado)
    if (rol == null) {
        response.sendRedirect("login.jsp");
        return;
     // Página solo accesible por ADMIN
    } else if (!rol.equals("ADMIN")) {
        response.sendRedirect("home.jsp");
        return;
    }

    // Búsqueda dentro del detalle de huéspedes actuales (por habitación o huésped)
    String buscarHuesped = request.getParameter("buscarHuesped");

    // Cálculo de KPIs
    Statement st = con.createStatement();
    
    // Total ingresos pagados
    ResultSet rsIngresos = st.executeQuery("SELECT SUM(monto_total) AS total_ingresos FROM pago WHERE estado = 'PAGADO'");
    double totalIngresos = 0;
    if (rsIngresos.next()) totalIngresos = rsIngresos.getDouble("total_ingresos");
    rsIngresos.close();

    // Habitaciones Disponibles
    ResultSet rsDisp = st.executeQuery("SELECT COUNT(*) AS total FROM habitacion WHERE estado = 'DISPONIBLE'");
    int totalDisp = 0;
    if (rsDisp.next()) totalDisp = rsDisp.getInt("total");
    rsDisp.close();

    // Reservas activas hoy
    ResultSet rsRes = st.executeQuery("SELECT COUNT(*) AS total FROM reservacion WHERE estado = 'ACTIVA'");
    int totalActivas = 0;
    if (rsRes.next()) totalActivas = rsRes.getInt("total");
    rsRes.close();
%>
<!DOCTYPE html>
<html lang="es">
<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Hotel Ullasa - Reportes</title>
    <link rel="stylesheet" href="style.css" />
    <style>
        .css-bar-container { background: rgba(255,255,255,0.1); border-radius: 4px; width: 100%; height: 20px; overflow: hidden; margin-top: 5px; }
        .css-bar-fill { height: 100%; }
        .disp-bar { background: #4ade80; }
        .ocup-bar { background: #f87171; }
        .limp-bar { background: #facc15; }
        .mant-bar { background: #a78bfa; }
    </style>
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
            <a href="reportes.jsp" class="activo">Reportes</a>
        <% } %>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="roomservice.jsp">Room Service</a>
            <a href="pagos.jsp">Pagos</a>
        <% } %>
    </nav>
	<!-- Cabecera -->
    <section class="seccion-pagina">
        <h2>Dashboard Gerencial</h2>
        <p class="subtitulo">Resumen general de ocupación e ingresos (Generado en vivo desde la BD).</p>

        <!-- KPIs -->
        <div class="kpi-grid" style="display:grid; grid-template-columns: repeat(3, 1fr); gap: 20px; margin-bottom: 30px;">
            <div class="kpi-card" style="background: rgba(255,255,255,0.05); padding: 20px; border-radius: 8px; text-align: center; border: 1px solid rgba(255,255,255,0.1);">
                <div style="font-size: 30px; margin-bottom: 10px;">💰</div>
                <div style="font-size: 24px; font-weight: bold; color: white;">$<%= String.format("%.2f", totalIngresos) %></div>
                <div style="color: #94a3b8; font-size: 14px;">Ingresos Totales (Pagados)</div>
            </div>
            <div class="kpi-card" style="background: rgba(255,255,255,0.05); padding: 20px; border-radius: 8px; text-align: center; border: 1px solid rgba(255,255,255,0.1);">
                <div style="font-size: 30px; margin-bottom: 10px;">🛏️</div>
                <div style="font-size: 24px; font-weight: bold; color: white;"><%= totalDisp %></div>
                <div style="color: #94a3b8; font-size: 14px;">Habitaciones Disponibles</div>
            </div>
            <div class="kpi-card" style="background: rgba(255,255,255,0.05); padding: 20px; border-radius: 8px; text-align: center; border: 1px solid rgba(255,255,255,0.1);">
                <div style="font-size: 30px; margin-bottom: 10px;">📋</div>
                <div style="font-size: 24px; font-weight: bold; color: white;"><%= totalActivas %></div>
                <div style="color: #94a3b8; font-size: 14px;">Reservas Activas (Check-in real)</div>
            </div>
        </div>

        <div style="display:grid; grid-template-columns: 1fr 1fr; gap: 20px;">
            <!-- Gráfica de Ocupación -->
            <div style="background: rgba(255,255,255,0.03); padding: 20px; border-radius: 8px; border: 1px solid rgba(255,255,255,0.1);">
                <h3 style="color: white; margin-top: 0; border-bottom: 1px solid rgba(255,255,255,0.1); padding-bottom: 10px;">Resumen del Estado del Hotel</h3>
                <%
                    // Porcentajes de habitaciones
                    String sqlEstados = "SELECT estado, COUNT(*) as cantidad, ROUND((COUNT(*)*100.0)/(SELECT COUNT(*) FROM habitacion), 1) as porcentaje FROM habitacion GROUP BY estado";
                    Statement stEstados = con.createStatement();
                    ResultSet rsEstados = stEstados.executeQuery(sqlEstados);
                    
                    while(rsEstados.next()) {
                        String estado = rsEstados.getString("estado");
                        int cantidad = rsEstados.getInt("cantidad");
                        double porcentaje = rsEstados.getDouble("porcentaje");
                        
                        // Gráfico de barras
                        String barClass = "css-bar-fill";
                        if ("DISPONIBLE".equals(estado)) barClass += " disp-bar";
                        else if ("OCUPADA".equals(estado)) barClass += " ocup-bar";
                        else if ("LIMPIEZA".equals(estado) || "EN LIMPIEZA".equals(estado)) barClass += " limp-bar";
                        else barClass += " mant-bar";
                %>
                <div style="margin-bottom: 15px;">
                    <div style="display: flex; justify-content: space-between; color: white; font-size: 14px;">
                        <span><strong><%= estado %></strong> (<%= cantidad %> habs.)</span>
                        <span><%= porcentaje %>%</span>
                    </div>
                    <div class="css-bar-container">
                        <div class="<%= barClass %>" style="width: <%= porcentaje %>%;"></div>
                    </div>
                </div>
                <%
                    }
                    rsEstados.close();
                    stEstados.close();
                %>
            </div>

            <!-- Gráfica de Ingresos por Servicio -->
            <div style="background: rgba(255,255,255,0.03); padding: 20px; border-radius: 8px; border: 1px solid rgba(255,255,255,0.1);">
                <h3 style="color: white; margin-top: 0; border-bottom: 1px solid rgba(255,255,255,0.1); padding-bottom: 10px;">Top Room Service (Procedimiento Almacenado)</h3>
                <table style="width: 100%; border-collapse: collapse; color: white; font-size: 14px;">
                    <thead>
                        <tr style="border-bottom: 1px solid rgba(255,255,255,0.1); text-align: left;">
                            <th style="padding: 10px 0;">Servicio</th>
                            <th style="padding: 10px 0; text-align: center;">Pedidos</th>
                            <th style="padding: 10px 0; text-align: right;">Ingresos</th>
                        </tr>
                    </thead>
                    <tbody>
                <%
                    // Llamada a SP: Ingresos por Servicio
                    CallableStatement csServ = con.prepareCall("{call sp_reporte_ingresos_servicios(?)}");
                    csServ.registerOutParameter(1, oracle.jdbc.OracleTypes.CURSOR);
                    csServ.execute();
                    ResultSet rsServ = (ResultSet) csServ.getObject(1);
                    
                    double maxIngreso = 0;
                    boolean first = true;

                    while(rsServ.next()) {
                        String nombreService = rsServ.getString("nombre_service");
                        int totalPedidos = rsServ.getInt("total_unidades");
                        double ingresosTot = rsServ.getDouble("total_ingreso");
                        
                        if (first) { maxIngreso = ingresosTot; first = false; }
                        double widthPct = (maxIngreso > 0) ? (ingresosTot / maxIngreso) * 100 : 0;
                %>
                        <tr style="border-bottom: 1px solid rgba(255,255,255,0.05);">
                            <td style="padding: 10px 0;"><%= nombreService %></td>
                            <td style="padding: 10px 0; text-align: center;"><%= totalPedidos %></td>
                            <td style="padding: 10px 0; text-align: right;">
                                <strong>$<%= String.format("%.2f", ingresosTot) %></strong>
                                <div class="css-bar-container" style="height: 4px; background: transparent; margin-top:3px;">
                                    <div class="css-bar-fill" style="width: <%= widthPct %>%; float: right; background: #38bdf8;"></div>
                                </div>
                            </td>
                        </tr>
                <%
                    }
                    rsServ.close();
                    csServ.close();
                %>
                    </tbody>
                </table>
            </div>
        </div>

        <!-- Detalle de Huéspedes -->
        <h3 style="color: white; margin-top: 40px; border-bottom: 1px solid rgba(255,255,255,0.1); padding-bottom: 10px;">Detalle de Huéspedes Actuales (Procedimiento Almacenado)</h3>

        <!-- Búsqueda por habitación o huésped -->
        <form class="barra-filtros" method="get" action="reportes.jsp">
            <input type="text" name="buscarHuesped" value="<%= buscarHuesped != null ? buscarHuesped : "" %>" placeholder="Buscar por habitación o huésped...">
            <button type="submit" class="btn-primary">Buscar</button>
            <% if (buscarHuesped != null && !buscarHuesped.isEmpty()) { %>
                <a href="reportes.jsp" class="btn-secondary">Limpiar</a>
            <% } %>
        </form>

        <div class="tabla-responsive">
            <table style="width: 100%; text-align: left; color: white; background: rgba(255,255,255,0.02); border-radius: 8px;">
                <thead>
                    <tr style="background: rgba(255,255,255,0.05);">
                        <th style="padding: 15px;">Habitación</th>
                        <th style="padding: 15px;">Tipo</th>
                        <th style="padding: 15px;">Tarifa</th>
                        <th style="padding: 15px;">Huésped Titular</th>
                        <th style="padding: 15px;">Fecha de Salida (Check-out)</th>
                    </tr>
                </thead>
                <tbody>
                    <%
                        // Llamada a SP: Ocupación actual (con búsqueda opcional)
                        CallableStatement csOcup = con.prepareCall("{call sp_reporte_ocupacion(?, ?)}");
                        if (buscarHuesped != null && !buscarHuesped.trim().isEmpty()) {
                            csOcup.setString(1, buscarHuesped.trim());
                        } else {
                            csOcup.setNull(1, Types.VARCHAR);
                        }
                        csOcup.registerOutParameter(2, oracle.jdbc.OracleTypes.CURSOR);
                        csOcup.execute();
                        ResultSet rsOcup = (ResultSet) csOcup.getObject(2);
                        boolean hayOcupadas = false;
                        
                        while(rsOcup.next()) {
                            hayOcupadas = true;
                    %>
                    <tr style="border-bottom: 1px solid rgba(255,255,255,0.05);">
                        <td style="padding: 15px;"><b><%= rsOcup.getString("habitacion") %></b></td>
                        <td style="padding: 15px;"><%= rsOcup.getString("tipo") %></td>
                        <td style="padding: 15px;">$<%= String.format("%.2f", rsOcup.getDouble("precio_noche")) %></td>
                        <td style="padding: 15px;"><%= rsOcup.getString("nombre") %> <%= rsOcup.getString("apellido1") %></td>
                        <td style="padding: 15px;"><span class="badge-activa"><%= rsOcup.getDate("check_out") %></span></td>
                    </tr>
                    <%
                        }
                        if(!hayOcupadas) {
                            String mensajeVacio = (buscarHuesped != null && !buscarHuesped.trim().isEmpty())
                                ? "No se encontraron huéspedes actuales que coincidan con la búsqueda."
                                : "No hay habitaciones ocupadas actualmente. Realice un Check-in.";
                            out.print("<tr><td colspan='5' style='padding: 20px; text-align:center; color:#a0aec0;'>" + mensajeVacio + "</td></tr>");
                        }
                        rsOcup.close();
                        csOcup.close();
                    %>
                </tbody>
            </table>
        </div>

    </section>
	<!-- PIE DE PÁGINA filtrado por rol -->
    <footer class="footer-home">
        <a href="home.jsp">Inicio</a>
        <a href="habitaciones.jsp">Habitaciones</a>
        <a href="reservas.jsp">Reservas</a>
        <a href="pagos.jsp">Pagos</a>
        <a href="reportes.jsp" class="activo">Reportes</a>
        <a href="about.jsp">Sobre nosotros</a>
        <p>&copy; 2026 Hotel Ullasa. Todos los derechos reservados.</p>
    </footer>
</body>
</html>
<%
	//Cierre de statements y conexión
    st.close();
    if (con != null) {
        con.close();
    }
%>
