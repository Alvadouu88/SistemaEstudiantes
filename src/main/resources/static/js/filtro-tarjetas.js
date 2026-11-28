// Filtra tarjetas o filas por texto (y opcionalmente por un select), sin recargar la página.
// Uso: input[data-filtro-texto="#contenedor"], select[data-filtro-campo="#contenedor"][data-campo="ciclo"]
// Cada elemento filtrable lleva data-buscar="texto" y, si aplica, data-ciclo="3".
document.addEventListener("DOMContentLoaded", () => {
    const normalizar = (texto) => (texto || "").toLowerCase().normalize("NFD").replace(/[̀-ͯ]/g, "");

    document.querySelectorAll("[data-filtro-texto]").forEach((input) => {
        const contenedor = document.querySelector(input.dataset.filtroTexto);
        if (!contenedor) {
            return;
        }
        const selects = document.querySelectorAll(`[data-filtro-campo="${input.dataset.filtroTexto}"]`);
        const vacio = contenedor.querySelector(".sin-resultados") || document.querySelector(input.dataset.vacio || "#__ninguno");
        const contador = document.querySelector(input.dataset.contador || "#__ninguno");

        const aplicar = () => {
            const texto = normalizar(input.value.trim());
            let visibles = 0;
            contenedor.querySelectorAll("[data-buscar]").forEach((item) => {
                const coincideTexto = normalizar(item.dataset.buscar).includes(texto);
                const coincideCampos = [...selects].every((s) => s.value === "" || item.dataset[s.dataset.campo] === s.value);
                const visible = coincideTexto && coincideCampos;
                item.hidden = !visible;
                if (visible) {
                    visibles++;
                }
            });
            if (vacio) {
                vacio.hidden = visibles !== 0;
            }
            if (contador) {
                contador.textContent = visibles;
            }
        };

        input.addEventListener("input", aplicar);
        selects.forEach((s) => s.addEventListener("change", aplicar));
        aplicar();
    });
});
