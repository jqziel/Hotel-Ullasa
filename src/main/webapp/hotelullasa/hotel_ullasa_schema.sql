SET SERVEROUTPUT ON;
SET LINESIZE 160;
SET PAGESIZE 100;

-- ==============================================================================================
-- 1. DROPS (permite volver a ejecutar el script sobre un esquema ya existente)
-- ==============================================================================================

drop trigger trg_reserva_ocupar_habitacion;
drop trigger trg_auditoria_pagos;
drop trigger trg_validar_fechas;

drop view vw_detalle_consumos;
drop view vw_cuentas_por_cobrar;
drop view vw_llegadas_hoy;
drop view vw_reporte_ingresos_servicios;
drop view vw_reporte_ocupacion;
drop view vista_historial_huespedes;
drop view vista_disponibilidad;
drop view vista_reservas_activas;
drop view vw_estado_habitaciones;

drop procedure sp_reporte_ingresos_servicios;
drop procedure sp_reporte_ocupacion;
drop procedure sp_listar_pagos;
drop procedure sp_registrar_pago;
drop procedure sp_buscar_consumos;
drop procedure sp_registrar_servicio;
drop procedure sp_eliminar_acompanante;
drop procedure sp_registrar_acompanante;
drop procedure sp_terminar_limpieza;
drop procedure sp_check_out;
drop procedure sp_check_in;
drop procedure sp_pagar_garantia;
drop procedure sp_no_show;
drop procedure sp_buscar_reservas;
drop procedure sp_cancelar_reserva;
drop procedure sp_registrar_reserva;
drop procedure sp_buscar_huespedes;
drop procedure sp_eliminar_huesped;
drop procedure sp_modificar_huesped;
drop procedure sp_registrar_huesped;
drop procedure sp_listar_habitaciones;
drop procedure sp_cambiar_estado_habitacion;
drop procedure sp_comprobar_usuario;

drop procedure insertarempleado;
drop procedure insertarroomservice;
drop procedure insertarhabitacion;
drop procedure insertarhuesped;

drop function fn_reserva_activa;
drop function fn_obtener_rol_usuario;
drop function fn_hash_password;
drop function fn_calcular_total_factura;
drop function fn_saldo_pendiente;
drop function fn_calcular_costo_hospedaje;
drop function fn_calcular_total_servicios;
drop function fn_calcular_garantia;
drop function fn_habitacion_disponible;

drop table auditoria_pagos    cascade constraints;
drop table acompanante        cascade constraints;
drop table atencion           cascade constraints;
drop table consumo            cascade constraints;
drop table pago               cascade constraints;
drop table reservacion        cascade constraints;
drop table usuario            cascade constraints;
drop table empleado           cascade constraints;
drop table room_service       cascade constraints;
drop table habitacion         cascade constraints;
drop table huesped            cascade constraints;

drop sequence seq_acompanante;
drop sequence seq_auditoria_pagos;
drop sequence seq_servicio_prestado;
drop sequence seq_pago;
drop sequence seq_reserva;
drop sequence seq_huesped;

-- ==============================================================================================
-- 2. SECUENCIAS
-- ==============================================================================================
-- Los IDs de huésped 1-6 se reservan para los datos de demostración (sección 11);
-- seq_huesped arranca en 10 para no chocar con ellos cuando se registre huéspedes reales.

create sequence seq_huesped           start with 10    increment by 1;
create sequence seq_reserva           start with 1000  increment by 1;
create sequence seq_pago              start with 5000  increment by 1;
create sequence seq_servicio_prestado start with 20000 increment by 1;
create sequence seq_auditoria_pagos   start with 1     increment by 1;
create sequence seq_acompanante       start with 1     increment by 1;

-- ==============================================================================================
-- 3. TABLAS
-- ==============================================================================================

create table huesped (
   id_huesped      number primary key,
   nombre          varchar2(50)  not null,
   apellido1       varchar2(50)  not null,
   tipo_documento  varchar2(20)  not null
                   check ( tipo_documento in ( 'CEDULA', 'PASAPORTE', 'LICENCIA', 'OTRO' ) ),
   documento       varchar2(50)  not null,
   email           varchar2(100) unique not null,
   telefono        varchar2(20)  not null,
   constraint uq_huesped_documento unique ( tipo_documento, documento )
);

create table habitacion (
   id_habitacion  number primary key,
   tipo           varchar2(30) not null,
   numero         varchar2(10) unique not null,
   precio_noche   number(10,2) not null,
   capacidad      number(2)    not null,
   estado         varchar2(20) default 'DISPONIBLE'
                  check ( estado in ( 'DISPONIBLE', 'OCUPADA', 'LIMPIEZA', 'MANTENIMIENTO' ) )
);

create table room_service (
   id_service      number primary key,
   nombre_service  varchar2(100) not null,
   precio          number(10,2)  not null,
   description     varchar2(200)
);

create table empleado (
   id_employee  number primary key,
   nombre       varchar2(50) not null,
   apellido1    varchar2(50) not null,
   cargo        varchar2(50) not null,
   telefono     varchar2(20) not null
);

-- Cuentas de acceso a la aplicación (distintas de "huesped"/"empleado", que son datos
-- de negocio). Requerida por login.jsp a través de sp_comprobar_usuario / fn_obtener_rol_usuario.
create table usuario (
   username        varchar2(50) primary key,
   password_hash   varchar2(64) not null,
   rol             varchar2(20) not null
                   check ( rol in ( 'ADMIN', 'RECEPCION', 'LIMPIEZA' ) )
);

create table reservacion (
   id_reserva      number primary key,
   id_habitacion   number not null,
   id_huesped      number not null,
   fecha_inicio    date not null,
   fecha_fin       date not null,
   fecha_reserva   date default sysdate,
   fecha_checkout  date,
   estado          varchar2(20) default 'PENDIENTE'
                   check ( estado in ( 'PENDIENTE', 'ACTIVA', 'COMPLETADA',
                                        'CANCELADA', 'NO_SHOW', 'FINALIZADA' ) ),
   constraint fk_res_habitacion foreign key ( id_habitacion ) references habitacion ( id_habitacion ),
   constraint fk_res_huesped    foreign key ( id_huesped )    references huesped ( id_huesped )
);

create table pago (
   id_pago       number primary key,
   id_reserva    number not null,
   monto_total   number(10,2) not null,
   fecha_pago    date,
   metodo_pago   varchar2(30)
                 check ( metodo_pago in ( 'EFECTIVO', 'TARJETA', 'TRANSFERENCIA' ) ),
   estado        varchar2(20) default 'PENDIENTE'
                 check ( estado in ( 'PENDIENTE', 'PAGADO', 'CANCELADO', 'REEMBOLSADO', 'RETENIDO' ) ),
   tipo_pago     varchar2(20)
                 check ( tipo_pago in ( 'GARANTIA', 'FINAL', 'OTRO' ) ),
   constraint fk_pago_reservacion foreign key ( id_reserva ) references reservacion ( id_reserva )
);

create table consumo (
   id_servicio_prestado  number primary key,
   id_service            number not null,
   id_reserva            number not null,
   cantidad              number default 1 not null,
   fecha_servicio        date default sysdate,
   constraint fk_serv_service     foreign key ( id_service ) references room_service ( id_service ),
   constraint fk_serv_reservacion foreign key ( id_reserva ) references reservacion ( id_reserva )
);

