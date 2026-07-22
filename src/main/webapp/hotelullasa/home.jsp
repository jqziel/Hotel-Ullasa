<%@ page import="java.sql.*" %>
<%@ page contentType="text/html; charset=UTF-8" pageEncoding="UTF-8" %>
<%
	//Validación de sesión
    String rol = (String) session.getAttribute("rol");

	//Redireccionando al login si no se ha encontrado un rol (no logeado)
    if (rol == null) {
        response.sendRedirect("login.jsp");
        return;
    }
%>
<!DOCTYPE html>
<html lang="es">

<head>
    <meta charset="UTF-8" />
    <meta name="viewport" content="width=device-width, initial-scale=1.0" />
    <title>Hotel Ullasa - Inicio</title>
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
        <a href="home.jsp" class="activo">Inicio</a>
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
        <% } %>
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <a href="pagos.jsp">Pagos</a>
        <% } %>
    </nav>

    <!-- HERO -->
    <section class="hero">
      <div class="hero-overlay"></div>
      <div class="hero-contenido">
        <h1>BIENVENIDO</h1>
        <p>Bienvenido/a al sistema de gestión de nuestro hotel.</p>
        <div class="hero-estrellas">⭐⭐⭐⭐⭐</div>
      </div>
    </section>

    <!-- MÓDULOS DEL SISTEMA filtrados por rol -->
    <section class="seccion-home">
      <h2>Sistema de Gestión Interna</h2>
      <p>Selecciona el módulo con el que deseas trabajar.</p>

    <!-- Fila 1 -->
      <!-- Habitaciones -->
      	<div class="galeria-home" style="max-width: 1100px; margin: 0 auto 20px auto">
	        <article class="tarjeta-informativa">
	          <a href="habitaciones.jsp">
	            <img src="img/habitaciones.jpg" alt="Habitaciones" class="imagen-home"/>
	            <h3>Habitaciones</h3>
	          </a>
	          <p>Ver y cambiar el estado de las habitaciones del hotel.</p>
	        </article>

		<!-- Reservas -->
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <article class="tarjeta-informativa">
              <a href="reservas.jsp">
                <img src="img/reportes.jpg" alt="Reservas" class="imagen-home" />
                <h3>Reservas</h3>
              </a>
              <p>Crear, modificar o cancelar reservas de habitaciones.</p>
            </article>
        <% } %>

		<!-- Huéspedes -->
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <article class="tarjeta-informativa">
              <a href="huespedes.jsp">
                <img src="img/huespedes.jpg" alt="Huéspedes" class="imagen-home" />
                <h3>Huéspedes</h3>
              </a>
              <p>Registrar los datos de los clientes hospedados.</p>
            </article>
        	<% } %>
      	</div>

    <!-- Fila 2 -->
      <!-- Room Service -->
      <div class="galeria-home" style="max-width: 1100px; margin: 0 auto">
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <article class="tarjeta-informativa">
              <a href="roomservice.jsp">
                <img src="img/servicio a la habitacion.jpg" alt="Room Service" class="imagen-home"/>
                <h3>Room Service</h3>
              </a>
              <p>Registrar pedidos de comida o lavandería a la habitación.</p>
            </article>
        <% } %>

		<!-- Pagos -->
        <% if(rol.equals("ADMIN") || rol.equals("RECEPCION")) { %>
            <article class="tarjeta-informativa">
              <a href="pagos.jsp">
                <img src="img/checkout.jpeg" alt="Pagos" class="imagen-home" />
                <h3>Pagos y Checkout</h3>
              </a>
              <p>Calcular la factura total y registrar el pago del huésped.</p>
            </article>
        <% } %>

		<!-- Reportes -->
        <% if(rol.equals("ADMIN")) { %>
            <article class="tarjeta-informativa">
              <a href="reportes.jsp">
                <img src="img/reportes.jpg" alt="Reportes" class="imagen-home" />
                <h3>Reportes</h3>
              </a>
              <p>Ver habitaciones ocupadas y el dinero recaudado en el mes.</p>
            </article>
        <% } %>
      </div>
    </section>

    <hr class="divisor-seccion" />

    <!-- SECCIÓN DE NOTICIAS -->
    <section class="seccion-noticias">
    	<!-- Cabecera -->
        <h2>Noticias del Sector Hotelero</h2>
        <p class="subtitulo-noticias">Mantente al día con las últimas tendencias en gestión y tecnología hotelera.</p>
        <div class="noticias-grid">
            <!-- ARTÍCULO 1 -->
            <div class="noticia-card">
                <img src="img/noticia1.jpg" alt="Demanda Hotelera" class="noticia-img"/>
                <!-- Cabecera de la noticia -->
                <div class="noticia-body">
                    <div class="noticia-meta">Demanda Hotelera</div>
                    <!-- Cuerpo de la noticia -->
                    <h3>Minor Hotels: la demanda turística vuelve a Oriente Medio con repuntes de reservas</h3>
                    <p>
                        La recuperación del turismo en Oriente Medio empieza a reflejarse en las reservas hoteleras.
                        Minor Hotels, con 26 establecimientos en la región, ha registrado un aumento del 143% en las
                        noches de habitación reservadas en la última semana completa de junio y un repunte del 575%
                        en el canal mayorista internacional, uno de los segmentos más afectados por la coyuntura reciente,
                        con incrementos de demanda procedente de Reino Unido, Alemania y Rusia. Se confirma así el regreso
                        de la confianza en los principales mercados internacionales y regionales.
                    </p>
                    <!-- Referencia -->
                    <a href="https://www.hosteltur.com/177383_minor-hotels-la-demanda-turistica-vuelve-a-oriente-medio-con-repuntes-de-reservas.html" target="_blank" class="noticia-enlace">
                        Leer artículo completo →
                    </a>
                </div>
            </div>
            <!-- ARTÍCULO 2 -->
            <div class="noticia-card">
                <img src="img/noticia2.jpg" alt="Inversión Hotelera" class="noticia-img"/>
                <!-- Cabecera de la noticia -->
                <div class="noticia-body">
                    <div class="noticia-meta">Inversion Hotelera</div>
                    <!-- Cuerpo de la noticia -->
                    <h3>La inversión hotelera en España crece un 26,5% y alcanza 2.460 M€ hasta junio</h3>
                    <p>
                        La inversión hotelera en España alcanzó los 2.460 millones de euros en el primer semestre de 2026,
                        un 26,5% más que en el mismo periodo del año anterior, según datos de Colliers. La cifra supone
                        un nuevo máximo histórico para un primer semestre, periodo en el que también se alcanzó un récord
                        en el precio medio por habitación, con 213.300 euros, más del doble que hace diez años.
                    </p>
                    <!-- Referencia -->
                    <a href="https://www.hosteltur.com/177270_la-inversion-hotelera-en-espana-crece-un-265-y-alcanza-2460-m-hasta-junio.html" target="_blank" class="noticia-enlace">
                        Leer artículo completo →
                    </a>
                </div>
            </div>
            <!-- ARTÍCULO 3 -->
            <div class="video-card">
            	<!-- Video -->
                <div class="video-contenedor">
                    <iframe src="https://www.youtube.com/embed/91fdZDNgzXA?si=3AUbrWMByNdVCpPv" title="Cómo funciona un sistema de gestión hotelera (PMS)" allow="accelerometer; autoplay; clipboard-write; encrypted-media; gyroscope; picture-in-picture" allowfullscreen
                    ></iframe>
                </div>
                <!-- Cabecera de la noticia -->
                <div class="noticia-body">
                    <div class="noticia-meta">Gestión Hotelera</div>
                    <!-- Cuerpo de la noticia -->
                    <h3>¿Cómo funciona un Sistema de Gestión Hotelera (PMS)?</h3>
                    <p>
                        Sistema para la gestión de hoteles, hospedajes, basado e integrado en la Web.
                        Mantiene tu negocio funcionando sin problemas, automatizando las tareas repetitivas y aburridas,
                        permitiéndote ahorrar tiempo y dinero, trabajar de manera eficiente y desde cualquier lugar.
                        El sistema hotelero sirve para gestionar las habitaciones y clientes de su alojamiento de una
                        forma intuitiva. Al estar alojado en la nube, es funcional y accesible desde cualquier sitio y dispositivo.
                    </p>
                    <!-- Referencia -->
                    <a href="https://www.youtube.com/watch?v=91fdZDNgzXA" target="_blank" class="noticia-enlace" style="margin-top: 15px;">
                        Ver video en YouTube →
                    </a>
                </div>
            </div>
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