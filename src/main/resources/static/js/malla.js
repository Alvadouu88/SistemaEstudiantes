document.addEventListener("DOMContentLoaded", () => {
    const modalConfiguracion = new bootstrap.Modal(document.getElementById("configuracionModal"));
    const modalPrerrequisito = new bootstrap.Modal(document.getElementById("prerrequisitoModal"));

    const formConfiguracion = document.getElementById("formConfiguracion");
    const formPrerrequisito = document.getElementById("formPrerrequisito");
    const selectRequisito = document.getElementById("requisito");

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

    // Botones "+ Prerrequisito": solo cursos de ciclos anteriores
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
