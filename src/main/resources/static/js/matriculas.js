document.addEventListener("DOMContentLoaded", () => {
    // Cambiar de periodo recarga la lista
    document.querySelectorAll("[data-enviar-al-cambiar]").forEach((select) => {
        select.addEventListener("change", () => select.form.submit());
    });

    // ===== Lista: nueva matrícula =====
    const btnNueva = document.getElementById("btnNuevaMatricula");
    const modalMatricula = document.getElementById("matriculaModal");
    if (btnNueva && modalMatricula) {
        const modal = new bootstrap.Modal(modalMatricula);
        const filtro = document.getElementById("filtroEstudiante");
        const selectEstudiante = document.getElementById("idEstudiante");

        const campoPlan = document.getElementById("campoPlan");
        const selectPlan = document.getElementById("idPlan");

        btnNueva.addEventListener("click", () => modal.show());

        // Si el estudiante no tiene plan activo, se pide el plan al que ingresa
        selectEstudiante.addEventListener("change", () => {
            const opcion = selectEstudiante.selectedOptions[0];
            const sinPlan = opcion !== undefined && opcion.dataset.sinPlan === "true";
            campoPlan.hidden = !sinPlan;
            selectPlan.disabled = !sinPlan;
        });
        modalMatricula.addEventListener("shown.bs.modal", () => filtro.focus());

        // Filtra las opciones del selector por código o nombre
        filtro.addEventListener("input", () => {
            const texto = filtro.value.trim().toLowerCase();
            selectEstudiante.querySelectorAll("option").forEach((opcion) => {
                opcion.hidden = !opcion.textContent.toLowerCase().includes(texto);
            });
        });
    }

    // ===== Detalle: retirar, confirmar, anular y eliminar =====
    const formAccion = document.getElementById("formAccion");
    const elementoConfirmacion = document.getElementById("confirmacionModal");
    if (!formAccion || !elementoConfirmacion) {
        return;
    }
    const modalConfirmacion = new bootstrap.Modal(elementoConfirmacion);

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

    const enviar = (ruta) => {
        formAccion.action = `${formAccion.dataset.baseUrl}${ruta}`;
        formAccion.submit();
    };

    document.querySelectorAll(".btn-retirar").forEach((boton) => {
        boton.addEventListener("click", () => {
            mostrarConfirmacion(
                "Retirar curso",
                `¿Retirar el curso “${boton.dataset.nombre}”? El retiro conserva el cobro.`,
                "Retirar",
                "btn-danger",
                () => enviar(`inscripciones/${boton.dataset.id}/retirar`)
            );
        });
    });

    document.querySelectorAll(".btn-accion-matricula").forEach((boton) => {
        boton.addEventListener("click", () => {
            mostrarConfirmacion(boton.dataset.titulo, boton.dataset.mensaje, boton.dataset.boton,
                    boton.dataset.clase, () => enviar(boton.dataset.accion));
        });
    });
});
