# Khipu — Sistema de seguimiento académico

Aplicación web para gestionar estudiantes, docentes, cursos, mallas, periodos, secciones, matrículas, asistencia y calificaciones, con seguimiento del riesgo académico de los estudiantes.

- **Administrador**: gestión académica, matrículas, usuarios, reportes y solicitudes de reprogramación.
- **Docente**: sus secciones, asistencia, calificaciones, calendario, seguimiento y solicitudes de reprogramación.

## Requisitos

- Java 17 (JDK)
- PostgreSQL 14 o superior (con `psql` y `createdb` en el `PATH`)
- No hace falta instalar Maven: el proyecto trae el wrapper (`mvnw` / `mvnw.cmd`).

## Puesta en marcha

### 1. Clonar el repositorio

```
git clone https://github.com/Alvadouu88/SistemaEstudiantes.git
cd SistemaEstudiantes
```

### 2. Crear la base de datos

Desde la carpeta `base de datos/`:

```
cd "base de datos"
createdb -U postgres -E UTF8 -T template0 GestorEstudiantes
psql -U postgres -d GestorEstudiantes -v ON_ERROR_STOP=1 -f basededatosuniversidad.sql
psql -U postgres -d GestorEstudiantes -v ON_ERROR_STOP=1 -f datos_completos.sql
cd ..
```

- `basededatosuniversidad.sql`: esquema completo (tablas, vistas, funciones y triggers).
- `datos_completos.sql`: datos de prueba. Solo corre sobre una BD vacía.

Más detalles en [`base de datos/LEEME.md`](base%20de%20datos/LEEME.md).

### 3. Configurar el archivo `.env`

Copia `.env.example` como `.env` en la raíz del proyecto y completa tus valores:

```
cp .env.example .env
```

En Windows (PowerShell): `Copy-Item .env.example .env`

| Variable | Descripción |
|---|---|
| `URL_DB` | URL JDBC de la BD, p. ej. `jdbc:postgresql://localhost:5432/GestorEstudiantes` |
| `DB_USER` / `DB_PASSWORD` | Usuario y contraseña de PostgreSQL |
| `BOOT_USER` / `BOOT_PASSWORD` | Administrador que la aplicación crea al arrancar si no existe |

El `.env` está en `.gitignore`: no subas credenciales reales al repositorio.

### 4. Ejecutar

Linux / macOS:

```
./mvnw spring-boot:run
```

Windows:

```
.\mvnw.cmd spring-boot:run
```

- Aplicación: http://localhost:8080 (redirige a `/login`)
- Documentación de la API REST (Swagger UI): http://localhost:8080/swagger-ui.html

## Usuarios de prueba

| Usuario | Contraseña | Roles |
|---|---|---|
| El de `BOOT_USER` | El de `BOOT_PASSWORD` | Administrador |
| `cmendoza` | `123456` | Administrador y docente |
| Uno por docente (inicial + primer apellido, p. ej. `mflores`) | `123456` | Docente |

Tras iniciar sesión, si el usuario tiene más de un rol se elige con cuál entrar.

## Pruebas

```
./mvnw test
```

## Documentación

- [Documentación técnica](docs/documentacion-tecnica.md) ([PDF](docs/Documentacion-tecnica-Khipu.pdf))
- [Manual de usuario](docs/manual/manual-usuario.md) ([PDF](docs/manual/ManualdeUsuario.pdf))
- [Presentación](docs/presentacion/Presentacion-Khipu.pptx)

## Tecnologías

Java 17, Spring Boot (Web MVC, Data JPA, Security, Validation), Thymeleaf, Bootstrap 5.3, PostgreSQL, Lombok y springdoc-openapi.
