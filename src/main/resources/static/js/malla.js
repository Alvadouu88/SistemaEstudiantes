document.addEventListener("DOMContentLoaded", () => {
    const modalConfiguracion = new bootstrap.Modal(document.getElementById("configuracionModal"));
    const modalPrerrequisito = new bootstrap.Modal(document.getElementById("prerrequisitoModal"));
    const modalAgregarCurso = new bootstrap.Modal(document.getElementById("agregarCursoModal"));
    const modalConfirmacion = new bootstrap.Modal(document.getElementById("confirmacionModal"));

    const formConfiguracion = document.getElementById("formConfiguracion");
    const formPrerrequisito = document.getElementById("formPrerrequisito");
    const formAccion = document.getElementById("formAccion");
    const formEstado = document.getElementById("formEstado");
    const selectRequisito = document.getElementById("requisito");
    const nombrePlan = document.body.dataset.plan;

    // Muestra el modal de confirmación antes de ejecutar la acción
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

    // Botón "Agregar curso"
    document.getElementById("btnAgregarCurso").addEventListener("click", () => {
        modalAgregarCurso.show();
    });

    // Cambiar estado del plan
    document.querySelectorAll(".btn-estado-plan").forEach((boton) => {
        boton.addEventListener("click", () => {
            const inactivar = boton.dataset.estado === "INACTIVO";
            mostrarConfirmacion(
                "Cambiar estado",
                `¿Marcar el plan “${nombrePlan}” como ${boton.dataset.texto}?`,
                "Cambiar estado",
                inactivar ? "btn-danger" : "btn-agregar",
                () => {
                    document.getElementById("estadoPlan").value = boton.dataset.estado;
                    formEstado.submit();
                }
            );
        });
    });

    // Quitar un curso de la malla
    document.querySelectorAll(".btn-quitar-curso").forEach((boton) => {
        boton.addEventListener("click", () => {
            mostrarConfirmacion(
                "Quitar curso",
                `¿Quitar “${boton.dataset.nombre}” de la malla? También se borran sus prerrequisitos y su esquema de evaluaciones.`,
                "Quitar",
                "btn-danger",
                () => {
                    formAccion.action = `${formAccion.dataset.baseUrl}${boton.dataset.id}/quitar`;
                    formAccion.submit();
                }
            );
        });
    });

    // Botones "Editar": créditos, horas y sesiones
    document.querySelectorAll(".btn-editar").forEach((boton) => {
        boton.addEventListener("click", () => {
            formConfiguracion.action = `${formConfiguracion.dataset.baseUrl}${boton.dataset.id}/guardar`;
            document.getElementById("nombreCursoConfiguracion").textContent = boton.dataset.nombre;
            document.getElementById("creditos").value = boton.dataset.creditos;
            document.getElementById("horasSemanales").value = boton.dataset.horas;
            document.getElementById("cantidadSesiones").value = boton.dataset.sesiones;
            modalConfiguracion.show();
        });
    });

    // "Agregar prerrequisito": solo cursos de ciclos anteriores
    document.querySelectorAll(".btn-prerrequisito").forEach((boton) => {
        boton.addEventListener("click", () => {
            const ciclo = Number(boton.dataset.ciclo);
            formPrerrequisito.action = `${formPrerrequisito.dataset.baseUrl}${boton.dataset.id}/prerrequisitos/agregar`;
            document.getElementById("nombreCursoPrerrequisito").textContent = boton.dataset.nombre;

            let primeraOpcion = null;
            selectRequisito.querySelectorAll("option").forEach((opcion) => {
                const visible = Number(opcion.dataset.ciclo) < ciclo;
                opcion.hidden = !visible;
                opcion.disabled = !visible;
                if (visible && primeraOpcion === null) {
                    primeraOpcion = opcion;
                }
            });
            selectRequisito.value = primeraOpcion ? primeraOpcion.value : "";
            modalPrerrequisito.show();
        });
    });
});