create table atencion (
   id_servicio_prestado  number not null,
   id_employee           number not null,
   fecha_asignacion      date default sysdate,
   constraint pk_atencion primary key ( id_servicio_prestado, id_employee ),
   constraint fk_aten_serv_prestado foreign key ( id_servicio_prestado ) references consumo ( id_servicio_prestado ),
   constraint fk_aten_empleado      foreign key ( id_employee )          references empleado ( id_employee )
);

create table acompanante (
   id_acompanante  number primary key,
   id_reserva      number not null,
   nombre          varchar2(50) not null,
   apellido1       varchar2(50) not null,
   tipo_documento  varchar2(20) not null
                   check ( tipo_documento in ( 'CEDULA', 'PASAPORTE', 'LICENCIA', 'OTRO' ) ),
   documento       varchar2(50) not null,
   constraint uq_acomp_reserva_doc unique ( id_reserva, documento ),
   constraint fk_acomp_reserva foreign key ( id_reserva ) references reservacion ( id_reserva )
);

create table auditoria_pagos (
   id_auditoria    number primary key,
   id_pago         number,
   id_reserva      number,
   monto           number(10,2),
   usuario         varchar2(50),
   fecha_registro  timestamp default systimestamp
);

-- ==============================================================================================
-- 4. PROCEDIMIENTOS AUXILIARES DE INSERCIÓN (catálogos)
-- ==============================================================================================

create or replace procedure insertarhuesped (
   p_id number, p_nombre varchar2, p_apellido varchar2, p_email varchar2,
   p_tel varchar2, p_tipo_documento varchar2, p_documento varchar2
) as
begin
   insert into huesped ( id_huesped, nombre, apellido1, email, telefono, tipo_documento, documento )
   values ( p_id, p_nombre, p_apellido, p_email, p_tel, p_tipo_documento, p_documento );
end;
/

create or replace procedure insertarhabitacion (
   p_id number, p_tipo varchar2, p_num varchar2, p_precio number, p_cap number, p_estado varchar2
) as
begin
   insert into habitacion ( id_habitacion, tipo, numero, precio_noche, capacidad, estado )
   values ( p_id, p_tipo, p_num, p_precio, p_cap, p_estado );
end;
/

create or replace procedure insertarroomservice (
   p_id number, p_nombre varchar2, p_precio number, p_desc varchar2
) as
begin
   insert into room_service ( id_service, nombre_service, precio, description )
   values ( p_id, p_nombre, p_precio, p_desc );
end;
/

create or replace procedure insertarempleado (
   p_id number, p_nombre varchar2, p_apellido varchar2, p_cargo varchar2, p_tel varchar2
) as
begin
   insert into empleado ( id_employee, nombre, apellido1, cargo, telefono )
   values ( p_id, p_nombre, p_apellido, p_cargo, p_tel );
end;
/

-- ==============================================================================================
-- 5. AUTENTICACIÓN
-- ==============================================================================================
-- Requerida por login.jsp.

CREATE OR REPLACE FUNCTION fn_hash_password (
    p_password IN VARCHAR2
) RETURN VARCHAR2
IS
    v_hash RAW(20);
BEGIN
    v_hash := DBMS_CRYPTO.HASH(
        UTL_I18N.STRING_TO_RAW(p_password, 'AL32UTF8'),
        DBMS_CRYPTO.HASH_SH1
    );

    RETURN LOWER(RAWTOHEX(v_hash));
END;
/

-- Valida usuario/contraseña. login.jsp solo comprueba si esta llamada lanza una excepción,
-- por lo que no necesita devolver ningún valor.
create or replace procedure sp_comprobar_usuario (
   p_usuario   in usuario.username%type,
   p_password  in varchar2
) as
   v_dummy usuario.username%type;
begin
   select username
     into v_dummy
     from usuario
    where trim(username) = trim(p_usuario)
      and password_hash  = fn_hash_password(p_password);
exception
   when no_data_found then
      raise_application_error(-20017, 'Usuario o contraseña incorrectos.');
end;
/

create or replace function fn_obtener_rol_usuario (
   p_usuario   in usuario.username%type,
   p_password  in varchar2
) return varchar2 as
   v_rol usuario.rol%type;
begin
   select rol
     into v_rol
     from usuario
    where username      = p_usuario
      and password_hash = fn_hash_password(p_password);
   return v_rol;
exception
   when no_data_found then
      raise_application_error(-20018, 'No se encontró el rol para este usuario.');
end;
/

-- ==============================================================================================
-- 6. FUNCIONES DE CÁLCULO
-- ==============================================================================================

create or replace function fn_habitacion_disponible (
   p_id_habitacion  in number,
   p_fecha_inicio   in date,
   p_fecha_fin      in date
) return boolean is
   v_coincidencias number := 0;
begin
   if p_fecha_inicio >= p_fecha_fin then
      return false;
   end if;
   select count(*)
     into v_coincidencias
     from reservacion
    where id_habitacion = p_id_habitacion
      and estado in ( 'PENDIENTE', 'ACTIVA' )
      and ( p_fecha_inicio < fecha_fin and p_fecha_fin > fecha_inicio );
   return case when v_coincidencias > 0 then false else true end;
end;
/

create or replace function fn_calcular_garantia (
   p_id_habitacion  in number,
   p_fecha_inicio   in date,
   p_fecha_fin      in date
) return number is
   v_precio habitacion.precio_noche%type;
begin
   select precio_noche into v_precio from habitacion where id_habitacion = p_id_habitacion;
   return ( v_precio * ( trunc(p_fecha_fin) - trunc(p_fecha_inicio) ) ) * 0.3;
end;
/

create or replace function fn_calcular_total_servicios (
   p_id_reserva in number
) return number is
   v_total number(10,2) := 0;
begin
   select sum(c.cantidad * rs.precio)
     into v_total
     from consumo c
     join room_service rs on c.id_service = rs.id_service
    where c.id_reserva = p_id_reserva;
   return nvl(v_total, 0);
end;
/

create or replace function fn_calcular_costo_hospedaje (
   p_id_reserva in number
) return number is
   v_total number(10,2) := 0;
begin
   -- Usa la fecha real de checkout cuando ya existe; si la estadía sigue en curso,
   -- usa la fecha de fin planificada.
   select ( nvl(r.fecha_checkout, r.fecha_fin) - r.fecha_inicio ) * h.precio_noche
     into v_total
     from reservacion r
     join habitacion h on r.id_habitacion = h.id_habitacion
    where r.id_reserva = p_id_reserva;
   return nvl(v_total, 0);
exception
   when no_data_found then
      return 0;
end;
/

create or replace function fn_saldo_pendiente (
   p_id_reserva in number
) return number is
   v_total_pagado number(10,2) := 0;
begin
   select sum(monto_total)
     into v_total_pagado
     from pago
    where id_reserva = p_id_reserva
      and estado     = 'PAGADO';
   return ( fn_calcular_costo_hospedaje(p_id_reserva) + fn_calcular_total_servicios(p_id_reserva) )
          - nvl(v_total_pagado, 0);
end;
/

create or replace function fn_calcular_total_factura (
   p_id_habitacion  in number,
   p_fecha_inicio   in date,
   p_fecha_fin      in date,
   p_id_reserva     in number
) return number is
   v_precio      habitacion.precio_noche%type;
   v_costo_real  number;
   v_garantia    number;
   v_resultado   number;
