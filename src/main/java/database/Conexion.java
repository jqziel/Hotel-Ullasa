package database;

import java.sql.Connection;
import java.sql.DriverManager;
import java.io.InputStream;
import java.util.Properties;

public class Conexion {

    private static Connection con;

    public static Connection getConexion() {

        try {

            Properties props = new Properties();

            InputStream input = Conexion.class
                    .getClassLoader()
                    .getResourceAsStream("resources/db.properties");

            props.load(input);

            String url = props.getProperty("db.url");
            String user = props.getProperty("db.user");
            String password = props.getProperty("db.password");

            con = DriverManager.getConnection(url, user, password);

        } catch (Exception e) {
            e.printStackTrace();
        }

        return con;
    }
}