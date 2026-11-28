document.addEventListener("DOMContentLoaded", () => {
    const modalEvaluacion = new bootstrap.Modal(document.getElementById("evaluacionModal"));
    const modalConfirmacion = new bootstrap.Modal(document.getElementById("confirmacionModal"));

    const formEvaluacion = document.getElementById("formEvaluacion");
    const formAccion = document.getElementById("formAccion");
    const evaluacionId = document.getElementById("evaluacionId");
    const titulo = document.getElementById("tituloEvaluacionModal");
    const btnNueva = document.getElementById("btnNuevaEvaluacion");

    // Botón "+ Añadir evaluación"
    btnNueva.addEventListener("click", () => {
        formEvaluacion.reset();
        evaluacionId.value = "";
        titulo.textContent = "Nueva evaluación";
        modalEvaluacion.show();
    });

    // Botones "Editar"
    document.querySelectorAll(".btn-editar").forEach((boton) => {
        boton.addEventListener("click", () => {
            evaluacionId.value = boton.dataset.id;
            document.getElementById("codigo").value = boton.dataset.codigo;
            document.getElementById("nombre").value = boton.dataset.nombre;
            document.getElementById("pesoPorcentaje").value = boton.dataset.peso;
            document.getElementById("semana").value = boton.dataset.semana;
            document.getElementById("sesion").value = boton.dataset.sesion;
            titulo.textContent = "Editar evaluación";
            modalEvaluacion.show();
        });
    });

    // Botones "Eliminar" con confirmación
    document.querySelectorAll(".btn-desactivar").forEach((boton) => {
        boton.addEventListener("click", () => {
            document.getElementById("mensajeConfirmacion").textContent =
                `Se eliminará “${boton.dataset.codigo}” del esquema y de todas las secciones del curso. No es posible si ya tiene notas.`;
            document.getElementById("btnConfirmarAccion").onclick = () => {
                modalConfirmacion.hide();
                formAccion.action = `${formAccion.dataset.baseUrl}${boton.dataset.id}/eliminar`;
                formAccion.submit();
            };
            modalConfirmacion.show();
        });
    });
});