begin
   select precio_noche into v_precio from habitacion where id_habitacion = p_id_habitacion;
   v_costo_real := v_precio * ( trunc(p_fecha_fin) - trunc(p_fecha_inicio) );

   select nvl(sum(monto_total), 0)
     into v_garantia
     from pago
    where id_reserva = p_id_reserva
      and tipo_pago  = 'GARANTIA'
      and estado     = 'PAGADO';

   v_resultado := v_costo_real - v_garantia + fn_calcular_total_servicios(p_id_reserva);

   if v_resultado < 0 then
      dbms_output.put_line('Aviso: la garantía pagada supera el costo real. Reembolsar $' ||
                            abs(v_resultado) || ' al huésped.');
      return 0;
   end if;

   return v_resultado;
end;
/

-- ==============================================================================================
-- 7. PROCEDIMIENTOS DE NEGOCIO
-- ==============================================================================================

-- Usado por habitaciones.jsp para el cambio manual de estado. La validación de p_estado se hace 
-- aquí explícitamente para dar un mensaje claro en vez de dejar que falle el CHECK constraint
-- de la tabla con un error genérico de Oracle.

create or replace procedure sp_cambiar_estado_habitacion (
   p_numero   in habitacion.numero%type,
   p_estado   in habitacion.estado%type,
   p_usuario  in varchar2
) as
   v_rol usuario.rol%type;
begin
   begin
      select rol into v_rol from usuario where username = p_usuario;
      if v_rol not in ( 'ADMIN', 'RECEPCION' ) then
         raise_application_error(-20020, 'Usuario no autorizado para cambiar el estado de una habitación.');
      end if;
   exception
      when no_data_found then
         raise_application_error(-20020, 'Usuario no encontrado.');
   end;

   if p_estado not in ( 'DISPONIBLE', 'OCUPADA', 'LIMPIEZA', 'MANTENIMIENTO' ) then
      raise_application_error(-20035, 'Estado de habitación inválido: ' || p_estado || '.');
   end if;

   update habitacion
      set estado = p_estado
    where numero = p_numero;

   if sql%rowcount = 0 then
      raise_application_error(-20034, 'No se encontró ninguna habitación con el número ' || p_numero || '.');
   end if;
end;
/

-- Usado por habitaciones.jsp para listar/filtrar por estado. 
create or replace procedure sp_listar_habitaciones (
   p_estado    in habitacion.estado%type,
   p_busqueda  in varchar2,
   p_cursor    out sys_refcursor
) as
begin
   open p_cursor for
      select id_habitacion, tipo, numero, precio_noche, capacidad, estado
        from habitacion
       where (p_estado   is null or estado = p_estado)
         and (p_busqueda is null or numero like '%' || p_busqueda || '%')
       order by numero;
end;
/

-- reservas.jsp llama a este procedimiento en cada reserva nueva y luego busca
-- su id_huesped por documento.
create or replace procedure sp_registrar_huesped (
   p_nombre          in varchar2,
   p_apellido        in varchar2,
   p_email           in varchar2,
   p_telefono        in varchar2,
   p_tipo_documento  in varchar2,
   p_documento       in varchar2
) as
   v_existe number;
begin
   select count(*)
     into v_existe
     from huesped
    where tipo_documento = p_tipo_documento
      and documento      = p_documento;

   if v_existe = 0 then
      insert into huesped ( id_huesped, nombre, apellido1, email, telefono, tipo_documento, documento )
      values ( seq_huesped.nextval, p_nombre, p_apellido, p_email, p_telefono, p_tipo_documento, p_documento );
   end if;
end;
/

-- Usado por huespedes.jsp al editar.
create or replace procedure sp_modificar_huesped (
   p_id_huesped  in number,
   p_nombre      in varchar2,
   p_apellido    in varchar2,
   p_email       in varchar2,
   p_telefono    in varchar2
) as
begin
   update huesped
      set nombre     = p_nombre,
          apellido1  = p_apellido,
          email      = p_email,
          telefono   = p_telefono
    where id_huesped = p_id_huesped;

   if sql%rowcount = 0 then
      raise_application_error(-20004, 'No se encontró el huésped indicado.');
   end if;
exception
   when dup_val_on_index then
      raise_application_error(-20037, 'Ya existe otro huésped registrado con ese correo electrónico.');
end;
/

-- Usado por huespedes.jsp al eliminar. 
create or replace procedure sp_eliminar_huesped (
   p_id_huesped in number
) as
   e_tiene_reservas exception;
   pragma exception_init(e_tiene_reservas, -2292);
begin
   delete from huesped where id_huesped = p_id_huesped;
   if sql%rowcount = 0 then
      raise_application_error(-20004, 'No se encontró el huésped indicado.');
   end if;
exception
   when e_tiene_reservas then
      raise_application_error(-20036, 'No se puede eliminar este huésped porque tiene reservas asociadas. Cancele o elimine sus reservas primero.');
end;
/

-- Usado por huespedes.jsp para la barra de búsqueda.
create or replace procedure sp_buscar_huespedes (
   p_busqueda in varchar2,
   p_cursor   out sys_refcursor
) as
begin
   open p_cursor for
      select id_huesped, nombre, apellido1, email, telefono
        from huesped
       where p_busqueda is null
          or lower(nombre)    like lower('%' || p_busqueda || '%')
          or lower(apellido1) like lower('%' || p_busqueda || '%')
       order by id_huesped desc;
end;
/

create or replace procedure sp_registrar_reserva (
   p_id_habitacion  in number,
   p_id_huesped     in number,
   p_fecha_inicio   in date,
   p_fecha_fin      in date
) is
   v_id_reserva  number;
   v_garantia    number;
begin
   if p_fecha_inicio >= p_fecha_fin then
      raise_application_error(-20002, 'La fecha de salida debe ser posterior a la fecha de entrada.');
   end if;

   if not fn_habitacion_disponible(p_id_habitacion, p_fecha_inicio, p_fecha_fin) then
      raise_application_error(-20012, 'Habitación no disponible para las fechas indicadas.');
   end if;

   v_id_reserva := seq_reserva.nextval;

   insert into reservacion ( id_reserva, id_habitacion, id_huesped, fecha_inicio, fecha_fin, estado )
   values ( v_id_reserva, p_id_habitacion, p_id_huesped, p_fecha_inicio, p_fecha_fin, 'PENDIENTE' );

   v_garantia := fn_calcular_garantia(p_id_habitacion, p_fecha_inicio, p_fecha_fin);

   insert into pago ( id_pago, id_reserva, monto_total, estado, tipo_pago )
   values ( seq_pago.nextval, v_id_reserva, v_garantia, 'PENDIENTE', 'GARANTIA' );
end;
/

-- Usado por reservas.jsp para la barra de búsqueda (por huésped, habitación o ID de
-- reserva). Reemplaza el SELECT sin filtro que traía toda la tabla siempre.
create or replace procedure sp_buscar_reservas (
   p_busqueda  in varchar2,
   p_cursor    out sys_refcursor
) as
begin
   open p_cursor for
      select r.*, hu.nombre, ha.numero, ha.capacidad
        from reservacion r
        join huesped hu    on r.id_huesped    = hu.id_huesped
        join habitacion ha on r.id_habitacion = ha.id_habitacion
       where p_busqueda is null
          or to_char(r.id_reserva) = p_busqueda
          or ha.numero               = p_busqueda
          or lower(hu.nombre)    like lower('%' || p_busqueda || '%')
          or lower(hu.apellido1) like lower('%' || p_busqueda || '%')
       order by r.id_reserva desc;
end;
/

create or replace procedure sp_registrar_acompanante (
   p_id_reserva      in number,
   p_nombre          in varchar2,
   p_apellido1       in varchar2,
   p_tipo_documento  in varchar2,
   p_documento       in varchar2
) is
   v_estado                 reservacion.estado%type;
   v_capacidad              habitacion.capacidad%type;
   v_acompanantes_actuales  number;
