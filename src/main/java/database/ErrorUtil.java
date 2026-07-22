package database;

import java.sql.SQLException;

/**
 * Convierte las SQLException que llegan desde Oracle (típicamente lanzadas con
 * RAISE_APPLICATION_ERROR dentro de un procedimiento o trigger PL/SQL) en un mensaje
 * apto para mostrar directamente al usuario, sin el prefijo "ORA-XXXXX:" ni el resto
 * del stack de PL/SQL que Oracle agrega después del mensaje.
 *
 * Ejemplo: una excepción cuyo getMessage() es
 *   "ORA-20002: La fecha de salida debe ser posterior a la fecha de entrada.
 *    ORA-06512: en "HOTEL.SP_REGISTRAR_RESERVA", line 8"
 * se convierte en:
 *   "La fecha de salida debe ser posterior a la fecha de entrada."
 *
 * Los errores que NO vienen de un RAISE_APPLICATION_ERROR (por ejemplo, una caída de
 * conexión) no tienen un mensaje de negocio claro; en esos casos se devuelve un mensaje
 * genérico en vez de exponer detalles internos.
 */
public class ErrorUtil {

    private static final String MENSAJE_GENERICO =
            "Ocurrió un problema al procesar la solicitud. Intenta de nuevo en unos momentos.";

    private ErrorUtil() {
        // Clase de solo métodos estáticos
    }

    /**
     * Devuelve un mensaje amigable a partir de una SQLException.
     */
    public static String mensajeAmigable(SQLException e) {
        return mensajeAmigable((Throwable) e);
    }

    /**
     * Igual que mensajeAmigable(SQLException), pero acepta cualquier Throwable para que
     * también pueda usarse en los bloques catch (Exception e) que ya existen en varias
     * páginas del proyecto.
     */
    public static String mensajeAmigable(Throwable e) {
        if (e == null || e.getMessage() == null) {
            return MENSAJE_GENERICO;
        }

        // Oracle separa el mensaje real (primera línea) del resto del stack de PL/SQL
        // (líneas "ORA-06512: en ...") con saltos de línea.
        String primeraLinea = e.getMessage().split("\\r?\\n")[0].trim();

        // Solo se consideran "amigables" los mensajes que vienen de un RAISE_APPLICATION_ERROR
        // (rango ORA-20000 a ORA-20999, reservado por Oracle para errores de aplicación).
        // Cualquier otro código (fallas de conexión, sintaxis, etc.) no debe mostrarse tal cual.
        if (primeraLinea.matches("^ORA-20\\d{3}:.*")) {
            return primeraLinea.replaceFirst("^ORA-20\\d{3}:\\s*", "").trim();
        }

        return MENSAJE_GENERICO;
    }
}
