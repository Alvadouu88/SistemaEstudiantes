document.addEventListener("DOMContentLoaded", () => {
    const cajaMotivo = document.getElementById("cajaMotivo");
    const motivo = document.getElementById("motivo");
    const inputs = document.querySelectorAll(".nota-input:not([disabled])");

    // Una nota ya registrada que cambia de valor
    const esModificada = (input) => {
        // Sin nota previa, Thymeleaf no genera el atributo data-original
        const original = input.dataset.original ?? "";
        return original !== "" && input.value.trim() !== "" && Number(input.value) !== Number(original);
    };

    // El motivo es obligatorio solo si se modifica alguna nota ya registrada
    const actualizarMotivo = () => {
        let hayCambios = false;
        inputs.forEach((input) => {
            const modificada = esModificada(input);
            input.classList.toggle("nota-modificada", modificada);
            hayCambios = hayCambios || modificada;
        });
        cajaMotivo.hidden = !hayCambios;
        motivo.required = hayCambios;
    };

    inputs.forEach((input) => input.addEventListener("input", actualizarMotivo));
});