begin
   select r.estado, h.capacidad
     into v_estado, v_capacidad
     from reservacion r
     join habitacion h on r.id_habitacion = h.id_habitacion
    where r.id_reserva = p_id_reserva;

   if v_estado not in ( 'PENDIENTE', 'ACTIVA' ) then
      raise_application_error(-20029, 'No se pueden registrar acompañantes a una reserva en estado ' || v_estado || '.');
   end if;

   select count(*) into v_acompanantes_actuales from acompanante where id_reserva = p_id_reserva;

   if ( 1 + v_acompanantes_actuales ) >= v_capacidad then
      raise_application_error(-20031, 'La habitación tiene capacidad máxima para ' || v_capacidad || ' persona(s).');
   end if;

   insert into acompanante ( id_acompanante, id_reserva, nombre, apellido1, tipo_documento, documento )
   values ( seq_acompanante.nextval, p_id_reserva, p_nombre, p_apellido1, p_tipo_documento, p_documento );
exception
   when no_data_found then
      raise_application_error(-20004, 'Reserva no encontrada.');
   when dup_val_on_index then
      raise_application_error(-20030, 'Este documento ya está registrado como acompañante en esta reserva.');
end;
/

-- Usado por reservas.jsp para el botón "Eliminar" de la lista de acompañantes.
create or replace procedure sp_eliminar_acompanante (
   p_id_acompanante  in number,
   p_id_reserva      in number
) as
   v_estado reservacion.estado%type;
begin
   select estado into v_estado from reservacion where id_reserva = p_id_reserva;
   if v_estado not in ( 'PENDIENTE', 'ACTIVA' ) then
      raise_application_error(-20029, 'No se pueden modificar los acompañantes de una reserva en estado ' || v_estado || '.');
   end if;

   delete from acompanante
    where id_acompanante = p_id_acompanante
      and id_reserva     = p_id_reserva;

   if sql%rowcount = 0 then
      raise_application_error(-20038, 'No se encontró ese acompañante en la reserva indicada.');
   end if;
exception
   when no_data_found then
      raise_application_error(-20004, 'Reserva no encontrada.');
end;
/

create or replace procedure sp_cancelar_reserva (
   p_id_reserva  in number,
   p_id_huesped  in number
) is
   v_estado        reservacion.estado%type;
   v_fecha_inicio  date;
begin
   select estado, fecha_inicio
     into v_estado, v_fecha_inicio
     from reservacion
    where id_reserva = p_id_reserva
      and id_huesped = p_id_huesped;

   if v_estado <> 'PENDIENTE' then
      raise_application_error(-20016, 'Solo se pueden cancelar reservas en estado PENDIENTE.');
   end if;

   update reservacion set estado = 'CANCELADA' where id_reserva = p_id_reserva;

   if ( trunc(v_fecha_inicio) - trunc(sysdate) ) > 1 then
      -- Cancelación con anticipación: la garantía se devuelve (o se cancela si no se había pagado)
      update pago
         set estado = case when estado = 'PAGADO' then 'REEMBOLSADO' else 'CANCELADO' end
       where id_reserva = p_id_reserva
         and estado in ( 'PENDIENTE', 'RETENIDO', 'PAGADO' );
   else
      -- Cancelación de último momento: la garantía se retiene
      update pago set estado = 'RETENIDO'  where id_reserva = p_id_reserva and tipo_pago = 'GARANTIA';
      update pago set estado = 'CANCELADO' where id_reserva = p_id_reserva and tipo_pago <> 'GARANTIA' and estado = 'PENDIENTE';
   end if;
exception
   when no_data_found then
      raise_application_error(-20004, 'Reserva no encontrada o no pertenece a este huésped.');
end;
/

create or replace procedure sp_no_show (
   p_id_reserva in number
) as
   v_estado reservacion.estado%type;
begin
   select estado into v_estado from reservacion where id_reserva = p_id_reserva;
   if v_estado <> 'PENDIENTE' then
      raise_application_error(-20008, 'La reserva no está en estado PENDIENTE.');
   end if;
   update reservacion set estado = 'NO_SHOW' where id_reserva = p_id_reserva;
   update pago set estado = 'RETENIDO' where id_reserva = p_id_reserva and tipo_pago = 'GARANTIA';
exception
   when no_data_found then
      raise_application_error(-20004, 'Reserva no encontrada.');
end;
/

create or replace procedure sp_pagar_garantia (
   p_id_reserva   in number,
   p_metodo_pago  in varchar2
) as
begin
   update pago
      set estado      = 'PAGADO',
          fecha_pago  = sysdate,
          metodo_pago = p_metodo_pago
    where id_reserva = p_id_reserva
      and tipo_pago  = 'GARANTIA'
      and estado     = 'PENDIENTE';
   if sql%rowcount = 0 then
      raise_application_error(-20015, 'No se encontró una garantía PENDIENTE para esta reserva.');
   end if;
end;
/

-- No es invocado directamente por ninguna página JSP (reservas.jsp activa la reserva con un
-- UPDATE directo, ver trg_reserva_ocupar_habitacion más abajo), pero se conserva como la vía
-- "segura" de check-in porque valida la garantía pagada y el estado real de la habitación
-- — ideal si en el futuro se quiere invocar desde la interfaz en lugar del UPDATE directo.
create or replace procedure sp_check_in (
   p_id_huesped     in number,
   p_id_habitacion  in number,
   p_id_reserva     in number,
   p_fecha_llegada  in date,
   p_usuario        in varchar2
) as
   v_pagada        number;
   v_fecha_inicio  date;
   v_estado_hab    habitacion.estado%type;
   v_rol           usuario.rol%type;
begin
   begin
      select rol into v_rol from usuario where username = p_usuario;
      if v_rol not in ( 'ADMIN', 'RECEPCION' ) then
         raise_application_error(-20020, 'Usuario no autorizado para realizar Check-in.');
      end if;
   exception
      when no_data_found then
         raise_application_error(-20020, 'Usuario no encontrado.');
   end;

   select estado into v_estado_hab from habitacion where id_habitacion = p_id_habitacion;
   if v_estado_hab <> 'DISPONIBLE' then
      raise_application_error(-20019, 'La habitación no está DISPONIBLE (estado actual: ' || v_estado_hab || ').');
   end if;

   select count(*)
     into v_pagada
     from pago
    where id_reserva = p_id_reserva
      and tipo_pago  = 'GARANTIA'
      and estado     = 'PAGADO';
   if v_pagada = 0 then
      raise_application_error(-20009, 'No se ha pagado la garantía para esta reserva.');
   end if;

   update reservacion
      set estado = 'ACTIVA'
    where id_reserva  = p_id_reserva
      and id_huesped  = p_id_huesped
      and estado      = 'PENDIENTE'
      and trunc(fecha_inicio) = trunc(p_fecha_llegada);

   if sql%rowcount = 0 then
      select fecha_inicio into v_fecha_inicio from reservacion where id_reserva = p_id_reserva;
      if trunc(p_fecha_llegada) < trunc(v_fecha_inicio) then
         raise_application_error(-20024, 'Check-in anticipado: la fecha programada es ' ||
                                  to_char(v_fecha_inicio, 'DD/MM/YYYY') || '.');
      elsif trunc(p_fecha_llegada) > trunc(v_fecha_inicio) then
         sp_no_show(p_id_reserva);
         dbms_output.put_line('sp_check_in: llegada tardía. Reserva enviada a NO_SHOW.');
      else
         raise_application_error(-20011, 'No se pudo activar la reserva. Verifique los datos del huésped.');
      end if;
   end if;
   -- La actualización de habitacion.estado a 'OCUPADA' la realiza trg_reserva_ocupar_habitacion.
