document.addEventListener("DOMContentLoaded", () => {
    const elemModal = document.getElementById("docenteModal");
    if (!elemModal) {
        return;
    }
    const modalDocente = new bootstrap.Modal(elemModal);
    const formDocente = document.getElementById("formDocente");
    const selectDocente = document.getElementById("docente");

    // Botones "Cambiar docente": el docente actual no se puede volver a elegir
    document.querySelectorAll(".btn-cambiar-docente").forEach((boton) => {
        boton.addEventListener("click", () => {
            formDocente.action = `${formDocente.dataset.baseUrl}${boton.dataset.id}/cambiar-docente`;
            document.getElementById("codigoSeccionDocente").textContent = boton.dataset.codigo;
            document.getElementById("motivoDocente").value = "";

            let primeraOpcion = null;
            selectDocente.querySelectorAll("option").forEach((opcion) => {
                const esActual = opcion.value === boton.dataset.docente;
                opcion.disabled = esActual;
                opcion.textContent = opcion.textContent.replace(" — actual", "") + (esActual ? " — actual" : "");
                if (!esActual && primeraOpcion === null) {
                    primeraOpcion = opcion;
                }
            });
            selectDocente.value = primeraOpcion ? primeraOpcion.value : "";
            modalDocente.show();
        });
    });
});
