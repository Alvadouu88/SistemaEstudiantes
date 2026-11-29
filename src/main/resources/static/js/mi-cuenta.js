document.addEventListener("DOMContentLoaded", () => {
    const form = document.getElementById("formCambioContrasena");
    const nueva = document.getElementById("nueva");
    const confirmacion = document.getElementById("confirmacion");

    // La confirmación debe coincidir con la contraseña nueva
    const validarConfirmacion = () => {
        confirmacion.setCustomValidity(confirmacion.value === nueva.value ? "" : "No coincide");
    };
    nueva.addEventListener("input", validarConfirmacion);
    confirmacion.addEventListener("input", validarConfirmacion);

    form.addEventListener("submit", (evento) => {
        validarConfirmacion();
        if (!form.checkValidity()) {
            evento.preventDefault();
            form.classList.add("was-validated");
        }
    });
});