exception
   when no_data_found then
      raise_application_error(-20004, 'Reserva o habitación no encontrada.');
   when others then
      raise;
end;
/

-- reservas.jsp invoca este procedimiento con 5 argumentos: (huesped, habitacion, reserva,
-- SYSDATE, usuario). El parámetro p_usuario se usa para RBAC y quedará también en
-- auditoria_pagos a través de trg_auditoria_pagos.
create or replace procedure sp_check_out (
   p_id_huesped     in number,
   p_id_habitacion  in number,
   p_id_reserva     in number,
   p_fecha_salida   in date,
   p_usuario        in varchar2
) as
   v_fecha_inicio       date;
   v_fecha_fin          date;
   v_fecha_salida_real  date;
   v_totalfactura       pago.monto_total%type;
   v_rol                usuario.rol%type;
begin
   begin
      select rol into v_rol from usuario where username = p_usuario;
      if v_rol not in ( 'ADMIN', 'RECEPCION' ) then
         raise_application_error(-20020, 'Usuario no autorizado para realizar Check-out.');
      end if;
   exception
      when no_data_found then
         raise_application_error(-20020, 'Usuario no encontrado.');
   end;

   select fecha_inicio, fecha_fin
     into v_fecha_inicio, v_fecha_fin
     from reservacion
    where id_reserva = p_id_reserva
      and id_huesped = p_id_huesped
      and estado     = 'ACTIVA';

   if trunc(p_fecha_salida) > trunc(v_fecha_fin) then
      -- Salida tardía: se retiene la garantía como penalización
      update pago set estado = 'RETENIDO' where id_reserva = p_id_reserva and tipo_pago = 'GARANTIA';
   end if;

   -- Solo se cobran las noches realmente usadas (no se cobra de más si salió tarde)
   v_fecha_salida_real := least(trunc(p_fecha_salida), trunc(v_fecha_fin));
   if v_fecha_salida_real <= trunc(v_fecha_inicio) then
      v_fecha_salida_real := trunc(v_fecha_inicio) + 1;
   end if;

   update reservacion
      set estado         = 'FINALIZADA',
          fecha_checkout  = v_fecha_salida_real
    where id_reserva = p_id_reserva
      and estado     = 'ACTIVA';

   if sql%rowcount = 0 then
      raise_application_error(-20014, 'Error de concurrencia: la reserva cambió de estado inesperadamente.');
   end if;

   update habitacion
      set estado = 'LIMPIEZA'
    where id_habitacion = p_id_habitacion
      and estado        = 'OCUPADA';

   if sql%rowcount = 0 then
      raise_application_error(-20027, 'Integridad: la habitación no pudo enviarse a limpieza.');
   end if;

   v_totalfactura := fn_calcular_total_factura(p_id_habitacion, v_fecha_inicio, v_fecha_salida_real, p_id_reserva);

   insert into pago ( id_pago, id_reserva, monto_total, estado, tipo_pago )
   values ( seq_pago.nextval, p_id_reserva, v_totalfactura, 'PENDIENTE', 'FINAL' );
exception
   when no_data_found then
      raise_application_error(-20013, 'Reserva ACTIVA no encontrada para este huésped.');
   when others then
      raise;
end;
/

create or replace procedure sp_terminar_limpieza (
   p_id_habitacion in number
) as
begin
   update habitacion
      set estado = 'DISPONIBLE'
    where id_habitacion = p_id_habitacion
      and estado        = 'LIMPIEZA';
   if sql%rowcount = 0 then
      raise_application_error(-20028, 'La habitación no está en estado de LIMPIEZA.');
   end if;
end;
/

-- Usado por roomservice.jsp para resolver la reserva ACTIVA de una habitación a partir de
-- su número. La recepcionista identifica al huésped por número de habitación, no por ID de
-- reserva, así que el formulario de pedidos pide el número de habitación y este helper
-- traduce eso al id_reserva que necesita sp_registrar_servicio.
create or replace function fn_reserva_activa (
   p_numero_habitacion in habitacion.numero%type
) return number is
   v_id_reserva number;
begin
   select r.id_reserva
     into v_id_reserva
     from reservacion r
     join habitacion h on r.id_habitacion = h.id_habitacion
    where h.numero  = p_numero_habitacion
      and r.estado  = 'ACTIVA';
   return v_id_reserva;
exception
   when no_data_found then
      raise_application_error(-20039, 'No hay ninguna reserva activa en la habitación ' || p_numero_habitacion || '.');
   when too_many_rows then
      raise_application_error(-20040, 'Se encontró más de una reserva activa en la habitación ' || p_numero_habitacion || '. Contacte a soporte.');
end;
/

-- Invocado por roomservice.jsp (junto con fn_reserva_activa, arriba) para
-- registrar cada pedido de Room Service: valida que la reserva esté ACTIVA y deja
-- constancia de qué empleado atendió el pedido.
create or replace procedure sp_registrar_servicio (
   p_id_servicio  in number,
   p_id_reserva   in number,
   p_cantidad     in number,
   p_id_employee  in number
) is
   v_id_prestado  number;
   v_estado       reservacion.estado%type;
begin
   select estado into v_estado from reservacion where id_reserva = p_id_reserva;
   if v_estado <> 'ACTIVA' then
      raise_application_error(-20021, 'No se pueden registrar consumos a una reserva en estado ' || v_estado || '.');
   end if;

   v_id_prestado := seq_servicio_prestado.nextval;

   insert into consumo ( id_servicio_prestado, id_service, id_reserva, cantidad )
   values ( v_id_prestado, p_id_servicio, p_id_reserva, p_cantidad );

   insert into atencion ( id_servicio_prestado, id_employee )
   values ( v_id_prestado, p_id_employee );
exception
   when no_data_found then
      raise_application_error(-20004, 'Reserva no encontrada.');
end;
/

-- Usado por roomservice.jsp para la barra de búsqueda del historial de consumos (por
-- habitación, ID de reserva o nombre del servicio).
create or replace procedure sp_buscar_consumos (
   p_busqueda  in varchar2,
   p_cursor    out sys_refcursor
) as
begin
   open p_cursor for
      select c.id_servicio_prestado, c.id_reserva, c.cantidad, c.fecha_servicio,
             rs.id_service, rs.nombre_service, rs.precio, (c.cantidad * rs.precio) as subtotal,
             e.nombre as emp_nombre, e.apellido1 as emp_apellido,
             h.numero as numero_habitacion
        from consumo c
        join reservacion r    on c.id_reserva = r.id_reserva
        join habitacion h     on r.id_habitacion = h.id_habitacion
        join room_service rs  on c.id_service = rs.id_service
        left join atencion a  on c.id_servicio_prestado = a.id_servicio_prestado
        left join empleado e  on a.id_employee = e.id_employee
       where p_busqueda is null
          or h.numero              = p_busqueda
          or to_char(c.id_reserva) = p_busqueda
          or lower(rs.nombre_service) like lower('%' || p_busqueda || '%')
       order by c.fecha_servicio desc;
end;
/

-- pagos.jsp invoca este procedimiento con 4 argumentos, el último siendo el usuario logueado.
create or replace procedure sp_registrar_pago (
   p_id_reserva   in number,
   p_monto        in number,
   p_metodo_pago  in varchar2,
   p_usuario      in varchar2
) is
   v_saldo_pendiente  number(10,2);
   v_estado_res       reservacion.estado%type;
   v_rol              usuario.rol%type;
