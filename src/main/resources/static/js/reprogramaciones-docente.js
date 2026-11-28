document.addEventListener("DOMContentLoaded", () => {
    // Cambiar de curso envía el formulario de selección
    document.querySelectorAll("[data-enviar-al-cambiar]").forEach((select) => {
        select.addEventListener("change", () => select.form.submit());
    });

    const selectClase = document.getElementById("clase");
    const horaInicio = document.getElementById("horaInicio");
    const textoHoraFin = document.getElementById("horaFinCalculada");
    if (!selectClase || !horaInicio || !textoHoraFin) {
        return;
    }

    const aMinutos = (hora) => {
        const [h, m] = hora.split(":").map(Number);
        return h * 60 + m;
    };
    const aHora = (minutos) => `${String(Math.floor(minutos / 60)).padStart(2, "0")}:${String(minutos % 60).padStart(2, "0")}`;

    // La hora de fin no se elige: es la hora de inicio más la duración de la clase
    const actualizarHoraFin = () => {
        const opcion = selectClase.selectedOptions[0];
        if (!opcion || !opcion.dataset.duracion) {
            textoHoraFin.textContent = "Elige la clase para ver hasta qué hora se dicta.";
            return;
        }
        const duracion = Number(opcion.dataset.duracion);
        const horas = duracion % 60 === 0 ? `${duracion / 60} h` : `${Math.floor(duracion / 60)} h ${duracion % 60} min`;
        if (!horaInicio.value) {
            textoHoraFin.textContent = `La clase dura ${horas}.`;
            return;
        }
        const fin = aMinutos(horaInicio.value) + duracion;
        textoHoraFin.textContent = fin >= 24 * 60
                ? `La clase dura ${horas}: con esa hora terminaría después de la medianoche.`
                : `La clase dura ${horas}: se dictará de ${horaInicio.value} a ${aHora(fin)}.`;
    };

    // Al elegir la clase, propone su misma hora de inicio
    selectClase.addEventListener("change", () => {
        const opcion = selectClase.selectedOptions[0];
        if (opcion && opcion.dataset.inicio) {
            horaInicio.value = opcion.dataset.inicio.substring(0, 5);
        }
        actualizarHoraFin();
    });
    horaInicio.addEventListener("input", actualizarHoraFin);
});
