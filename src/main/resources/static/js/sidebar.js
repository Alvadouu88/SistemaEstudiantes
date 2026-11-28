document.addEventListener("DOMContentLoaded", () => {
    const boton = document.getElementById("btnAlternarSidebar");
    if (!boton) {
        return;
    }

    // En pantallas pequeñas el sidebar es una barra superior con menú desplegable
    const esMovil = () => window.matchMedia("(max-width: 900px)").matches;

    const cerrarMenuMovil = () => {
        document.body.classList.remove("sidebar-abierto");
        boton.setAttribute("aria-expanded", "false");
    };

    boton.addEventListener("click", () => {
        if (esMovil()) {
            // Abre o cierra el menú encima del contenido
            const abierto = document.body.classList.toggle("sidebar-abierto");
            boton.setAttribute("aria-expanded", abierto ? "true" : "false");
            return;
        }

        // En escritorio contrae o expande el sidebar y recuerda la preferencia entre pantallas
        const mini = document.body.classList.toggle("sidebar-mini");
        localStorage.setItem("sidebarMini", mini ? "1" : "0");
    });

    // Escape cierra el menú móvil
    document.addEventListener("keydown", (evento) => {
        if (evento.key === "Escape" && document.body.classList.contains("sidebar-abierto")) {
            cerrarMenuMovil();
            boton.focus();
        }
    });

    // Al pasar a escritorio se cierra el menú móvil y se recupera el modo mini guardado
    window.matchMedia("(max-width: 900px)").addEventListener("change", (evento) => {
        if (!evento.matches) {
            cerrarMenuMovil();
            document.body.classList.toggle("sidebar-mini", localStorage.getItem("sidebarMini") === "1");
        } else {
            document.body.classList.remove("sidebar-mini");
        }
    });
});