begin
   begin
      select rol into v_rol from usuario where username = p_usuario;
      if v_rol not in ( 'ADMIN', 'RECEPCION' ) then
         raise_application_error(-20020, 'Usuario no autorizado para registrar pagos.');
      end if;
   exception
      when no_data_found then
         raise_application_error(-20020, 'Usuario no encontrado.');
   end;

   select estado into v_estado_res from reservacion where id_reserva = p_id_reserva;
   if v_estado_res not in ( 'FINALIZADA', 'COMPLETADA' ) then
      raise_application_error(-20026, 'La reserva aún no ha realizado check-out.');
   end if;

   v_saldo_pendiente := fn_saldo_pendiente(p_id_reserva);
   if v_saldo_pendiente <= 0 then
      raise_application_error(-20025, 'La deuda de la reserva ya está completamente saldada.');
   end if;
   if p_monto < v_saldo_pendiente then
      raise_application_error(-20032, 'No se permiten pagos parciales. El monto provisto ($' || p_monto ||
                               ') es menor al saldo pendiente ($' || v_saldo_pendiente || ').');
   end if;
   if p_metodo_pago not in ( 'EFECTIVO', 'TARJETA', 'TRANSFERENCIA' ) then
      raise_application_error(-20033, 'Método de pago inválido.');
   end if;

   update pago
      set monto_total  = p_monto,
          fecha_pago   = sysdate,
          metodo_pago  = p_metodo_pago,
          estado       = 'PAGADO'
    where id_reserva = p_id_reserva
      and tipo_pago  = 'FINAL'
      and estado     = 'PENDIENTE';

   if sql%rowcount = 0 then
      insert into pago ( id_pago, id_reserva, monto_total, fecha_pago, metodo_pago, estado, tipo_pago )
      values ( seq_pago.nextval, p_id_reserva, p_monto, sysdate, p_metodo_pago, 'PAGADO', 'FINAL' );
   end if;

   update reservacion set estado = 'COMPLETADA' where id_reserva = p_id_reserva;
exception
   when no_data_found then
      raise_application_error(-20004, 'Reserva no encontrada.');
   when others then
      raise;
end;
/

-- Usado por pagos.jsp para listar/filtrar por estado. 
create or replace procedure sp_listar_pagos (
   p_estado    in pago.estado%type,
   p_busqueda  in varchar2,
   p_cursor    out sys_refcursor
) as
begin
   open p_cursor for
      select p.id_pago, p.id_reserva, p.monto_total, p.fecha_pago, p.metodo_pago,
             p.estado, p.tipo_pago, r.id_huesped, r.id_habitacion,
             hu.nombre, hu.apellido1, ha.numero, ha.precio_noche
        from pago p
        join reservacion r  on p.id_reserva    = r.id_reserva
        join huesped hu     on r.id_huesped    = hu.id_huesped
        join habitacion ha  on r.id_habitacion = ha.id_habitacion
       where (p_estado   is null or p.estado = p_estado)
         and (p_busqueda is null
              or to_char(p.id_reserva) = p_busqueda
              or ha.numero              = p_busqueda
              or lower(hu.nombre)    like lower('%' || p_busqueda || '%')
              or lower(hu.apellido1) like lower('%' || p_busqueda || '%'))
       order by p.id_pago desc;
end;
/

-- ==============================================================================================
-- 8. TRIGGERS
-- ==============================================================================================

create or replace trigger trg_validar_fechas
   before insert or update on reservacion
   for each row
begin
   if :new.fecha_fin <= :new.fecha_inicio then
      raise_application_error(-20100, 'La fecha de fin debe ser posterior a la fecha de inicio.');
   end if;
end;
/

create or replace trigger trg_auditoria_pagos
   after insert or update on pago
   for each row
begin
   insert into auditoria_pagos ( id_auditoria, id_pago, id_reserva, monto, usuario, fecha_registro )
   values ( seq_auditoria_pagos.nextval, :new.id_pago, :new.id_reserva, :new.monto_total, user, systimestamp );
end;
/

-- Sincroniza habitacion.estado cuando una reserva pasa a ACTIVA. Es imprescindible porque
-- reservas.jsp activa el check-in con "UPDATE reservacion SET estado='ACTIVA'" directo,
-- sin pasar por sp_check_in — sin este trigger la habitación nunca quedaría OCUPADA por
-- esa vía.
create or replace trigger trg_reserva_ocupar_habitacion
   after insert or update on reservacion
   for each row
begin
   if :new.estado = 'ACTIVA' and trunc(:new.fecha_inicio) <= trunc(sysdate) then
      update habitacion
         set estado = 'OCUPADA'
       where id_habitacion = :new.id_habitacion;
   end if;
end;
/

-- ==============================================================================================
-- 9. VISTAS
-- ==============================================================================================

create or replace view vw_estado_habitaciones as
   select id_habitacion as "Código", tipo as "Tipo", numero as "Número",
          precio_noche as "Precio", capacidad as "Capacidad", estado as "Estado"
     from habitacion;

create or replace view vista_reservas_activas as
   select r.id_reserva, h.numero as numero_habitacion, h.tipo as tipo_habitacion,
          hu.nombre || ' ' || hu.apellido1 as huesped, hu.email,
          r.fecha_inicio, r.fecha_fin, r.fecha_reserva, r.estado,
          fn_calcular_total_servicios(r.id_reserva) as total_consumos
     from reservacion r
     join habitacion h  on r.id_habitacion = h.id_habitacion
     join huesped hu    on r.id_huesped    = hu.id_huesped
    where r.estado in ( 'PENDIENTE', 'ACTIVA' );

create or replace view vista_disponibilidad as
   select id_habitacion as "Código", tipo as "Tipo", numero as "Número",
          precio_noche as "Precio por Noche", capacidad as "Capacidad", estado as "Estado"
     from habitacion
    where estado = 'DISPONIBLE';

create or replace view vista_historial_huespedes as
   select hu.id_huesped, hu.nombre || ' ' || hu.apellido1 as huesped, hu.email, hu.telefono,
          r.id_reserva, h.numero as numero_habitacion, r.fecha_inicio, r.fecha_fin,
          r.estado as estado_reserva,
          nvl( ( select sum(p.monto_total) from pago p
                  where p.id_reserva = r.id_reserva and p.estado = 'PAGADO' ), 0 ) as total_pagado
     from huesped hu
     join reservacion r on hu.id_huesped   = r.id_huesped
     join habitacion h  on r.id_habitacion = h.id_habitacion;

create or replace view vw_reporte_ocupacion as
   select h.numero as numero_habitacion, h.tipo, h.precio_noche,
          r.id_reserva, hu.nombre, hu.apellido1, r.fecha_fin as check_out
     from habitacion h
     join reservacion r on h.id_habitacion = r.id_habitacion
     join huesped hu    on r.id_huesped    = hu.id_huesped
    where h.estado = 'OCUPADA' and r.estado = 'ACTIVA';

create or replace view vw_reporte_ingresos_servicios as
   select rs.nombre_service,
          sum(c.cantidad) as total_unidades,
          sum(c.cantidad * rs.precio) as total_ingreso
     from consumo c
     join room_service rs on c.id_service = rs.id_service
    group by rs.nombre_service;

