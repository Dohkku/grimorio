// Archivar sin soltar el teclado: F, unas letras de la carpeta, Intro.
//
// Es también el «mover a…» de los menús, que con cien carpetas era una lista
// interminable sin buscador.
import QtQuick

Item {
    id: raiz
    anchors.fill: parent
    visible: abierto || opacity > 0
    enabled: abierto
    opacity: abierto ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: 110 * tema.ritmo } }

    property bool abierto: false
    property var ids: []
    /// La última a la que se llevó algo, para repetirla.
    property string ultima: ""
    /// Una carpeta recién pedida, por su nombre, hasta que exista.
    property string porCrear: ""
    property var habia: ({})
    property int marcada: 0
    /// Quién tenía las teclas, para devolvérselas.
    property Item previo: null

    function plano(s) { return s.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "") }
    readonly property var opciones: {
        if (!abierto) return []
        const q = plano(campo.text.trim()), cs = nucleo.carpetas
        let v = []
        for (let i = 0; i < cs.length; i++) {
            const n = plano(cs[i].nombre), ruta = ventana.rutaDeCarpeta(cs[i].id)
            let peso = 0
            if (q.length > 0) {
                if (n === q) peso = 4
                else if (n.startsWith(q)) peso = 3
                else if (n.indexOf(q) >= 0) peso = 2
                else if (plano(ruta).indexOf(q) >= 0) peso = 1
                else continue
            } else if (cs[i].id === ultima) peso = 1
            v.push({ id: cs[i].id, nombre: cs[i].nombre, ruta: ruta, icono: cs[i].icono || "", color: cs[i].color || "", peso: peso, i: i })
        }
        v.sort(function (a, b) { return b.peso - a.peso || a.i - b.i })
        if (q.length > 0 && !(v.length > 0 && v[0].peso === 4))
            v.push({ id: "", nombre: qsTr("crear «%1»").arg(campo.text.trim()), ruta: "", icono: "", color: "", peso: 0, i: 0 })
        return v
    }
    onOpcionesChanged: marcada = 0

    function abrir(lista) {
        if (lista.length === 0) return
        ids = lista
        campo.text = ""
        previo = ventana.activeFocusItem
        abierto = true
        campo.forceActiveFocus()
    }
    function cerrar() {
        abierto = false
        if (previo) previo.forceActiveFocus()
    }
    function elegir(i) {
        const o = opciones[i]
        if (o === undefined) return
        if (o.id.length > 0) llevar(ids, o.id)
        else {
            const h = {}
            nucleo.carpetas.forEach(function (c) { h[c.id] = true })
            habia = h
            porCrear = campo.text.trim()
            nucleo.crearCarpeta(porCrear, "")
        }
        cerrar()
    }
    function llevar(lista, id) {
        if (lista.length === 0 || id.length === 0) return
        ultima = id
        const origen = ventana.enPapelera ? "" : ventana.carpetaActual
        if (origen.length > 0 && origen !== id) nucleo.moverEntreCarpetas(lista, origen, id)
        else nucleo.moverAcarpeta(lista, id)
    }
    function repetir(lista) {
        const existe = nucleo.carpetas.some(function (c) { return c.id === raiz.ultima })
        if (existe) llevar(lista, ultima)
        else abrir(lista)
    }
    Connections {
        target: nucleo
        function onCarpetasCambiaron() {
            if (raiz.porCrear.length === 0) return
            const n = nucleo.carpetas.find(function (c) { return !raiz.habia[c.id] && c.nombre === raiz.porCrear })
            if (n === undefined) return
            raiz.porCrear = ""
            raiz.llevar(raiz.ids, n.id)
        }
    }

    MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons; onPressed: raiz.cerrar(); onWheel: function (r) { r.accepted = true } }

    Item {
        id: caja
        readonly property real f: tema.fuente
        anchors.horizontalCenter: parent.horizontalCenter
        y: Math.round(raiz.height * 0.16)
        width: Math.min(raiz.width - f * 4, f * 34)
        height: campo.height + Math.round(f * 1.6) + (lista.count > 0 ? lista.height + Math.round(f * 0.8) : 0)
        Cristal {
            anchors.fill: parent
            radio: Math.max(tema.radio, tema.radioPanel)
            relleno: tema.panel
            marco: true
            altura: 2
        }
        MouseArea { anchors.fill: parent }
        Icono {
            id: dibujo
            x: Math.round(caja.f * 1.3)
            anchors.verticalCenter: campo.verticalCenter
            nombre: "carpeta"
            color: tema.textoTenue
        }
        TextInput {
            id: campo
            anchors { left: dibujo.right; leftMargin: Math.round(caja.f * 0.7); right: parent.right; rightMargin: Math.round(caja.f * 1.3) }
            y: Math.round(caja.f * 0.8)
            height: Math.round(caja.f * 2)
            verticalAlignment: TextInput.AlignVCenter
            clip: true
            color: tema.texto
            selectionColor: tema.seleccion
            selectedTextColor: tema.fondo
            font.pixelSize: Math.round(caja.f * 1.15)
            Keys.onEscapePressed: raiz.cerrar()
            Keys.onDownPressed: raiz.marcada = Math.min(raiz.marcada + 1, raiz.opciones.length - 1)
            Keys.onUpPressed: raiz.marcada = Math.max(0, raiz.marcada - 1)
            onAccepted: raiz.elegir(raiz.marcada)
            Text {
                anchors.verticalCenter: parent.verticalCenter
                visible: campo.text.length === 0
                text: raiz.ids.length === 1 ? qsTr("¿a qué carpeta?") : qsTr("¿a qué carpeta estos %1?").arg(raiz.ids.length)
                color: tema.textoTenue
                font.pixelSize: campo.font.pixelSize
            }
        }
        ListView {
            id: lista
            anchors { left: parent.left; right: parent.right; top: campo.bottom; margins: Math.round(caja.f * 0.6); topMargin: Math.round(caja.f * 0.8) }
            height: Math.min(contentHeight, Math.round(caja.f * 2.3) * 9)
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            model: raiz.opciones
            currentIndex: raiz.marcada
            highlightMoveDuration: 0
            delegate: Rectangle {
                id: opcion
                required property int index
                required property var modelData
                width: lista.width
                height: Math.round(caja.f * 2.3)
                radius: tema.radio
                color: index === raiz.marcada ? tema.borde : "transparent"
                IconoCarpeta {
                    id: marca
                    x: Math.round(caja.f * 0.7)
                    anchors.verticalCenter: parent.verticalCenter
                    icono: opcion.modelData.id.length > 0 ? opcion.modelData.icono || ":carpeta" : ":carpeta"
                    tinte: opcion.modelData.color
                }
                Text {
                    id: rotulo
                    anchors { left: marca.right; leftMargin: Math.round(caja.f * 0.7); verticalCenter: parent.verticalCenter }
                    width: Math.min(implicitWidth, parent.width * 0.6)
                    elide: Text.ElideRight
                    text: opcion.modelData.nombre
                    color: tema.texto
                    font.pixelSize: caja.f
                }
                Text {
                    anchors { left: rotulo.right; leftMargin: Math.round(caja.f * 0.8); right: parent.right; rightMargin: Math.round(caja.f * 0.7); verticalCenter: parent.verticalCenter }
                    horizontalAlignment: Text.AlignRight
                    elide: Text.ElideLeft
                    visible: opcion.modelData.ruta !== opcion.modelData.nombre
                    text: opcion.modelData.ruta
                    color: tema.textoTenue
                    font.pixelSize: Math.round(caja.f * 0.85)
                }
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: raiz.marcada = opcion.index
                    onClicked: raiz.elegir(opcion.index)
                }
            }
        }
    }
}
