document.addEventListener("DOMContentLoaded", () => {
    // Tras iniciar sesión se abre el modal para elegir el rol
    const elemModal = document.getElementById("rolModal");
    if (elemModal && document.body.dataset.seleccionarRol === "true") {
        new bootstrap.Modal(elemModal).show();
    }
});