-- Huéspedes esperados hoy y si ya pagaron la garantía (apoyo a Recepción)
create or replace view vw_llegadas_hoy as
   select r.id_reserva,
          hu.nombre || ' ' || hu.apellido1 as huesped_esperado,
          hu.telefono,
          h.numero as habitacion,
          h.tipo as tipo_habitacion,
          p.estado as estado_garantia
     from reservacion r
     join huesped hu    on r.id_huesped    = hu.id_huesped
     join habitacion h  on r.id_habitacion = h.id_habitacion
     left join pago p   on r.id_reserva = p.id_reserva and p.tipo_pago = 'GARANTIA'
    where r.estado = 'PENDIENTE'
      and trunc(r.fecha_inicio) = trunc(sysdate);

-- Saldo pendiente de huéspedes activos o recién finalizados (apoyo a Finanzas)
create or replace view vw_cuentas_por_cobrar as
   select r.id_reserva,
          hu.nombre || ' ' || hu.apellido1 as huesped,
          h.numero as habitacion,
          r.estado as estado_reserva,
          ( fn_calcular_costo_hospedaje(r.id_reserva) + fn_calcular_total_servicios(r.id_reserva) ) as cargos_totales,
          fn_saldo_pendiente(r.id_reserva) as saldo_pendiente
     from reservacion r
     join huesped hu    on r.id_huesped    = hu.id_huesped
     join habitacion h  on r.id_habitacion = h.id_habitacion
    where r.estado in ( 'ACTIVA', 'FINALIZADA' )
      and fn_saldo_pendiente(r.id_reserva) > 0;

-- Bitácora de Room Service: qué se pidió y qué empleado lo atendió
create or replace view vw_detalle_consumos as
   select r.id_reserva,
          h.numero as habitacion,
          hu.nombre || ' ' || hu.apellido1 as huesped,
          rs.nombre_service as servicio,
          c.cantidad,
          rs.precio as precio_unitario,
          ( c.cantidad * rs.precio ) as subtotal,
          c.fecha_servicio,
          e.nombre || ' ' || e.apellido1 as atendido_por
     from consumo c
     join reservacion r  on c.id_reserva     = r.id_reserva
     join habitacion h   on r.id_habitacion  = h.id_habitacion
     join huesped hu     on r.id_huesped     = hu.id_huesped
     join room_service rs on c.id_service    = rs.id_service
     left join atencion a on c.id_servicio_prestado = a.id_servicio_prestado
     left join empleado e on a.id_employee   = e.id_employee
    order by c.fecha_servicio desc;

-- ==============================================================================================
-- 10. PROCEDIMIENTOS DE REPORTES (usados por reportes.jsp vía SYS_REFCURSOR)
-- ==============================================================================================
-- reportes.jsp registra el parámetro 1 como oracle.jdbc.OracleTypes.CURSOR, por lo que ambos
-- procedimientos deben exponer un OUT SYS_REFCURSOR — reutilizan las vistas de la sección 9
-- para no duplicar las consultas.

create or replace procedure sp_reporte_ocupacion (
   p_cursor out sys_refcursor
) is
begin
   open p_cursor for
      select numero_habitacion as habitacion, tipo, precio_noche, nombre, apellido1, check_out
        from vw_reporte_ocupacion;
end;
/

create or replace procedure sp_reporte_ingresos_servicios (
   p_cursor out sys_refcursor
) is
begin
   open p_cursor for
      select nombre_service, total_unidades, total_ingreso
        from vw_reporte_ingresos_servicios
       order by total_ingreso desc;
end;
/

-- ==============================================================================================
-- 11. CARGA DE DATOS DE PRUEBA Y SIMULACIÓN
-- ==============================================================================================

declare
   v_res_id     number;
   v_saldo      number(10,2);
   v_cursor     sys_refcursor;
   v_habitacion varchar2(10);
   v_tipo       varchar2(50);
   v_precio     number;
   v_nombre     varchar2(100);
   v_apellido   varchar2(100);
   v_fecha      date;
   v_servicio   varchar2(100);
   v_unidades   number;
   v_ingreso    number;
