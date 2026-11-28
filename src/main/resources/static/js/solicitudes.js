document.addEventListener("DOMContentLoaded", () => {
    const elemModal = document.getElementById("resolverModal");
    if (!elemModal) {
        return;
    }
    const modal = new bootstrap.Modal(elemModal);
    const form = document.getElementById("formResolver");
    const comentario = document.getElementById("comentario");
    const etiqueta = document.getElementById("etiquetaComentario");
    const boton = document.getElementById("btnResolver");

    // Aprobar: comentario opcional. Rechazar: el motivo es obligatorio.
    document.querySelectorAll(".btn-resolver").forEach((btn) => {
        btn.addEventListener("click", () => {
            const rechazar = btn.dataset.accion === "rechazar";
            form.action = `${form.dataset.baseUrl}${btn.dataset.id}/${btn.dataset.accion}`;
            document.getElementById("tituloResolver").textContent = rechazar ? "Rechazar solicitud" : "Aprobar solicitud";
            document.getElementById("resumenResolver").textContent = btn.dataset.resumen;
            etiqueta.textContent = rechazar ? "Motivo del rechazo" : "Comentario (opcional)";
            comentario.value = "";
            comentario.required = rechazar;
            boton.textContent = rechazar ? "Rechazar" : "Aprobar";
            boton.className = `btn ${rechazar ? "btn-desactivar" : "btn-agregar"}`;
            modal.show();
        });
    });
});
