document.addEventListener("DOMContentLoaded", () => {
    const modalUsuario = new bootstrap.Modal(document.getElementById("usuarioModal"));
    const modalContrasena = new bootstrap.Modal(document.getElementById("contrasenaModal"));
    const modalConfirmacion = new bootstrap.Modal(document.getElementById("confirmacionModal"));

    const formUsuario = document.getElementById("formUsuario");
    const formContrasena = document.getElementById("formContrasena");
    const formAccion = document.getElementById("formAccion");
    const usuarioId = document.getElementById("usuarioId");
    const nombreUsuario = document.getElementById("nombreUsuario");
    const nombreMostrar = document.getElementById("nombreMostrar");
    const password = document.getElementById("password");
    const campoPassword = document.getElementById("campoPassword");
    const rolAdministrador = document.getElementById("rolAdministrador");
    const rolDocente = document.getElementById("rolDocente");
    const campoDocente = document.getElementById("campoDocente");
    const selectDocente = document.getElementById("idDocente");
    const activo = document.getElementById("activo");
    const tituloUsuarioModal = document.getElementById("tituloUsuarioModal");

    const mostrarConfirmacion = (titulo, mensaje, textoBoton, claseBoton, accion) => {
        document.getElementById("tituloConfirmacion").textContent = titulo;
        document.getElementById("mensajeConfirmacion").textContent = mensaje;
        const btnConfirmar = document.getElementById("btnConfirmarAccion");
        btnConfirmar.textContent = textoBoton;
        btnConfirmar.className = `btn ${claseBoton}`;
        btnConfirmar.onclick = () => {
            modalConfirmacion.hide();
            accion();
        };
        modalConfirmacion.show();
    };

    // El docente vinculado solo se pide con el rol Docente; la contraseña, solo al crear
    const actualizarCampos = () => {
        const editando = usuarioId.value !== "";
        campoPassword.hidden = editando;
        password.required = !editando;
        campoDocente.hidden = !rolDocente.checked;
        selectDocente.required = rolDocente.checked;
        if (!rolDocente.checked) {
            selectDocente.value = "";
        }
    };

    // Al editar, el docente ya vinculado se agrega como opción (no aparece entre los disponibles)
    const ponerDocenteVinculado = (id, texto) => {
        selectDocente.querySelectorAll("option[data-vinculado]").forEach((opcion) => opcion.remove());
        if (id) {
            const opcion = new Option(texto, id);
            opcion.dataset.vinculado = "true";
            selectDocente.add(opcion, 1);
        }
        selectDocente.value = id || "";
    };

    const limpiarValidaciones = () => {
        formUsuario.classList.remove("was-validated");
        formUsuario.querySelectorAll(".is-invalid").forEach((el) => el.classList.remove("is-invalid"));
        formUsuario.querySelectorAll(".invalid-feedback.d-block").forEach((el) => el.remove());
    };

    const abrirNuevo = (idDocente) => {
        formUsuario.reset();
        limpiarValidaciones();
        usuarioId.value = "";
        nombreUsuario.value = "";
        nombreMostrar.value = "";
        password.value = "";
        rolAdministrador.checked = false;
        rolDocente.checked = Boolean(idDocente);
        activo.checked = true;
        ponerDocenteVinculado(null, "");
        if (idDocente) {
            selectDocente.value = idDocente;
            // Propone el nombre del docente como nombre a mostrar
            const opcion = selectDocente.selectedOptions[0];
            if (opcion && opcion.value) {
                const [, nombre] = opcion.textContent.split(" · ");
                nombreMostrar.value = (nombre || "").split(", ").reverse().join(" ");
            }
        }
        tituloUsuarioModal.textContent = "Nuevo usuario";
        actualizarCampos();
        modalUsuario.show();
    };

    document.getElementById("btnNuevoUsuario").addEventListener("click", () => abrirNuevo(null));

    document.querySelectorAll(".btn-editar").forEach((boton) => {
        boton.addEventListener("click", () => {
            formUsuario.reset();
            limpiarValidaciones();
            usuarioId.value = boton.dataset.id;
            nombreUsuario.value = boton.dataset.nombreUsuario;
            nombreMostrar.value = boton.dataset.nombreMostrar;
            password.value = "";
            rolAdministrador.checked = boton.dataset.administrador === "true";
            rolDocente.checked = boton.dataset.esDocente === "true";
            activo.checked = boton.dataset.activo === "true";
            ponerDocenteVinculado(boton.dataset.idDocente, boton.dataset.docente);
            tituloUsuarioModal.textContent = "Editar usuario";
            actualizarCampos();
            modalUsuario.show();
        });
    });

    rolDocente.addEventListener("change", actualizarCampos);

    formUsuario.addEventListener("submit", (evento) => {
        evento.preventDefault();
        if (!formUsuario.checkValidity() || (!rolAdministrador.checked && !rolDocente.checked)) {
            formUsuario.classList.add("was-validated");
            return;
        }
        const editando = usuarioId.value !== "";
        mostrarConfirmacion(
            editando ? "¿Modificar usuario?" : "¿Crear usuario?",
            editando
                ? `Se actualizará el usuario “${nombreUsuario.value.trim().toLowerCase()}”.`
                : `Se creará el usuario “${nombreUsuario.value.trim().toLowerCase()}”.`,
            editando ? "Sí, modificar" : "Sí, crear",
            "btn-agregar",
            () => formUsuario.submit()
        );
    });

    // Restablecer contraseña
    document.querySelectorAll(".btn-contrasena").forEach((boton) => {
        boton.addEventListener("click", () => {
            formContrasena.reset();
            formContrasena.classList.remove("was-validated");
            formContrasena.action = `${formContrasena.dataset.baseUrl}${boton.dataset.id}/contrasena`;
            document.getElementById("usuarioContrasena").textContent = `Usuario: ${boton.dataset.nombre}`;
            modalContrasena.show();
        });
    });

    formContrasena.addEventListener("submit", (evento) => {
        if (!formContrasena.checkValidity()) {
            evento.preventDefault();
            formContrasena.classList.add("was-validated");
        }
    });

    // Activar / desactivar
    const accionEstado = (selector, ruta, titulo, mensaje, textoBoton, claseBoton) => {
        document.querySelectorAll(selector).forEach((boton) => {
            boton.addEventListener("click", () => {
                mostrarConfirmacion(titulo, mensaje(boton.dataset.nombre), textoBoton, claseBoton, () => {
                    formAccion.action = `${formAccion.dataset.baseUrl}${boton.dataset.id}/${ruta}`;
                    formAccion.submit();
                });
            });
        });
    };
    accionEstado(".btn-desactivar", "desactivar", "¿Desactivar usuario?",
        (nombre) => `“${nombre}” ya no podrá iniciar sesión. Sus registros se conservan.`, "Sí, desactivar", "btn-desactivar");
    accionEstado(".btn-activar", "activar", "¿Activar usuario?",
        (nombre) => `“${nombre}” podrá volver a iniciar sesión.`, "Sí, activar", "btn-agregar");

    // Reabrir el modal si el servidor devolvió errores; o abrir "Nuevo usuario" con un docente elegido
    if (document.body.dataset.abrirModal === "true") {
        tituloUsuarioModal.textContent = usuarioId.value === "" ? "Nuevo usuario" : "Editar usuario";
        actualizarCampos();
        modalUsuario.show();
    } else if (document.body.dataset.docentePreseleccionado) {
        abrirNuevo(document.body.dataset.docentePreseleccionado);
    }
});