begin
   dbms_output.put_line('================================================================');
   dbms_output.put_line('  CARGANDO DATOS MAESTROS');
   dbms_output.put_line('================================================================');

   -- Huéspedes (ficticios)
   insertarhuesped(1, 'Carlos', 'Mendoza', 'carlos.mendoza@example.com', '6000-1001', 'CEDULA', '8-100-0001');
   insertarhuesped(2, 'Sofia', 'Ramirez', 'sofia.ramirez@example.com', '6000-1002', 'CEDULA', '8-100-0002');
   insertarhuesped(3, 'Daniel', 'Castillo', 'daniel.castillo@example.com', '6000-1003', 'PASAPORTE', 'PA-500001');
   insertarhuesped(4, 'Valeria', 'Torres', 'valeria.torres@example.com', '6000-1004', 'CEDULA', '8-100-0004');
   insertarhuesped(5, 'Miguel', 'Herrera', 'miguel.herrera@example.com', '6000-1005', 'PASAPORTE', 'PA-500002');
   insertarhuesped(6, 'Andrea', 'Solis', 'andrea.solis@example.com', '6000-1006', 'CEDULA', '8-100-0006');

   -- Habitaciones (estados variados para demostrar el panel de habitaciones.jsp)
   insertarhabitacion(101, 'Individual', '101', 80.00,  1, 'DISPONIBLE');
   insertarhabitacion(102, 'Doble',      '102', 120.00, 2, 'DISPONIBLE');
   insertarhabitacion(103, 'Suite',      '103', 250.00, 4, 'DISPONIBLE');
   insertarhabitacion(104, 'Individual', '104', 85.00,  1, 'MANTENIMIENTO');
   insertarhabitacion(105, 'Doble',      '105', 130.00, 2, 'DISPONIBLE');
   insertarhabitacion(106, 'Suite',      '106', 260.00, 4, 'DISPONIBLE');
   insertarhabitacion(107, 'Individual', '107', 82.00,  1, 'DISPONIBLE');
   insertarhabitacion(108, 'Doble',      '108', 125.00, 2, 'LIMPIEZA');
   insertarhabitacion(109, 'Suite',      '109', 240.00, 4, 'DISPONIBLE');
   insertarhabitacion(110, 'Individual', '110', 78.00,  1, 'DISPONIBLE');

   -- Room Service
   insertarroomservice(1, 'Desayuno Continental', 15.00, 'Cafe, jugo, pan y fruta');
   insertarroomservice(2, 'Almuerzo Ejecutivo',   25.00, 'Plato principal + postre');
   insertarroomservice(3, 'Cena Gourmet',         40.00, 'Menu de tres tiempos');
   insertarroomservice(4, 'Lavanderia Express',   20.00, 'Lavado y planchado en 2 horas');
   insertarroomservice(5, 'Spa en Habitacion',    60.00, 'Masaje relajante de 60 min');

   -- Empleados (ficticios)
   insertarempleado(1, 'Andrea', 'Vargas', 'Recepcionista', '6000-2001');
   insertarempleado(2, 'Luis', 'Morales', 'Camarero', '6000-2002');
   insertarempleado(3, 'Camila', 'Rojas', 'Chef', '6000-2003');
   insertarempleado(4, 'Fernando', 'Navarro', 'Limpieza', '6000-2004');
   insertarempleado(5, 'Paula', 'Serrano', 'Servicio de Habitaciones', '6000-2005');

   -- Cuentas de acceso
   insert into usuario values ('admin', fn_hash_password('admin123'), 'ADMIN');
   insert into usuario values ('recepcion1', fn_hash_password('recep456'), 'RECEPCION');
   insert into usuario values ('limpieza1', fn_hash_password('limp789'), 'LIMPIEZA');

   commit;
   dbms_output.put_line('>> Datos maestros registrados <<');
   dbms_output.put_line(' ');

   dbms_output.put_line('================================================================');
   dbms_output.put_line('  VERIFICACIÓN DE AUTENTICACIÓN');
   dbms_output.put_line('================================================================');
   sp_comprobar_usuario('recepcion1', 'recep456');
   dbms_output.put_line('Login válido para recepcion1. Rol: ' || fn_obtener_rol_usuario('recepcion1', 'recep456'));
   dbms_output.put_line(' ');

   dbms_output.put_line('================================================================');
   dbms_output.put_line('  SIMULACIÓN 1: FLUJO COMPLETO DE HOSPEDAJE');
   dbms_output.put_line('================================================================');

   sp_registrar_reserva(101, 1, trunc(sysdate), trunc(sysdate) + 3);
   select id_reserva into v_res_id from reservacion
    where id_habitacion = 101 and id_huesped = 1 and estado = 'PENDIENTE';
   dbms_output.put_line('1. Reserva creada con ID: ' || v_res_id);

   sp_pagar_garantia(v_res_id, 'TARJETA');
   dbms_output.put_line('2. Garantía pagada con TARJETA.');

   sp_check_in(1, 101, v_res_id, trunc(sysdate), 'recepcion1');
   dbms_output.put_line('3. Check-in realizado (reserva ACTIVA, habitación OCUPADA).');

   sp_registrar_servicio(1, v_res_id, 2, 1);
   sp_registrar_servicio(3, v_res_id, 1, 3);
   dbms_output.put_line('4. Consumos de Room Service registrados.');

   sp_check_out(1, 101, v_res_id, trunc(sysdate) + 3, 'recepcion1');
   v_saldo := fn_saldo_pendiente(v_res_id);
   dbms_output.put_line('5. Check-out procesado. Saldo pendiente: $' || v_saldo);

   sp_registrar_pago(v_res_id, v_saldo, 'EFECTIVO', 'recepcion1');
   dbms_output.put_line('6. Pago final registrado. Reserva COMPLETADA.');
   dbms_output.put_line(' ');

   dbms_output.put_line('================================================================');
   dbms_output.put_line('  SIMULACIÓN 2: RESERVA QUE LLEGA HOY (para vw_llegadas_hoy)');
   dbms_output.put_line('================================================================');
   sp_registrar_reserva(105, 2, trunc(sysdate), trunc(sysdate) + 2);
   select id_reserva into v_res_id from reservacion
    where id_habitacion = 105 and id_huesped = 2 and estado = 'PENDIENTE';
   sp_pagar_garantia(v_res_id, 'EFECTIVO');
   dbms_output.put_line('Reserva ' || v_res_id || ' creada con garantía pagada.');
   dbms_output.put_line(' ');

   dbms_output.put_line('================================================================');
   dbms_output.put_line('  SIMULACIÓN 3: HUÉSPED ACTIVO CON SALDO PENDIENTE (para vw_cuentas_por_cobrar)');
   dbms_output.put_line('================================================================');
   sp_registrar_reserva(103, 3, trunc(sysdate), trunc(sysdate) + 5);
   select id_reserva into v_res_id from reservacion
    where id_habitacion = 103 and id_huesped = 3 and estado = 'PENDIENTE';
   sp_pagar_garantia(v_res_id, 'TARJETA');
   sp_check_in(3, 103, v_res_id, trunc(sysdate), 'recepcion1');
   sp_registrar_servicio(5, v_res_id, 1, 5);
   dbms_output.put_line('Reserva ' || v_res_id || ' activa con consumos pendientes de cobro.');

   commit;
   dbms_output.put_line(' ');

   dbms_output.put_line('================================================================');
   dbms_output.put_line('  REPORTES (vía cursores — mismo camino que usa reportes.jsp)');
   dbms_output.put_line('================================================================');

   sp_reporte_ocupacion(v_cursor);
   dbms_output.put_line('--- Ocupación actual ---');
   loop
      fetch v_cursor into v_habitacion, v_tipo, v_precio, v_nombre, v_apellido, v_fecha;
      exit when v_cursor%notfound;
      dbms_output.put_line('Hab. ' || v_habitacion || ' (' || v_tipo || ') | Huésped: ' ||
                            v_nombre || ' ' || v_apellido || ' | Check-out: ' || to_char(v_fecha, 'DD/MM/YYYY'));
   end loop;
   close v_cursor;

   sp_reporte_ingresos_servicios(v_cursor);
   dbms_output.put_line('--- Ingresos por servicio ---');
   loop
      fetch v_cursor into v_servicio, v_unidades, v_ingreso;
      exit when v_cursor%notfound;
      dbms_output.put_line(v_servicio || ' | Unidades: ' || v_unidades || ' | Ingreso: $' || v_ingreso);
   end loop;
   close v_cursor;

exception
   when others then
      rollback;
      dbms_output.put_line('ERROR CRÍTICO: ' || sqlerrm);
      dbms_output.put_line('Transacción revertida (ROLLBACK).');
end;
/

-- ==============================================================================================
-- 12. CONSULTAS DE VERIFICACIÓN (para ejecutar en SQL*Plus / SQL Developer / SQLcl)
-- ==============================================================================================

COLUMN "Código" FORMAT 9999
COLUMN "Tipo" FORMAT A12
COLUMN "Número" FORMAT A8
COLUMN "Precio" FORMAT $999.99
COLUMN "Capacidad" FORMAT 99
COLUMN "Estado" FORMAT A14
COLUMN "Precio por Noche" FORMAT $999.99
COLUMN numero_habitacion FORMAT A8
COLUMN tipo_habitacion FORMAT A12
COLUMN huesped FORMAT A22
COLUMN email FORMAT A25
COLUMN total_consumos FORMAT $999,990.00
COLUMN total_pagado FORMAT $999,990.00
COLUMN estado_reserva FORMAT A12
COLUMN nombre_service FORMAT A22
COLUMN total_ingreso FORMAT $999,990.00
COLUMN huesped_esperado FORMAT A22
COLUMN cargos_totales FORMAT $999,990.00
COLUMN saldo_pendiente FORMAT $999,990.00

PROMPT
PROMPT ================================================================================
PROMPT Vista 1: Catálogo de habitaciones
PROMPT ================================================================================
SELECT * FROM vw_estado_habitaciones;

PROMPT
PROMPT ================================================================================
PROMPT Vista 2: Reservas pendientes/activas con su total de consumos
PROMPT ================================================================================
SELECT * FROM vista_reservas_activas;

PROMPT
PROMPT ================================================================================
PROMPT Vista 3: Ocupación actual (misma consulta que expone sp_reporte_ocupacion)
PROMPT ================================================================================
SELECT * FROM vw_reporte_ocupacion;

PROMPT
PROMPT ================================================================================
PROMPT Vista 4: Llegadas de hoy y estado de su garantía
PROMPT ================================================================================
SELECT * FROM vw_llegadas_hoy;

PROMPT
PROMPT ================================================================================
PROMPT Vista 5: Cuentas por cobrar (huéspedes con saldo pendiente)
PROMPT ================================================================================
SELECT * FROM vw_cuentas_por_cobrar;

PROMPT
PROMPT ================================================================================
PROMPT Vista 6: Ingresos por servicio de Room Service
PROMPT ================================================================================
SELECT * FROM vw_reporte_ingresos_servicios ORDER BY total_ingreso DESC;
