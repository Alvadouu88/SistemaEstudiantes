// Tooltip de los gráficos del dashboard: sigue al mouse sobre cada barra
document.addEventListener("DOMContentLoaded", () => {
    const tooltip = document.getElementById("tooltipGrafico");
    if (!tooltip) {
        return;
    }

    document.querySelectorAll("[data-tooltip]").forEach((elemento) => {
        elemento.addEventListener("mousemove", (evento) => {
            tooltip.textContent = elemento.dataset.texto;
            tooltip.hidden = false;
            tooltip.style.left = `${evento.clientX + 12}px`;
            tooltip.style.top = `${evento.clientY + 12}px`;
        });
        elemento.addEventListener("mouseleave", () => {
            tooltip.hidden = true;
        });
    });
});
