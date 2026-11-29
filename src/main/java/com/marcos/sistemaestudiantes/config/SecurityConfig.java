package com.marcos.sistemaestudiantes.config;

import com.marcos.sistemaestudiantes.service.UsuarioSecurityService;
import jakarta.servlet.http.HttpServletResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.context.annotation.Bean;
import org.springframework.context.annotation.Configuration;
import org.springframework.core.annotation.Order;
import org.springframework.http.MediaType;

import org.springframework.security.authentication.dao.DaoAuthenticationProvider;
import org.springframework.security.config.annotation.web.builders.HttpSecurity;
import org.springframework.security.config.annotation.web.configuration.EnableWebSecurity;
import org.springframework.security.config.http.SessionCreationPolicy;
import org.springframework.security.crypto.bcrypt.BCryptPasswordEncoder;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.security.web.SecurityFilterChain;

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.time.OffsetDateTime;

@Configuration
@EnableWebSecurity
@RequiredArgsConstructor
public class SecurityConfig {

    private final UsuarioSecurityService usuarioSecurityService;

    @Bean
    public PasswordEncoder passwordEncoder() {
        return new BCryptPasswordEncoder();
    }

    @Bean
    public DaoAuthenticationProvider authenticationProvider(PasswordEncoder passwordEncoder) {
        DaoAuthenticationProvider provider = new DaoAuthenticationProvider(usuarioSecurityService);
        provider.setPasswordEncoder(passwordEncoder);
        return provider;
    }

    // API REST (/api/**): HTTP Basic, sin sesión ni CSRF, errores 401/403 en JSON
    @Bean
    @Order(1)
    public SecurityFilterChain apiSecurityFilterChain(HttpSecurity http, DaoAuthenticationProvider authenticationProvider) throws Exception {
        http
                .securityMatcher("/api/**")
                .authenticationProvider(authenticationProvider)
                .authorizeHttpRequests(auth -> auth
                        .requestMatchers("/api/yo", "/api/yo/**").authenticated()
                        .requestMatchers("/api/docente/**").hasRole("DOCENTE")
                        .anyRequest().hasRole("ADMINISTRADOR")
                )
                .httpBasic(basic -> basic.authenticationEntryPoint((request, response, e) ->
                        escribirErrorJson(response, 401, "No autorizado",
                                "Debes autenticarte con usuario y contraseña (HTTP Basic).", request.getRequestURI())))
                .exceptionHandling(ex -> ex
                        .authenticationEntryPoint((request, response, e) ->
                                escribirErrorJson(response, 401, "No autorizado",
                                        "Debes autenticarte con usuario y contraseña (HTTP Basic).", request.getRequestURI()))
                        .accessDeniedHandler((request, response, e) ->
                                escribirErrorJson(response, 403, "Acceso denegado",
                                        "Tu rol no tiene permiso para este recurso.", request.getRequestURI())))
                .csrf(csrf -> csrf.disable())
                .sessionManagement(sesion -> sesion.sessionCreationPolicy(SessionCreationPolicy.STATELESS));

        return http.build();
    }

    @Bean
    @Order(2)
    public SecurityFilterChain securityFilterChain(HttpSecurity http, DaoAuthenticationProvider authenticationProvider) throws Exception {
        http
                .authenticationProvider(authenticationProvider)
                .authorizeHttpRequests(auth -> auth
                        // 1. Permisos de Administrador (Gestión total)
                        .requestMatchers("/cursos/**", "/estudiantes/**", "/docentes/**", "/dashboard/**",
                                "/historial/**", "/matriculas/**", "/malla/**",
                                "/periodos/**", "/secciones/**", "/solicitudes/**", "/usuarios/**", "/seguimiento/**").hasRole("ADMINISTRADOR")

                        // 2. Permisos Mixtos (Si quieres que el docente solo VEA el listado general de estudiantes/cursos)
                        //.requestMatchers(HttpMethod.GET, "/estudiantes/**", "/cursos/**").hasAnyRole("ADMINISTRADOR", "DOCENTE")

                        // 3. Permisos de Docente (Asistencia, Calificaciones y sus Secciones)
                        .requestMatchers("/mis-secciones/**", "/mis-solicitudes/**", "/mi-calendario/**", "/mi-seguimiento/**", "/calificaciones/**", "/asistencia/**").hasRole("DOCENTE")

                        // 4. Rutas públicas
                        .requestMatchers("/login", "/error", "/css/**", "/js/**", "/images/**").permitAll()

                        // 5. Documentación de la API (Swagger UI / OpenAPI)
                        .requestMatchers("/swagger-ui.html", "/swagger-ui/**", "/v3/api-docs/**").permitAll()

                        // Cualquier otra petición requiere estar logueado
                        .anyRequest().authenticated()
                )
                .formLogin(form -> form
                        .loginPage("/login")
                        .defaultSuccessUrl("/seleccionar-rol", true)
                        .failureUrl("/login?error=true")
                        .permitAll()
                )
                .logout(logout -> logout
                        .logoutSuccessUrl("/login?logout=true")
                        .permitAll()
                );

        return http.build();
    }

    // Métodos auxiliares privados

    // Mismo formato que ErrorApiDto (los textos son fijos, no requieren escape)
    private static void escribirErrorJson(HttpServletResponse response, int estado,
                                          String error, String mensaje, String ruta) throws IOException {
        if (estado == 401) {
            response.setHeader("WWW-Authenticate", "Basic realm=\"SistemaEstudiantes\"");
        }
        response.setStatus(estado);
        response.setContentType(MediaType.APPLICATION_JSON_VALUE);
        response.setCharacterEncoding(StandardCharsets.UTF_8.name());
        response.getWriter().write("{\"fecha\":\"" + OffsetDateTime.now() + "\",\"estado\":" + estado
                + ",\"error\":\"" + error + "\",\"mensaje\":\"" + mensaje
                + "\",\"ruta\":\"" + ruta.replace("\"", "").replace("\\", "") + "\",\"errores\":{}}");
    }
}
