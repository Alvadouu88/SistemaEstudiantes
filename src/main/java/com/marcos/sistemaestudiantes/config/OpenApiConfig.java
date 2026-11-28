package com.marcos.sistemaestudiantes.config;

import io.swagger.v3.oas.models.Components;
import io.swagger.v3.oas.models.OpenAPI;
import io.swagger.v3.oas.models.info.Info;
import io.swagger.v3.oas.models.security.SecurityRequirement;
import io.swagger.v3.oas.models.security.SecurityScheme;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;

/**
 * Documentación de la API REST (Swagger UI en /swagger-ui.html).
 * Todas las rutas /api/** usan HTTP Basic con el usuario y contraseña del sistema.
 */
@Configuration
public class OpenApiConfig {

    private static final String ESQUEMA_BASIC = "basicAuth";

    @Bean
    public OpenAPI documentacionApi() {
        return new OpenAPI()
                .info(new Info()
                        .title("API REST · Sistema de Gestión y Seguimiento Académico")
                        .version("1.0")
                        .description("Estudiantes, docentes, cursos, malla, secciones, matrículas, notas, asistencia, "
                                + "historial académico, dashboard y riesgo académico. "
                                + "Autenticación HTTP Basic: el rol ADMINISTRADOR usa /api/** y el rol DOCENTE /api/docente/**."))
                .components(new Components().addSecuritySchemes(ESQUEMA_BASIC,
                        new SecurityScheme().type(SecurityScheme.Type.HTTP).scheme("basic")))
                .addSecurityItem(new SecurityRequirement().addList(ESQUEMA_BASIC));
    }
}
