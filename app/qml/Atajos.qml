// Los atajos de teclado que se pueden cambiar, en un solo sitio.
//
// Aquí está la lista —qué hace cada uno, con qué tecla viene y en qué grupo
// sale en los ajustes— y lo que haya cambiado quien lo usa, que se guarda en
// `ajustes.atajos`. Los `Shortcut` de la ventana, las pistas de los botones y
// los menús preguntan todos aquí, así que ninguno puede enseñar una tecla que
// ya no es.
//
// Fuera quedan los que no se cambian: Esc, las flechas, las estrellas del 0 al
// 5, y los del visor y el editor, que solo existen con ellos abiertos.
import QtQuick

QtObject {
    id: atajos

    /// Las teclas van como las escribe Qt. Con varias, se enseña la primera;
    /// al cambiarlas queda solo la nueva.
    readonly property var lista: [
        { grupo: qsTr("buscar y mirar"), acciones: [
            { clave: "buscar", texto: qsTr("buscar"), teclas: ["Ctrl+F"] },
            { clave: "ver", texto: qsTr("ver en grande"), teclas: ["Return"] },
            { clave: "editor", texto: qsTr("abrir en el editor"), teclas: ["E"] },
            { clave: "reproducir", texto: qsTr("parar y seguir el vídeo del panel"), teclas: ["Space"] },
            { clave: "vistas", texto: qsTr("cambiar de vista"), teclas: ["Ctrl+L"] }
        ] },
        { grupo: qsTr("lo elegido"), acciones: [
            { clave: "todo", texto: qsTr("elegir todo"), teclas: ["Ctrl+A"] },
            { clave: "copiar", texto: qsTr("copiar"), teclas: ["Ctrl+C", "Ctrl+Ins"] },
            { clave: "ruta", texto: qsTr("copiar la ruta"), teclas: ["Ctrl+Shift+C"] },
            { clave: "flotar", texto: qsTr("dejar flotando encima"), teclas: ["Ctrl+T"] },
            { clave: "archivar", texto: qsTr("mover a una carpeta"), teclas: ["F"] },
            { clave: "repetir", texto: qsTr("mover a la última carpeta"), teclas: ["Shift+D"] },
            { clave: "etiquetar", texto: qsTr("etiquetar"), teclas: ["Ctrl+K"] },
            { clave: "renombrar", texto: qsTr("renombrar"), teclas: ["F2"] },
            { clave: "exportar", texto: qsTr("exportar"), teclas: ["Ctrl+E"] },
            { clave: "tirar", texto: qsTr("a la papelera"), teclas: ["Del"] }
        ] },
        { grupo: qsTr("biblioteca"), acciones: [
            { clave: "pegar", texto: qsTr("pegar"), teclas: ["Ctrl+V", "Shift+Ins"] },
            { clave: "capturar", texto: qsTr("capturar una zona"), teclas: ["Ctrl+Shift+X"] },
            { clave: "carpeta", texto: qsTr("nueva carpeta"), teclas: ["Ctrl+Shift+N"] },
            { clave: "buscarCarpeta", texto: qsTr("buscar carpeta"), teclas: ["Ctrl+Shift+F"] },
            { clave: "deshacer", texto: qsTr("deshacer"), teclas: ["Ctrl+Z"] },
            { clave: "rehacer", texto: qsTr("rehacer"), teclas: ["Ctrl+Shift+Z", "Ctrl+Y"] }
        ] },
        { grupo: qsTr("ventana"), acciones: [
            { clave: "pantalla", texto: qsTr("pantalla completa"), teclas: ["F11"] },
            { clave: "lateral", texto: qsTr("barra lateral"), teclas: ["Ctrl+B"] },
            { clave: "inspector", texto: qsTr("panel de detalle"), teclas: ["Ctrl+I"] },
            { clave: "ajustes", texto: qsTr("ajustes"), teclas: ["Ctrl+,"] },
            { clave: "agrandar", texto: qsTr("interfaz más grande"), teclas: ["Ctrl++", "Ctrl+="] },
            { clave: "achicar", texto: qsTr("interfaz más pequeña"), teclas: ["Ctrl+-"] },
            { clave: "normal", texto: qsTr("interfaz a su tamaño"), teclas: ["Ctrl+0"] }
        ] }
    ]

    /// `{clave: "Ctrl+J"}` con lo cambiado. Un archivo tocado a mano que no se
    /// entienda es como no tener nada cambiado.
    readonly property var cambiados: {
        try {
            const o = JSON.parse(ajustes.atajos || "{}")
            return o && typeof o === "object" ? o : {}
        } catch (e) {
            return {}
        }
    }

    function buscarAccion(clave) {
        for (let g = 0; g < lista.length; g++)
            for (let i = 0; i < lista[g].acciones.length; i++)
                if (lista[g].acciones[i].clave === clave) return lista[g].acciones[i]
        return null
    }

    /// Las teclas de una acción, para un `Shortcut`.
    function de(clave) {
        const c = cambiados[clave]
        if (typeof c === "string" && c.length > 0) return [c]
        const a = buscarAccion(clave)
        return a ? a.teclas : []
    }
    function cambiado(clave) { return cambiados[clave] !== undefined }

    /// Si la tecla no sirve para escribir: lleva Ctrl, Alt o Meta, o es una F.
    /// Las demás se apagan mientras se escribe en un campo.
    function conMando(clave) {
        const t = de(clave)
        for (let i = 0; i < t.length; i++)
            if (!/(Ctrl|Alt|Meta)\+|^(Shift\+)?F\d+$/.test(t[i])) return false
        return true
    }

    /// Como se lee: «Ctrl+Mayús+N».
    function bonita(t) {
        return String(t).replace("Shift", qsTr("Mayús")).replace("Return", qsTr("Intro"))
                        .replace("Space", qsTr("Espacio")).replace(/\bDel\b/, qsTr("Supr"))
    }
    function rotulo(clave) {
        const t = de(clave)
        return t.length > 0 ? bonita(t[0]) : ""
    }

    /// Las que tienen otro dueño y no se dan: las que usa la galería a pelo.
    function reservada(t) {
        return /^([0-5]|Esc|Left|Right|Up|Down|Home|End|PgUp|PgDown|Tab|Shift\+Tab|Shift\+Backtab)$/.test(t)
               || /^Shift\+(Left|Right|Up|Down|Home|End)$/.test(t)
    }

    /// Pone `t` a una acción. Devuelve "" si vale, o por qué no.
    function poner(clave, t) {
        if (t.length === 0) return qsTr("esa tecla no se puede usar")
        if (reservada(t)) return qsTr("%1 ya la usa la galería").arg(bonita(t))
        for (let g = 0; g < lista.length; g++) {
            for (let i = 0; i < lista[g].acciones.length; i++) {
                const a = lista[g].acciones[i]
                if (a.clave !== clave && de(a.clave).indexOf(t) >= 0)
                    return qsTr("%1 ya es «%2»").arg(bonita(t)).arg(a.texto)
            }
        }
        const o = Object.assign({}, cambiados)
        const a = buscarAccion(clave)
        if (a && a.teclas[0] === t) delete o[clave]
        else o[clave] = t
        guardar(o)
        return ""
    }
    /// Vuelve a la de fábrica. Si entretanto se la quedó otra, no se puede.
    function restablecer(clave) {
        const a = buscarAccion(clave)
        return a ? poner(clave, a.teclas[0]) : ""
    }
    function restablecerTodos() { guardar({}) }
    function guardar(o) { ajustes.atajos = Object.keys(o).length > 0 ? JSON.stringify(o) : "" }
}
