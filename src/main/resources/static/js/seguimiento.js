document.addEventListener("DOMContentLoaded", () => {
    // Cambiar de periodo recarga la página
    document.querySelectorAll("[data-enviar-al-cambiar]").forEach((select) => {
        select.addEventListener("change", () => select.form.submit());
    });

    // Las tarjetas del resumen filtran la tabla por nivel (un segundo clic quita el filtro)
    const filtroNivel = document.getElementById("filtroNivel");
    document.querySelectorAll(".resumen-riesgo__tarjeta").forEach((tarjeta) => {
        tarjeta.addEventListener("click", () => {
            if (!filtroNivel) {
                return;
            }
            filtroNivel.value = filtroNivel.value === tarjeta.dataset.nivel ? "" : tarjeta.dataset.nivel;
            filtroNivel.dispatchEvent(new Event("change"));
        });
    });

    // Marca la tarjeta del nivel filtrado
    const marcarTarjeta = () => {
        document.querySelectorAll(".resumen-riesgo__tarjeta").forEach((tarjeta) => {
            tarjeta.classList.toggle("activa", filtroNivel !== null && filtroNivel.value === tarjeta.dataset.nivel);
        });
    };
    if (filtroNivel) {
        filtroNivel.addEventListener("change", marcarTarjeta);
        marcarTarjeta();
    }
});
