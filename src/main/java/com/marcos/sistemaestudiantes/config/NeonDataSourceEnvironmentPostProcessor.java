package com.marcos.sistemaestudiantes.config;

import java.net.URI;
import java.net.URLDecoder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

import org.springframework.boot.EnvironmentPostProcessor;
import org.springframework.boot.SpringApplication;
import org.springframework.boot.context.config.ConfigDataEnvironmentPostProcessor;
import org.springframework.core.Ordered;
import org.springframework.core.env.ConfigurableEnvironment;
import org.springframework.core.env.MapPropertySource;

/**
 * Conecta la aplicación a Neon (PostgreSQL en la nube).
 *
 * `neon deploy` / `neon env pull` escriben en el `.env` la variable `DATABASE_URL`
 * (conexión con pooler) con el formato `postgresql://usuario:clave@host/bd?sslmode=require`.
 * El driver JDBC no acepta usuario y clave dentro de la URL, así que aquí se convierte en
 * `spring.datasource.url` / `username` / `password`. Si `DATABASE_URL` no existe se usan
 * `URL_DB`, `DB_USER` y `DB_PASSWORD` como antes (BD local).
 *
 * Se registra en `META-INF/spring.factories` y corre después de que se importa el `.env`.
 */
public class NeonDataSourceEnvironmentPostProcessor implements EnvironmentPostProcessor, Ordered {

    private static final String VARIABLE_NEON = "DATABASE_URL";

    @Override
    public void postProcessEnvironment(ConfigurableEnvironment environment, SpringApplication application) {
        String valor = quitarComillas(environment.getProperty(VARIABLE_NEON));
        if (valor == null || valor.isBlank()) {
            return;
        }

        URI uri = URI.create(valor.replaceFirst("^postgres(ql)?://", "http://"));
        String[] credenciales = uri.getRawUserInfo() == null ? new String[0] : uri.getRawUserInfo().split(":", 2);
        if (credenciales.length != 2 || uri.getHost() == null) {
            throw new IllegalStateException("DATABASE_URL no tiene el formato postgresql://usuario:clave@host/bd.");
        }

        String host = uri.getPort() == -1 ? uri.getHost() : uri.getHost() + ":" + uri.getPort();
        String urlJdbc = "jdbc:postgresql://" + host + uri.getRawPath() + convertirParametros(uri.getRawQuery());

        Map<String, Object> propiedades = new HashMap<>();
        propiedades.put("spring.datasource.url", urlJdbc);
        propiedades.put("spring.datasource.username", decodificar(credenciales[0]));
        propiedades.put("spring.datasource.password", decodificar(credenciales[1]));
        environment.getPropertySources().addFirst(new MapPropertySource("neonDataSource", propiedades));
    }

    @Override
    public int getOrder() {
        // Después de ConfigDataEnvironmentPostProcessor, que es el que carga el .env
        return ConfigDataEnvironmentPostProcessor.ORDER + 1;
    }

    // Métodos auxiliares privados

    // Pasa los parámetros de libpq a los nombres del driver JDBC (sslmode es igual en ambos)
    private String convertirParametros(String consulta) {
        List<String> parametros = new ArrayList<>();
        if (consulta != null) {
            for (String parametro : consulta.split("&")) {
                if (parametro.startsWith("channel_binding=")) {
                    parametros.add(parametro.replace("channel_binding=", "channelBinding="));
                } else if (!parametro.isBlank()) {
                    parametros.add(parametro);
                }
            }
        }
        if (parametros.stream().noneMatch(p -> p.startsWith("sslmode="))) {
            parametros.add("sslmode=require");
        }
        return "?" + String.join("&", parametros);
    }

    // El import de .env como .properties conserva las comillas de VAR="valor"
    private String quitarComillas(String valor) {
        if (valor != null && valor.length() >= 2 && valor.startsWith("\"") && valor.endsWith("\"")) {
            return valor.substring(1, valor.length() - 1);
        }
        return valor;
    }

    private String decodificar(String texto) {
        return URLDecoder.decode(texto, StandardCharsets.UTF_8);
    }
}
