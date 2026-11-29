document.addEventListener("DOMContentLoaded", () => {
    const modalPeriodo = new bootstrap.Modal(document.getElementById("periodoModal"));
    const modalConfirmacion = new bootstrap.Modal(document.getElementById("confirmacionModal"));

    const formPeriodo = document.getElementById("formPeriodo");
    const formAccion = document.getElementById("formAccion");
    const periodoId = document.getElementById("periodoId");
    const titulo = document.getElementById("tituloPeriodoModal");
    const bloqueCopiar = document.getElementById("bloqueCopiar");
    const periodoOrigen = document.getElementById("periodoOrigen");
    const btnConfirmar = document.getElementById("btnConfirmarAccion");

    const campos = ["codigo", "fechaInicio", "fechaFin", "inicioMatricula", "finMatricula"];

    const limpiarValidaciones = () => {
        formPeriodo.classList.remove("was-validated");
        formPeriodo.querySelectorAll(".is-invalid").forEach((el) => el.classList.remove("is-invalid"));
    };

    // Copiar evaluaciones solo se ofrece al crear
    const mostrarCopiar = (visible) => {
        bloqueCopiar.hidden = !visible;
        if (!visible) {
            periodoOrigen.value = "";
        }
    };

    const mostrarConfirmacion = (tituloTexto, mensaje, textoBoton, claseBoton, accion) => {
        document.getElementById("tituloConfirmacion").textContent = tituloTexto;
        document.getElementById("mensajeConfirmacion").textContent = mensaje;
        btnConfirmar.textContent = textoBoton;
        btnConfirmar.className = `btn ${claseBoton}`;
        btnConfirmar.onclick = () => {
            modalConfirmacion.hide();
            accion();
        };
        modalConfirmacion.show();
    };

    const enviarAccion = (id, accion) => {
        formAccion.action = `${formAccion.dataset.baseUrl}${id}/${accion}`;
        formAccion.submit();
    };

    // Botón "+ Nuevo periodo"
    document.getElementById("btnNuevoPeriodo").addEventListener("click", () => {
        formPeriodo.reset();
        limpiarValidaciones();
        campos.forEach((campo) => (document.getElementById(campo).value = ""));
        periodoId.value = "";
        titulo.textContent = "Nuevo periodo";
        mostrarCopiar(true);
        modalPeriodo.show();
    });

    // Botones "Editar"
    document.querySelectorAll(".btn-editar").forEach((boton) => {
        boton.addEventListener("click", () => {
            limpiarValidaciones();
            periodoId.value = boton.dataset.id;
            document.getElementById("codigo").value = boton.dataset.codigo;
            document.getElementById("fechaInicio").value = boton.dataset.fechaInicio;
            document.getElementById("fechaFin").value = boton.dataset.fechaFin;
            document.getElementById("inicioMatricula").value = boton.dataset.inicioMatricula;
            document.getElementById("finMatricula").value = boton.dataset.finMatricula;
            titulo.textContent = "Editar periodo";
            mostrarCopiar(false);
            modalPeriodo.show();
        });
    });

    // Validación del navegador antes de enviar
    formPeriodo.addEventListener("submit", (evento) => {
        if (!formPeriodo.checkValidity()) {
            evento.preventDefault();
            formPeriodo.classList.add("was-validated");
        }
    });

    // Botones "Iniciar periodo" / "Cerrar periodo"
    document.querySelectorAll(".btn-avanzar").forEach((boton) => {
        boton.addEventListener("click", () => {
            const cerrar = boton.dataset.accion === "Cerrar periodo";
            mostrarConfirmacion(
                cerrar ? "¿Cerrar periodo?" : "¿Iniciar periodo?",
                cerrar
                    ? `“${boton.dataset.codigo}” quedará cerrado y no se podrá reabrir. Sus secciones abiertas se cerrarán, `
                      + `las que estén en borrador se cancelarán y ya no se podrán registrar matrículas ni cambiar su esquema de evaluaciones.`
                    : `“${boton.dataset.codigo}” pasará a En curso. Solo puede haber un periodo en curso a la vez.`,
                cerrar ? "Sí, cerrar periodo" : "Sí, iniciar",
                cerrar ? "btn-desactivar" : "btn-agregar",
                () => enviarAccion(boton.dataset.id, "avanzar")
            );
        });
    });

    // Botones "Eliminar"
    document.querySelectorAll(".btn-desactivar").forEach((boton) => {
        boton.addEventListener("click", () => {
            mostrarConfirmacion(
                "¿Eliminar periodo?",
                `Se eliminará “${boton.dataset.codigo}” y su esquema de evaluaciones.`,
                "Sí, eliminar",
                "btn-desactivar",
                () => enviarAccion(boton.dataset.id, "eliminar")
            );
        });
    });

    // Reabrir el modal si el servidor devolvió errores de validación
    if (document.body.dataset.abrirModal === "true") {
        titulo.textContent = periodoId.value === "" ? "Nuevo periodo" : "Editar periodo";
        mostrarCopiar(periodoId.value === "");
        modalPeriodo.show();
    }
});
