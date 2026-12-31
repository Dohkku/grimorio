//! Los comandos que la interfaz manda al núcleo.
//!
//! Un enum con `tag = "cmd"`: el JSON que llega de QML se convierte en una
//! variante o en un error legible, nunca en un comportamiento a medias.
//!
//! Cada comando termina en un evento, siempre. Un botón que no responde es peor
//! que un botón que da un error.

use crate::eventos;
use crate::vista::Vista;
use crate::Aviso;
use grimorio_core::idioma::{self, t};
use grimorio_core::import::{self, ImportOptions};
use grimorio_core::{filtro, Error, Item, Library, Operacion, Parche, Query, Result, SortBy};
use serde::Deserialize;
use std::path::PathBuf;
use std::sync::{Arc, Mutex};

#[derive(Debug, Deserialize)]
#[serde(tag = "cmd", rename_all = "snake_case")]
pub enum Comando {
    /// Rehace la vista. Es el comando más frecuente: cambiar de carpeta,
    /// escribir en el buscador, cambiar el orden.
    Consulta {
        #[serde(default)]
        q: Query,
        /// Lo que hay escrito en el buscador, tal cual.
        ///
        /// Se lee aquí y no en QML porque el lenguaje de filtros tiene pruebas
        /// en Rust y porque el día que exista una carpeta inteligente será
        /// exactamente esta cadena guardada.
        #[serde(default)]
        filtro: Option<String>,
    },
    /// Vuelve a mandar el árbol de carpetas con sus conteos.
    Carpetas,
    CrearCarpeta {
        nombre: String,
        #[serde(default)]
        padre: Option<String>,
    },
    /// Guarda la línea del buscador como carpeta inteligente.
    GuardarBusqueda {
        nombre: String,
        consulta: String,
    },
    CambiarBusqueda {
        id: String,
        consulta: String,
    },
    RenombrarBusqueda {
        id: String,
        nombre: String,
    },
    BorrarBusqueda {
        id: String,
    },
    /// El nombre que se enseña de la biblioteca abierta (la carpeta no cambia).
    RenombrarBiblioteca {
        nombre: String,
    },
    RenombrarCarpeta {
        id: String,
        nombre: String,
    },
    /// Color de la carpeta en "#rrggbb"; vacío o sin poner, se lo quita.
    ColorCarpeta {
        id: String,
        #[serde(default)]
        color: Option<String>,
    },
    /// Icono de la carpeta: un emoji o «:dibujo»; vacío o sin poner, se lo
    /// quita.
    IconoCarpeta {
        id: String,
        #[serde(default)]
        icono: Option<String>,
    },
    /// Un icono propio desde un archivo de imagen, y se lo pone a la carpeta.
    IconoPropio {
        id: String,
        ruta: PathBuf,
    },
    MoverCarpeta {
        id: String,
        #[serde(default)]
        padre: Option<String>,
        /// La hermana delante de la cual queda. Sin ella, la última.
        #[serde(default)]
        antes_de: Option<String>,
    },
    BorrarCarpeta {
        id: String,
    },
    /// Añade o quita carpetas a una selección sin tocar el resto. Es lo que
    /// hace arrastrar elementos a la barra lateral.
    CarpetasDeElementos {
        ids: Vec<String>,
        #[serde(default)]
        anadir: Vec<String>,
        #[serde(default)]
        quitar: Vec<String>,
    },
    Estrellas {
        ids: Vec<String>,
        valor: u8,
    },
    Etiquetar {
        ids: Vec<String>,
        #[serde(default)]
        anadir: Vec<String>,
        #[serde(default)]
        quitar: Vec<String>,
    },
    Nota {
        id: String,
        texto: String,
    },
    Renombrar {
        id: String,
        nombre: String,
    },
    /// Manda a la papelera o saca de ella.
    Papelera {
        ids: Vec<String>,
        #[serde(default)]
        dentro: bool,
        /// Si una principal con versiones se lleva su pila entera. Sin esto
        /// va sola y su versión más pesada pasa a ser la principal.
        #[serde(default)]
        con_versiones: bool,
    },
    /// Mete `ids` como versiones en la pila de `principal`.
    Apilar {
        principal: String,
        ids: Vec<String>,
    },
    /// Saca de su pila; de una principal, suelta todas sus versiones.
    Desapilar {
        ids: Vec<String>,
    },
    /// Hace de una versión la principal de su pila.
    HacerPrincipal {
        id: String,
    },
    /// Saca una versión nueva de `id` y la mete en su pila. El original no
    /// se toca.
    CrearVersion {
        id: String,
        #[serde(flatten)]
        receta: grimorio_core::Receta,
    },
    /// Cuánto pesaría esa versión, sin crearla.
    EstimarVersion {
        id: String,
        #[serde(flatten)]
        receta: grimorio_core::Receta,
    },
    /// Mete un archivo hecho fuera del núcleo —un recorte sin fondo— como
    /// versión en la pila de `id`.
    AnadirVersion {
        id: String,
        ruta: String,
        /// El modelo con el que se quitó el fondo.
        #[serde(default)]
        recorte: Option<String>,
        /// O el tramo que se cortó de un vídeo o de un sonido.
        #[serde(default)]
        tramo: Option<grimorio_core::Tramo>,
        /// O el fotograma que se sacó de un vídeo, en qué milisegundo.
        #[serde(default)]
        fotograma: Option<u64>,
        /// El giro y el espejo que el archivo ya lleva hechos.
        #[serde(default)]
        vista: Option<u16>,
        /// Como elemento aparte y no en la pila: «guardar como vídeo nuevo».
        #[serde(default)]
        suelto: bool,
    },
    /// Varias pilas de una vez, como una sola cosa que se deshace.
    ApilarGrupos {
        grupos: Vec<GrupoPila>,
    },
    /// Pide la lista entera de etiquetas para el gestor.
    TodasEtiquetas,
    /// Pone `id` entre `antes` y `despues` en el orden a mano de `carpeta`
    /// (sin carpeta, el de «Todo»). Cualquiera de los dos vecinos puede
    /// faltar: es el principio o el final.
    Reordenar {
        id: String,
        #[serde(default)]
        carpeta: Option<String>,
        #[serde(default)]
        antes: Option<String>,
        #[serde(default)]
        despues: Option<String>,
    },
    /// Cambia el nombre de una etiqueta en todos los elementos que la llevan.
    /// Si la nueva ya existe, quedan fusionadas.
    RenombrarEtiqueta {
        vieja: String,
        nueva: String,
    },
    /// Quita una etiqueta de todos los elementos.
    BorrarEtiqueta {
        nombre: String,
    },
    CrearGrupo {
        nombre: String,
        color: String,
    },
    RenombrarGrupo {
        id: String,
        nombre: String,
    },
    ColorGrupo {
        id: String,
        color: String,
    },
    BorrarGrupo {
        id: String,
    },
    /// Mete una etiqueta en un grupo; sin grupo, la deja suelta.
    AgruparEtiqueta {
        etiqueta: String,
        #[serde(default)]
        grupo: Option<String>,
    },
    /// Renombra varios con un patrón (ver grimorio_core::patron). El contador
    /// sigue el orden de `ids`, empezando en `inicio`.
    RenombrarEnLote {
        ids: Vec<String>,
        patron: String,
        #[serde(default = "uno")]
        inicio: u64,
    },
    /// De cada grupo de copias exactas deja la importada primero y manda las
    /// demás a la papelera. Solo exactas: las casi iguales pueden ser variantes
    /// que se quieren (un recorte, otra compresión) y esas se revisan a mano.
    QuitarCopiasExactas,
    /// Marca o desmarca como contenido adulto.
    Adulto {
        ids: Vec<String>,
        #[serde(default)]
        si: bool,
    },
    /// Gira la vista de lo elegido: lo pone a `grados` (0, 90, 180 o 270).
    /// Solo cómo se mira; el archivo no se toca.
    Girar {
        ids: Vec<String>,
        #[serde(default)]
        grados: i32,
    },
    /// Le da la vuelta en horizontal a cómo se mira cada uno: el que ya estaba en
    /// espejo deja de estarlo.
    Voltear {
        ids: Vec<String>,
    },
    /// Las marcas de un vídeo o un sonido, todas: las de antes se cambian por
    /// estas.
    Marcas {
        id: String,
        lista: Vec<grimorio_core::item::Marca>,
    },
    /// Borra de verdad lo que hay en la papelera. No tiene vuelta.
    VaciarPapelera,
    /// Borra de verdad lo elegido dentro de la papelera. No tiene vuelta.
    BorrarParaSiempre {
        ids: Vec<String>,
    },
    Deshacer,
    Rehacer,
    /// Pide las etiquetas que empiezan por un prefijo, para autocompletar.
    Etiquetas {
        #[serde(default)]
        prefijo: String,
        #[serde(default = "tope_etiquetas")]
        tope: usize,
    },
    Importar {
        rutas: Vec<String>,
        #[serde(default)]
        carpeta: Option<String>,
        #[serde(default)]
        etiquetas: Vec<String>,
        /// La URL de la que viene, para lo pegado o descargado.
        #[serde(default)]
        origen: Option<String>,
        /// Mover el archivo en vez de seguir el modo de la biblioteca. Para
        /// lo que llega por el portapapeles o la red: es un archivo temporal
        /// que nadie más quiere.
        #[serde(default)]
        mover: bool,
        /// Copiar siempre, aunque la biblioteca esté en «mover»: lo que llega
        /// de una carpeta vigilada sigue siendo de esa carpeta.
        #[serde(default)]
        copiar: bool,
        /// Quien importa y quiere saber cómo acabó —la puerta del navegador—
        /// pone aquí una etiqueta, y al terminar sale un evento `importado`
        /// con ella: lo que entró, lo que ya estaba y lo que falló.
        #[serde(default)]
        etiqueta: Option<String>,
        /// Lo que está en la papelera cuenta como ya importado: ver
        /// `ImportOptions::contar_papelera`.
        #[serde(default)]
        contar_papelera: bool,
    },
    /// Trae una biblioteca de Eagle entera (ver grimorio_core::eagle).
    ImportarEagle {
        ruta: String,
    },
    /// Copia elementos de otra biblioteca —la que está abierta en otra
    /// ventana— con lo que se sabe de ellos: nombre, etiquetas, estrellas,
    /// nota, fuente, giro y la marca de adulto. Siempre copia: la otra
    /// biblioteca es de otro proceso, y aquí no se le toca nada.
    TraerDeOtra {
        origen: String,
        ids: Vec<String>,
        #[serde(default)]
        carpeta: Option<String>,
    },
    /// Empieza a vigilar una carpeta del disco; lo nuevo entra en `carpeta`.
    VigilarCarpeta {
        ruta: String,
        #[serde(default)]
        carpeta: Option<String>,
        /// Enlazar en vez de copiar: los archivos se quedan donde están y la
        /// biblioteca refleja la carpeta con sus subcarpetas.
        #[serde(default)]
        enlazar: bool,
    },
    DejarDeVigilar {
        id: String,
    },
    /// Lo que el vigía ha encontrado nuevo en una carpeta vigilada. `hasta`
    /// es cuándo empezó a mirar: lo cambiado antes ya está visto.
    ImportarVigilada {
        id: String,
        rutas: Vec<String>,
        hasta: u64,
    },
    /// Lo que hay ahora, ya quieto, en una carpeta enlazada. La biblioteca
    /// se pone de acuerdo con ello (ver `vigiladas::sincronizar`).
    SincronizarEnlazada {
        id: String,
        rutas: Vec<String>,
    },
    /// Pide la ficha completa de un elemento, para el panel de detalle.
    Ficha {
        id: String,
    },
    /// Qué etiquetas llevan estos elementos, y cuántos cada una.
    EtiquetasDe {
        ids: Vec<String>,
    },
    /// Etiquetas que probablemente les van a estos elementos.
    SugerirEtiquetas {
        ids: Vec<String>,
    },
    /// Un lienzo nuevo con estos elementos colocados.
    CrearLienzo {
        #[serde(default)]
        nombre: String,
        #[serde(default)]
        ids: Vec<String>,
        #[serde(default)]
        carpeta: Option<String>,
    },
    /// Pide las piezas de un lienzo, con lo que hace falta para pintarlas.
    AbrirLienzo {
        id: String,
    },
    /// Guarda las piezas como están. Con `cara`, rehace la miniatura.
    GuardarLienzo {
        id: String,
        piezas: Vec<grimorio_core::lienzo::Pieza>,
        #[serde(default)]
        cara: bool,
    },
    /// Suma elementos a un lienzo.
    AnadirALienzo {
        id: String,
        ids: Vec<String>,
    },
    /// Pide lo que se pinta de unos elementos sueltos: los que se acaban de
    /// soltar en un lienzo abierto.
    PiezasDe {
        ids: Vec<String>,
    },
    /// Busca sin tocar la galería, para el panel de buscar. Mismo lenguaje que
    /// el buscador.
    BuscarPanel {
        texto: String,
        #[serde(default = "tope_panel")]
        tope: usize,
    },
    /// Los que más se parecen a estos, por su huella (ver huellas.rs).
    Parecidas {
        ids: Vec<String>,
        #[serde(default = "tope_panel")]
        tope: usize,
    },
    /// Rehace la cara de algo transparente si es de cuando no se guardaba así.
    RevisarCara {
        id: String,
    },
    /// Qué huellas toca sacar para comparar con `ids`, lo cercano primero. Con
    /// `tope` 0, solo cuántas hay.
    HuellasPendientes {
        #[serde(default)]
        ids: Vec<String>,
        #[serde(default)]
        tope: usize,
    },
    GuardarHuellas {
        /// `[id, huella en hexadecimal]`.
        lista: Vec<(String, String)>,
    },
    /// Lo que una receta propuso y alguien ha dado por bueno. Se deshace de
    /// una vez.
    AplicarPropuestas {
        lista: Vec<Propuesta>,
    },
    /// Las etiquetas que pone sola una carpeta.
    EtiquetasCarpeta {
        id: String,
        #[serde(default)]
        etiquetas: Vec<String>,
    },
    /// Vuelve a intentar la miniatura de lo que no la tiene.
    RehacerCaras {},
    /// Un HEIC, un SVG… como PNG, para quitarle el fondo.
    Aplanar {
        id: String,
    },
    /// Los lienzos que hay, del más nuevo al más viejo.
    ListaLienzos {},
    /// Escribe en la nota cómo se generó cada imagen, si el archivo lo dice y
    /// la nota está vacía. Sin ids, la biblioteca entera.
    LeerGeneracion {
        #[serde(default)]
        ids: Vec<String>,
    },
    /// Abre el original con el visor del sistema.
    AbrirFuera {
        id: String,
    },
}

/// Un cambio propuesto. Lo que falta no se toca; las etiquetas se suman.
#[derive(Debug, Default, Deserialize)]
#[serde(default)]
pub struct Propuesta {
    id: String,
    nombre: Option<String>,
    nota: Option<String>,
    etiquetas: Vec<String>,
    carpeta: Option<String>,
    estrellas: Option<u8>,
}

fn tope_panel() -> usize {
    60
}

#[derive(Debug, Deserialize)]
pub struct GrupoPila {
    principal: String,
    ids: Vec<String>,
}

/// Cuántas etiquetas se ofrecen si nadie dice otra cosa. Un desplegable más
/// largo que esto no se lee, se cierra.
fn tope_etiquetas() -> usize {
    40
}

fn uno() -> u64 {
    1
}

/// Los ids de lo que lleva una etiqueta, fuera de la papelera también: una
/// etiqueta renombrada tiene que seguir siéndolo al sacar algo de ahí.
fn ids_con_etiqueta(lib: &Library, etiqueta: &str) -> Result<Vec<String>> {
    let mut ids = Vec::new();
    for papelera in [false, true] {
        let q = Query {
            tags: vec![etiqueta.to_string()],
            papelera,
            limit: 0,
            ..Default::default()
        };
        ids.extend(lib.index().search(&q)?.into_iter().map(|h| h.id));
    }
    Ok(ids)
}

/// Las posiciones nuevas para poner `id` entre `antes` y `despues` en el
/// orden a mano de `ctx`.
///
/// Casi siempre es una sola: el punto medio entre los dos vecinos. Pero lo que
/// no tiene posición puesta va por su fecha de importación, y lo importado de
/// una vez comparte milisegundo: entre dos vecinos con la misma posición no
/// hay punto medio. Lo mismo después de partir muchas veces el mismo hueco.
/// Entonces se reparte un tramo alrededor —con posiciones espaciadas entre los
/// límites del tramo—, y el tramo crece hasta que entre sus límites hay sitio.
/// Todo va en la misma operación: se deshace de una vez.
fn posiciones_al_mover(
    lib: &Library,
    ctx: &str,
    id: &str,
    antes: Option<&str>,
    despues: Option<&str>,
) -> Result<std::collections::BTreeMap<String, f64>> {
    let q = Query {
        sort: SortBy::Manual,
        folder: if ctx.is_empty() { None } else { Some(ctx.to_string()) },
        limit: 0,
        ..Default::default()
    };
    let hits = lib.index().search(&q)?;
    let puestas = lib.index().posiciones(ctx)?;
    let mut orden: Vec<(String, f64)> = hits
        .into_iter()
        .filter(|h| h.id != id)
        .map(|h| {
            let p = puestas
                .get(&h.id)
                .copied()
                .unwrap_or(-(h.imported_at_ms as f64));
            (h.id, p)
        })
        .collect();
    let donde = |v: &str| orden.iter().position(|(x, _)| x == v);
    let k = match (antes.and_then(donde), despues.and_then(donde)) {
        (Some(a), _) => a + 1,
        (None, Some(d)) => d,
        (None, None) => return Ok(Default::default()),
    };
    orden.insert(k, (id.to_string(), f64::NAN));
    let n = orden.len();

    // El límite de un lado: la posición del vecino, o una más allá del final.
    let limite = |i: isize| -> f64 {
        if i < 0 {
            orden.iter().filter(|x| !x.1.is_nan()).map(|x| x.1).fold(f64::INFINITY, f64::min) - 1000.0
        } else if i as usize >= n {
            orden.iter().filter(|x| !x.1.is_nan()).map(|x| x.1).fold(f64::NEG_INFINITY, f64::max) + 1000.0
        } else {
            orden[i as usize].1
        }
    };
    let mut radio = 0isize;
    loop {
        let desde = k as isize - radio;
        let hasta = k as isize + radio; // incluido
        let lo = limite(desde - 1);
        let hi = limite(hasta + 1);
        let cuantos = (hasta - desde + 1) as f64;
        let paso = (hi - lo) / (cuantos + 1.0);
        // Hueco de sobra para que el punto no se confunda con sus vecinos.
        let cabe = hi > lo && paso > (hi.abs().max(lo.abs()) * 1e-12).max(1e-9);
        if cabe || (desde <= 0 && hasta as usize >= n - 1) {
            let mut nuevas = std::collections::BTreeMap::new();
            for i in desde.max(0)..=hasta.min(n as isize - 1) {
                let destino = lo + paso * ((i - desde) as f64 + 1.0);
                let (ref vid, viejo) = orden[i as usize];
                if viejo.is_nan() || (viejo - destino).abs() > f64::EPSILON {
                    nuevas.insert(vid.clone(), destino);
                }
            }
            return Ok(nuevas);
        }
        radio = if radio == 0 { 1 } else { radio * 2 };
    }
}

pub fn ejecutar(
    lib: &mut Library,
    cmd: &Comando,
    id_cmd: u64,
    aviso: &Aviso,
    vista: &Arc<Mutex<Arc<Vista>>>,
) -> Result<()> {
    match cmd {
        Comando::Consulta { q, filtro } => {
            let (q, avisos) = match filtro {
                Some(t) => filtro::parsear(t, q.clone()),
                None => (q.clone(), Vec::new()),
            };
            republicar(lib, q, id_cmd, aviso, vista)?;
            // Los avisos del buscador van por el mismo canal que cualquier otro
            // mensaje corto: no bloquean la búsqueda, solo la explican.
            if !avisos.is_empty() {
                eventos::hecho(aviso, id_cmd, avisos.join("; "));
            }
        }

        Comando::Carpetas => eventos::carpetas(aviso, lib),

        Comando::CrearCarpeta { nombre, padre } => {
            let nuevo = lib.create_folder(nombre, padre.as_deref())?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            let msg = if idioma::ingles() {
                format!("folder «{}» created", nombre.trim())
            } else {
                format!("carpeta «{}» creada", nombre.trim())
            };
            eventos::hecho_con_id(aviso, id_cmd, msg, nuevo);
        }

        Comando::GuardarBusqueda { nombre, consulta } => {
            let id = grimorio_core::busquedas::anadir(lib.root(), nombre, consulta)?;
            eventos::busquedas(aviso, lib);
            eventos::hecho_con_id(
                aviso,
                id_cmd,
                if idioma::ingles() {
                    format!("«{}» saved as a smart folder", nombre.trim())
                } else {
                    format!("«{}» guardada como carpeta inteligente", nombre.trim())
                },
                id,
            );
        }

        Comando::CambiarBusqueda { id, consulta } => {
            grimorio_core::busquedas::cambiar_consulta(lib.root(), id, consulta)?;
            eventos::busquedas(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::RenombrarBusqueda { id, nombre } => {
            grimorio_core::busquedas::renombrar(lib.root(), id, nombre)?;
            eventos::busquedas(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::BorrarBusqueda { id } => {
            grimorio_core::busquedas::borrar(lib.root(), id)?;
            eventos::busquedas(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::RenombrarBiblioteca { nombre } => {
            lib.rename(nombre)?;
            eventos::nombre(aviso, lib);
            let msg = if idioma::ingles() {
                format!("the library is now called «{}»", lib.meta().name)
            } else {
                format!("la biblioteca se llama «{}»", lib.meta().name)
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::RenombrarCarpeta { id, nombre } => {
            lib.rename_folder(id, nombre)?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::ColorCarpeta { id, color } => {
            lib.color_folder(id, color.as_deref())?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::IconoCarpeta { id, icono } => {
            lib.icon_folder(id, icono.as_deref())?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::IconoPropio { id, ruta } => {
            let icono = lib.anadir_icono(&ruta)?;
            lib.icon_folder(&id, Some(&icono))?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::MoverCarpeta {
            id,
            padre,
            antes_de,
        } => {
            lib.move_folder(id, padre.as_deref(), antes_de.as_deref())?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::BorrarCarpeta { id } => {
            let sueltos = lib.delete_folder(id)?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            // La vista puede estar enseñando justo esa carpeta: hay que
            // rehacerla o se queda enseñando algo que ya no existe.
            let q = consulta_actual(vista);
            republicar(lib, q, id_cmd, aviso, vista)?;
            eventos::hecho(
                aviso,
                id_cmd,
                if idioma::ingles() {
                    format!("{} without folder", n_en(sueltos, "item", "items"))
                } else {
                    format!("{sueltos} elemento{} sin carpeta", plural(sueltos))
                },
            );
        }

        Comando::CarpetasDeElementos {
            ids,
            anadir,
            quitar,
        } => {
            // Las carpetas que no existan se descartan aquí y no dentro del
            // lote: comprobarlo una vez en vez de diez mil, y así el cierre no
            // necesita la biblioteca.
            let ponen: Vec<String> = anadir
                .iter()
                .filter(|f| lib.folders().existe(f))
                .cloned()
                .collect();
            let solas = lib.folders().etiquetas_solas(&ponen);
            // Las dos cosas a la vez son un movimiento, y así se llama: es lo
            // que va a leerse en «deshacer …» un segundo después.
            let titulo = match (ponen.is_empty(), quitar.is_empty()) {
                (false, false) => t("mover de carpeta", "move to another folder"),
                (false, true) => t("meter en la carpeta", "add to the folder"),
                _ => t("sacar de la carpeta", "remove from the folder"),
            };
            let (tocados, _) = en_lote(
                lib,
                ids,
                id_cmd,
                aviso,
                vista,
                titulo,
                if solas.is_empty() { Toca::carpetas() } else { Toca { carpetas: true, etiquetas: true, ..Default::default() } },
                |item| {
                    let mut v = item.folders.clone();
                    for f in &ponen {
                        if !v.iter().any(|x| x == f) {
                            v.push(f.clone());
                        }
                    }
                    v.retain(|f| !quitar.iter().any(|x| x == f));
                    let mut p = Parche::carpetas(v);
                    if solas.iter().any(|t| !item.tags.contains(t)) {
                        let mut t = item.tags.clone();
                        t.extend(solas.iter().filter(|x| !item.tags.contains(x)).cloned());
                        p.etiquetas = Some(t);
                    }
                    p
                },
            )?;
            eventos::carpetas(aviso, lib);
            eventos::hecho(
                aviso,
                id_cmd,
                if idioma::ingles() {
                    format!("{} moved", n_en(tocados, "item", "items"))
                } else {
                    format!(
                        "{tocados} elemento{} movido{}",
                        plural(tocados),
                        plural(tocados)
                    )
                },
            );
        }

        Comando::Estrellas { ids, valor } => {
            let v = (*valor).min(5);
            let titulo = if v == 0 {
                t("quitar las estrellas", "remove the stars").to_string()
            } else if idioma::ingles() {
                format!("set {}", n_en(v as usize, "star", "stars"))
            } else {
                format!("poner {v} estrella{}", plural(v as usize))
            };
            en_lote(
                lib,
                ids,
                id_cmd,
                aviso,
                vista,
                &titulo,
                Toca::estrellas(),
                |_| Parche::estrellas(v),
            )?;
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::Etiquetar {
            ids,
            anadir,
            quitar,
        } => {
            let en = idioma::ingles();
            let titulo = match (anadir.first(), quitar.first()) {
                (Some(t), _) if en => format!("tag as «{t}»"),
                (Some(t), _) => format!("etiquetar como «{t}»"),
                (None, Some(t)) if en => format!("remove «{t}»"),
                (None, Some(t)) => format!("quitar «{t}»"),
                _ => t("etiquetar", "tag").to_string(),
            };
            let (tocados, _) = en_lote(
                lib,
                ids,
                id_cmd,
                aviso,
                vista,
                &titulo,
                Toca::etiquetas(),
                |item| {
                    let mut v = item.tags.clone();
                    for t in anadir {
                        let t = t.trim();
                        if !t.is_empty() && !v.iter().any(|x| x == t) {
                            v.push(t.to_string());
                        }
                    }
                    v.retain(|t| !quitar.iter().any(|x| x == t));
                    Parche::etiquetas(v)
                },
            )?;
            // Las etiquetas cambiaron, así que el autocompletado también.
            eventos::etiquetas(
                aviso,
                id_cmd,
                lib.index().tags_con_prefijo("", tope_etiquetas())?,
            );
            eventos::hecho(
                aviso,
                id_cmd,
                if idioma::ingles() {
                    format!("{} tagged", n_en(tocados, "item", "items"))
                } else {
                    format!(
                        "{tocados} elemento{} etiquetado{}",
                        plural(tocados),
                        plural(tocados)
                    )
                },
            );
        }

        Comando::Nota { id, texto } => {
            let titulo = if texto.trim().is_empty() {
                t("borrar la nota", "delete the note")
            } else {
                t("escribir una nota", "write a note")
            };
            en_lote(
                lib,
                std::slice::from_ref(id),
                id_cmd,
                aviso,
                vista,
                titulo,
                Toca::nota(),
                |_| Parche::nota(texto),
            )?;
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::Renombrar { id, nombre } => {
            if nombre.trim().is_empty() {
                return Err(Error::Invalid(
                    t(
                        "un elemento sin nombre no se encuentra",
                        "an item without a name can't be found",
                    )
                    .into(),
                ));
            }
            en_lote(
                lib,
                std::slice::from_ref(id),
                id_cmd,
                aviso,
                vista,
                t("renombrar", "rename"),
                Toca::nombre(),
                |_| Parche::nombre(nombre),
            )?;
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::VigilarCarpeta { ruta, carpeta, enlazar } => {
            if let Some(c) = carpeta {
                if !lib.folders().existe(c) {
                    return Err(Error::Invalid(no_existe_carpeta(c)));
                }
            }
            let id = if *enlazar {
                let id = grimorio_core::vigiladas::anadir_enlazada(lib, ruta, carpeta.as_deref())?;
                // La carpeta que la refleja ya está en la barra lateral antes
                // de que entre nada.
                eventos::carpetas(aviso, lib);
                id
            } else {
                grimorio_core::vigiladas::anadir(lib.root(), ruta, carpeta.as_deref())?
            };
            eventos::vigiladas(aviso, lib);
            let msg = if idioma::ingles() {
                format!("linked {ruta}")
            } else {
                format!("vinculada {ruta}")
            };
            eventos::hecho_con_id(aviso, id_cmd, msg, id);
        }

        Comando::DejarDeVigilar { id } => {
            let enlazada = grimorio_core::vigiladas::cargar(lib.root())?
                .iter()
                .any(|v| v.id == *id && v.enlazada);
            let a = Mutex::new(*aviso);
            let fuera = grimorio_core::vigiladas::desenlazar(lib, id, &|hechos, total| {
                if let Ok(av) = a.lock() {
                    eventos::progreso(&av, id_cmd, t("quitar la carpeta enlazada", "remove the referenced folder"), hechos, total);
                }
            })?;
            eventos::vigiladas(aviso, lib);
            let msg = if !enlazada {
                t(
                    "carpeta desvinculada; lo que ya entró se queda",
                    "folder unlinked; what was already imported stays",
                )
                .to_string()
            } else {
                let q = consulta_actual(vista);
                republicar(lib, q, id_cmd, aviso, vista)?;
                eventos::carpetas(aviso, lib);
                if idioma::ingles() {
                    format!("folder unreferenced: {fuera} items to the trash (the files on disk stay)")
                } else {
                    format!("carpeta desenlazada: {fuera} a la papelera (los archivos del disco siguen ahí)")
                }
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::ImportarVigilada { id, rutas, hasta } => {
            let todas = grimorio_core::vigiladas::cargar(lib.root())?;
            // Si se dejó de vigilar mientras tanto, lo encontrado no entra.
            let Some(v) = todas.into_iter().find(|v| v.id == *id) else {
                return Ok(());
            };
            // La carpeta de destino puede haberse borrado: entonces entra suelto.
            let carpeta = v.carpeta.filter(|c| lib.folders().existe(c));
            let importar = Comando::Importar {
                rutas: rutas.clone(),
                carpeta,
                etiquetas: Vec::new(),
                origen: None,
                mover: false,
                copiar: true,
                etiqueta: None,
                contar_papelera: true,
            };
            ejecutar(lib, &importar, id_cmd, aviso, vista)?;
            grimorio_core::vigiladas::marcar(lib.root(), id, *hasta)?;
            eventos::vigiladas(aviso, lib);
        }

        Comando::SincronizarEnlazada { id, rutas } => {
            let archivos: Vec<PathBuf> = rutas.iter().map(PathBuf::from).collect();
            let a = Mutex::new(*aviso);
            // Lo que va entrando se enseña por el camino, como mucho un par
            // de veces por segundo: rehacer la vista cuesta, y la galería
            // tiene que poder pintar entre una y otra.
            let mut ultima = std::time::Instant::now();
            let mut entraron = |lib: &mut Library| {
                if ultima.elapsed() < std::time::Duration::from_millis(700) {
                    return;
                }
                ultima = std::time::Instant::now();
                let q = consulta_actual(vista);
                let _ = republicar(lib, q, id_cmd, aviso, vista);
                eventos::carpetas(aviso, lib);
            };
            let s = grimorio_core::vigiladas::sincronizar_con(
                lib,
                id,
                &archivos,
                &move |hechos, total| {
                    if let Ok(av) = a.lock() {
                        eventos::progreso(&av, id_cmd, t("leer la carpeta enlazada", "read the linked folder"), hechos, total);
                    }
                },
                &mut entraron,
            )?;
            // Lo que no hizo nada no repinta nada: esto llega cada vez que algo
            // cambia en el disco, y casi siempre es poco.
            if s.algo() {
                let q = consulta_actual(vista);
                republicar(lib, q, id_cmd, aviso, vista)?;
                eventos::carpetas(aviso, lib);
                eventos::vigiladas(aviso, lib);
                eventos::hecho(aviso, id_cmd, resumen_sincronia(&s));
            }
        }

        Comando::ImportarEagle { ruta } => {
            let a = Mutex::new(*aviso);
            let inf = grimorio_core::eagle::importar(lib, &PathBuf::from(ruta), &move |hechos, total| {
                if let Ok(av) = a.lock() {
                    eventos::progreso(&av, id_cmd, t("importar de Eagle", "import from Eagle"), hechos, total);
                }
            })?;
            let q = consulta_actual(vista);
            republicar(lib, q, id_cmd, aviso, vista)?;
            eventos::carpetas(aviso, lib);
            eventos::etiquetas(
                aviso,
                id_cmd,
                lib.index().tags_con_prefijo("", tope_etiquetas())?,
            );
            eventos::registro(aviso, lib);
            let mut msg = resumen_import(&inf.importacion);
            if !inf.ilegibles.is_empty() {
                let n = inf.ilegibles.len();
                msg.push_str(&if idioma::ingles() {
                    format!(" · {n} unreadable in Eagle")
                } else {
                    format!(" · {n} que no se pueden leer en Eagle")
                });
            }
            // Lo que se queda allí se dice con nombre: «3 sin soporte» no le
            // sirve a quien va a borrar su biblioteca de Eagle.
            if !inf.sin_soporte.is_empty() {
                let cuales: Vec<String> = inf.sin_soporte.iter().map(|(e, n)| format!("{n} {e}")).collect();
                msg.push_str(&format!(" · {}: {}", t("se quedan en Eagle", "left in Eagle"), cuales.join(", ")));
            }
            if inf.sin_ficha > 0 {
                let n = inf.sin_ficha;
                msg.push_str(&if idioma::ingles() {
                    format!(" · {n} without tags (damaged in Eagle)")
                } else {
                    format!(" · {n} sin etiquetas (ficha dañada en Eagle)")
                });
            }
            if inf.inteligentes > 0 {
                let n = inf.inteligentes;
                msg.push_str(&if idioma::ingles() {
                    format!(" · {} not imported", n_en(n, "smart folder", "smart folders"))
                } else {
                    format!(" · {n} carpeta{0} inteligente{0} sin traer", plural(n))
                });
            }
            eventos::grupos(aviso, lib);
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::TraerDeOtra {
            origen,
            ids,
            carpeta,
        } => {
            let raiz = PathBuf::from(origen);
            if raiz.as_path() == lib.root() {
                return Ok(());
            }
            // Los de allí, leídos de su `item.json`: es la verdad, y leerlo no
            // necesita el cerrojo de esa biblioteca.
            let mut de_alli: std::collections::HashMap<String, Item> = Default::default();
            let mut rutas = Vec::new();
            for id in ids {
                let json = grimorio_core::item::shard_dir(&raiz.join("items"), id).join("item.json");
                let Ok(it) = Item::read(&json) else { continue };
                rutas.push(
                    grimorio_core::library::original_en(&raiz, &it)
                        .to_string_lossy()
                        .into_owned(),
                );
                de_alli.insert(it.hash.clone(), it);
            }
            if rutas.is_empty() {
                return Err(Error::Invalid(
                    t(
                        "no encuentro eso en la otra biblioteca",
                        "can't find that in the other library",
                    )
                    .to_string(),
                ));
            }
            // Lo que ya estaba aquí no se toca: se salta como cualquier
            // repetido, y su nombre y sus etiquetas siguen siendo los de aquí.
            let habia = lib.index().ids_por_hash()?;
            let importar = Comando::Importar {
                rutas,
                carpeta: carpeta.clone(),
                etiquetas: Vec::new(),
                origen: None,
                mover: false,
                copiar: true,
                etiqueta: None,
                contar_papelera: false,
            };
            ejecutar(lib, &importar, id_cmd, aviso, vista)?;
            // Entró como «original.jpg» y sin nada: se le pone lo suyo.
            let ahora = lib.index().ids_por_hash()?;
            let mut puestos = 0;
            for (hash, alli) in &de_alli {
                if habia.contains_key(hash) {
                    continue;
                }
                let Some(id) = ahora.get(hash) else { continue };
                let mut it = lib.load_item(id)?;
                it.name = alli.name.clone();
                for t in &alli.tags {
                    if !it.tags.contains(t) {
                        it.tags.push(t.clone());
                    }
                }
                it.stars = alli.stars;
                it.note = alli.note.clone();
                it.source = alli.source.clone().or(it.source.take());
                it.adult = alli.adult;
                it.rotation = alli.rotation;
                it.mirror = alli.mirror;
                it.marks = alli.marks.clone();
                lib.save_item(&it)?;
                puestos += 1;
            }
            if puestos > 0 {
                let q = consulta_actual(vista);
                republicar(lib, q, id_cmd, aviso, vista)?;
                eventos::etiquetas(
                    aviso,
                    id_cmd,
                    lib.index().tags_con_prefijo("", tope_etiquetas())?,
                );
            }
        }

        Comando::Reordenar {
            id,
            carpeta,
            antes,
            despues,
        } => {
            let ctx = carpeta.clone().unwrap_or_default();
            let nuevas = posiciones_al_mover(lib, &ctx, id, antes.as_deref(), despues.as_deref())?;
            if nuevas.is_empty() {
                return Ok(());
            }
            let ids: Vec<String> = nuevas.keys().cloned().collect();
            en_lote(
                lib,
                &ids,
                id_cmd,
                aviso,
                vista,
                t("cambiar el orden", "change the order"),
                Toca::orden(),
                |it| {
                    let mut mapa = it.orden.clone();
                    if let Some(p) = nuevas.get(&it.id) {
                        mapa.insert(ctx.clone(), *p);
                    }
                    Parche::orden(mapa)
                },
            )?;
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::TodasEtiquetas => {
            eventos::todas_etiquetas(aviso, lib);
            eventos::grupos(aviso, lib);
        }

        Comando::RenombrarEtiqueta { vieja, nueva } => {
            let nueva = nueva.trim();
            if nueva.is_empty() || nueva == vieja {
                return Err(Error::Invalid(t("hace falta un nombre nuevo", "a new name is needed").into()));
            }
            let ids = ids_con_etiqueta(lib, vieja)?;
            let titulo = if idioma::ingles() {
                format!("rename «{vieja}» to «{nueva}»")
            } else {
                format!("renombrar «{vieja}» a «{nueva}»")
            };
            let (tocados, _) = en_lote(lib, &ids, id_cmd, aviso, vista, &titulo, Toca::etiquetas(), |it| {
                let mut v: Vec<String> = Vec::with_capacity(it.tags.len());
                for t in &it.tags {
                    let t = if t == vieja { nueva } else { t.as_str() };
                    if !v.iter().any(|x| x == t) {
                        v.push(t.to_string());
                    }
                }
                Parche::etiquetas(v)
            })?;
            grimorio_core::grupos::renombrar_etiqueta(lib.root(), vieja, nueva)?;
            eventos::grupos(aviso, lib);
            eventos::etiquetas(aviso, id_cmd, lib.index().tags_con_prefijo("", tope_etiquetas())?);
            eventos::todas_etiquetas(aviso, lib);
            let msg = if idioma::ingles() {
                format!("«{vieja}» → «{nueva}» on {tocados}")
            } else {
                format!("«{vieja}» → «{nueva}» en {tocados}")
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::BorrarEtiqueta { nombre } => {
            let ids = ids_con_etiqueta(lib, nombre)?;
            let titulo = if idioma::ingles() {
                format!("remove «{nombre}» from everything")
            } else {
                format!("quitar «{nombre}» de todo")
            };
            let (tocados, _) = en_lote(lib, &ids, id_cmd, aviso, vista, &titulo, Toca::etiquetas(), |it| {
                Parche::etiquetas(it.tags.iter().filter(|t| *t != nombre).cloned().collect())
            })?;
            grimorio_core::grupos::quitar_etiqueta(lib.root(), nombre)?;
            eventos::grupos(aviso, lib);
            eventos::etiquetas(aviso, id_cmd, lib.index().tags_con_prefijo("", tope_etiquetas())?);
            eventos::todas_etiquetas(aviso, lib);
            let msg = if idioma::ingles() {
                format!("«{nombre}» removed from {tocados}")
            } else {
                format!("«{nombre}» quitada de {tocados}")
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::CrearGrupo { nombre, color } => {
            let id = grimorio_core::grupos::crear(lib.root(), nombre, color)?;
            eventos::grupos(aviso, lib);
            let msg = if idioma::ingles() {
                format!("group «{}» created", nombre.trim())
            } else {
                format!("grupo «{}» creado", nombre.trim())
            };
            eventos::hecho_con_id(aviso, id_cmd, msg, id);
        }
        Comando::RenombrarGrupo { id, nombre } => {
            grimorio_core::grupos::renombrar(lib.root(), id, nombre)?;
            eventos::grupos(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }
        Comando::ColorGrupo { id, color } => {
            grimorio_core::grupos::colorear(lib.root(), id, color)?;
            eventos::grupos(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }
        Comando::BorrarGrupo { id } => {
            grimorio_core::grupos::borrar(lib.root(), id)?;
            eventos::grupos(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }
        Comando::AgruparEtiqueta { etiqueta, grupo } => {
            grimorio_core::grupos::agrupar(lib.root(), etiqueta, grupo.as_deref())?;
            eventos::grupos(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::RenombrarEnLote { ids, patron, inicio } => {
            let orden: std::collections::HashMap<&str, u64> = ids
                .iter()
                .enumerate()
                .map(|(i, id)| (id.as_str(), *inicio + i as u64))
                .collect();
            let titulo = if idioma::ingles() {
                format!("rename {}", n_en(ids.len(), "item", "items"))
            } else {
                format!("renombrar {} elemento{}", ids.len(), plural(ids.len()))
            };
            let (tocados, _) = en_lote(
                lib,
                ids,
                id_cmd,
                aviso,
                vista,
                &titulo,
                Toca::nombre(),
                |it| {
                    let n = orden.get(it.id.as_str()).copied().unwrap_or(*inicio);
                    Parche::nombre(&grimorio_core::patron::aplicar(
                        patron,
                        &it.name,
                        n,
                        it.imported_at_ms(),
                    ))
                },
            )?;
            eventos::hecho(
                aviso,
                id_cmd,
                if idioma::ingles() {
                    format!("{tocados} renamed")
                } else {
                    format!("{tocados} renombrado{}", plural(tocados))
                },
            );
        }

        Comando::QuitarCopiasExactas => {
            let grupos = lib.index().duplicados(0)?.grupos;
            let mut sobran: Vec<String> = Vec::new();
            for g in grupos.iter().filter(|g| g.exacto) {
                // La que se queda es la más antigua: la que estaba primero.
                let mut con_fecha: Vec<(u64, &String)> = g
                    .ids
                    .iter()
                    .map(|id| {
                        let t = lib.load_item(id).map(|it| it.imported_at_ms()).unwrap_or(u64::MAX);
                        (t, id)
                    })
                    .collect();
                con_fecha.sort();
                sobran.extend(con_fecha.iter().skip(1).map(|(_, id)| (*id).clone()));
            }
            if sobran.is_empty() {
                eventos::hecho(aviso, id_cmd, t("no hay copias exactas", "no exact copies").to_string());
                return Ok(());
            }
            let titulo = if idioma::ingles() {
                format!("remove {}", n_en(sobran.len(), "exact copy", "exact copies"))
            } else {
                format!("quitar {} copia{} exacta{}", sobran.len(), plural(sobran.len()), plural(sobran.len()))
            };
            let (tocados, _) = en_lote(
                lib,
                &sobran,
                id_cmd,
                aviso,
                vista,
                &titulo,
                Toca::papelera(),
                |_| Parche::papelera(true),
            )?;
            eventos::carpetas(aviso, lib);
            eventos::hecho(
                aviso,
                id_cmd,
                if idioma::ingles() {
                    format!("{} to the trash (can be undone)", n_en(tocados, "copy", "copies"))
                } else {
                    format!("{tocados} copia{} a la papelera (se puede deshacer)", plural(tocados))
                },
            );
        }

        Comando::Papelera {
            ids,
            dentro,
            con_versiones,
        } => {
            let titulo = if *dentro {
                t("mandar a la papelera", "move to the trash")
            } else {
                t("sacar de la papelera", "restore from the trash")
            };
            // Tirar algo lo saca de lo que se está mirando, así que la vista se
            // rehace aunque sea un solo elemento: dejarlo en la malla sería
            // enseñar algo que ya no está ahí.
            let menudo = ids.len() <= LOTE_MENUDO;
            let a = Mutex::new(*aviso);
            let (tocados, ilegibles) =
                lib.tirar_pilas(ids, *dentro, *con_versiones, &|hechos, total| {
                    if !menudo {
                        if let Ok(av) = a.lock() {
                            eventos::progreso(&av, id_cmd, titulo, hechos, total);
                        }
                    }
                })?;
            avisar(lib, ids, id_cmd, aviso, vista, Toca::papelera(), ilegibles)?;
            eventos::carpetas(aviso, lib);
            eventos::hecho(
                aviso,
                id_cmd,
                match (*dentro, idioma::ingles()) {
                    (true, true) => format!("{tocados} to the trash"),
                    (true, false) => format!("{tocados} a la papelera"),
                    (false, true) => format!("{tocados} restored"),
                    (false, false) => format!("{tocados} recuperado{}", plural(tocados)),
                },
            );
        }

        Comando::Apilar { principal, ids } => {
            let n = lib.apilar(principal, ids)?;
            pila_cambiada(lib, principal, id_cmd, aviso, vista)?;
            let msg = if idioma::ingles() {
                format!("{} in the stack", n_en(n, "version", "versions"))
            } else {
                format!("{n} versi{} en la pila", if n == 1 { "ón" } else { "ones" })
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::Desapilar { ids } => {
            let n = lib.desapilar(ids)?;
            let foco = ids.first().cloned().unwrap_or_default();
            pila_cambiada(lib, &foco, id_cmd, aviso, vista)?;
            let msg = if idioma::ingles() {
                format!("{n} out of the stack")
            } else {
                format!("{n} fuera de la pila")
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::HacerPrincipal { id } => {
            lib.hacer_principal(id)?;
            // Ahora sale en la galería: que se le vea que no tiene fondo.
            let nueva = import::revisar_cara(lib, id).unwrap_or(false);
            pila_cambiada(lib, id, id_cmd, aviso, vista)?;
            if nueva {
                eventos::lienzo_cara(aviso, id);
            }
            eventos::hecho(aviso, id_cmd, t("ahora es la principal", "now it's the main one").to_string());
        }

        Comando::CrearVersion { id, receta } => {
            let nuevo = lib.crear_version(id, receta)?;
            let v = lib.load_item(&nuevo)?;
            let fuente = lib.load_item(id)?;
            pila_cambiada(lib, id, id_cmd, aviso, vista)?;
            // Pasa con lo que ya venía muy comprimido: reducirlo con más
            // calidad de la que tenía puede pesar más. Se dice, no se esconde:
            // la versión se queda, por si es lo que se quería.
            let mensaje = if idioma::ingles() {
                if v.size >= fuente.size {
                    format!(
                        "version created: {}, heavier than the original ({}); try lower quality or a smaller side",
                        humano(v.size),
                        humano(fuente.size)
                    )
                } else {
                    format!("version created: {} (the original, {})", humano(v.size), humano(fuente.size))
                }
            } else if v.size >= fuente.size {
                format!(
                    "versión creada: {}, pesa más que el original ({}); prueba con menos calidad o menos lado",
                    humano(v.size),
                    humano(fuente.size)
                )
            } else {
                format!("versión creada: {} (el original, {})", humano(v.size), humano(fuente.size))
            };
            eventos::hecho_con_id(aviso, id_cmd, mensaje, nuevo);
        }

        Comando::EstimarVersion { id, receta } => {
            let e = lib.estimar_version(id, receta)?;
            eventos::estimacion(aviso, id_cmd, id, &e);
        }

        Comando::AnadirVersion {
            id,
            ruta,
            recorte,
            tramo,
            fotograma,
            vista: hecha,
            suelto,
        } => {
            let formato = std::path::Path::new(ruta)
                .extension()
                .and_then(|e| e.to_str())
                .unwrap_or("png")
                .to_ascii_lowercase();
            let receta = grimorio_core::Receta {
                formato,
                calidad: 100,
                lado: 0,
                recorte: recorte.clone(),
                tramo: *tramo,
                fotograma: *fotograma,
                vista: *hecha,
            };
            let archivo = std::path::Path::new(ruta);
            if *suelto {
                let nuevo = lib.anadir_suelto(id, archivo, &receta)?;
                let v = lib.load_item(&nuevo)?;
                // Un elemento más en la vista, y en los números de la barra.
                let q = consulta_actual(vista);
                republicar(lib, q, id_cmd, aviso, vista)?;
                eventos::carpetas(aviso, lib);
                eventos::registro(aviso, lib);
                let que = if fotograma.is_some() {
                    t("fotograma guardado", "frame saved")
                } else {
                    t("recortado aparte", "trimmed as a new item")
                };
                eventos::hecho_con_id(aviso, id_cmd, format!("{que}: {}", humano(v.size)), nuevo);
                return Ok(());
            }
            let nuevo = lib.anadir_version(id, archivo, &receta)?;
            let v = lib.load_item(&nuevo)?;
            pila_cambiada(lib, id, id_cmd, aviso, vista)?;
            let que = if recorte.is_some() {
                t("fondo quitado", "background removed")
            } else if tramo.is_some() {
                t("recortado", "trimmed")
            } else {
                t("versión añadida", "version added")
            };
            eventos::hecho_con_id(aviso, id_cmd, format!("{que}: {}", humano(v.size)), nuevo);
        }

        Comando::ApilarGrupos { grupos } => {
            let grupos: Vec<(String, Vec<String>)> = grupos
                .iter()
                .map(|g| (g.principal.clone(), g.ids.clone()))
                .collect();
            let n = lib.apilar_grupos(&grupos)?;
            let foco = grupos.first().map(|g| g.0.clone()).unwrap_or_default();
            pila_cambiada(lib, &foco, id_cmd, aviso, vista)?;
            let msg = if idioma::ingles() {
                format!("{} in their stack", n_en(n, "version", "versions"))
            } else {
                format!("{n} versi{} en su pila", if n == 1 { "ón" } else { "ones" })
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::Girar { ids, grados } => {
            let (tocados, _) = en_lote(
                lib,
                ids,
                id_cmd,
                aviso,
                vista,
                t("girar", "rotate"),
                Toca::giro(),
                |_| Parche::giro(*grados),
            )?;
            let msg = match (tocados == 1, idioma::ingles()) {
                (true, true) => "rotated".to_string(),
                (true, false) => "girada".to_string(),
                (false, true) => format!("{tocados} rotated"),
                (false, false) => format!("{tocados} giradas"),
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::Voltear { ids } => {
            let (tocados, _) = en_lote(
                lib,
                ids,
                id_cmd,
                aviso,
                vista,
                t("voltear", "flip"),
                Toca::giro(),
                |it| Parche::espejo(!it.mirror),
            )?;
            let msg = match (tocados == 1, idioma::ingles()) {
                (true, true) => "flipped".to_string(),
                (true, false) => "volteada".to_string(),
                (false, true) => format!("{tocados} flipped"),
                (false, false) => format!("{tocados} volteadas"),
            };
            eventos::hecho(aviso, id_cmd, msg);
        }

        Comando::Marcas { id, lista } => {
            en_lote(
                lib,
                std::slice::from_ref(id),
                id_cmd,
                aviso,
                vista,
                t("cambiar las marcas", "change the markers"),
                Toca::default(),
                |_| Parche::marcas(lista.clone()),
            )?;
            if let Ok(it) = lib.load_item(id) {
                eventos::ficha(aviso, id_cmd, lib, &it);
            }
        }

        Comando::Adulto { ids, si } => {
            let titulo = if *si {
                t("marcar como +18", "mark as 18+")
            } else {
                t("quitar la marca de +18", "remove the 18+ mark")
            };
            let (tocados, _) = en_lote(
                lib,
                ids,
                id_cmd,
                aviso,
                vista,
                titulo,
                Toca::adulto(),
                |_| Parche::adulto(*si),
            )?;
            // El recuento de +18 viaja con las carpetas, y de él cuelga el
            // botón del modo seguro. Sin esto, marcar el primero no lo hacía
            // aparecer y desmarcar el último no lo quitaba hasta reiniciar.
            eventos::carpetas(aviso, lib);
            eventos::hecho(
                aviso,
                id_cmd,
                match (*si, idioma::ingles()) {
                    (true, true) => format!("{tocados} marked"),
                    (true, false) => format!("{tocados} marcado{}", plural(tocados)),
                    (false, true) => format!("{tocados} unmarked"),
                    (false, false) => format!("{tocados} sin marcar"),
                },
            );
        }

        Comando::VaciarPapelera => {
            // Lo enlazado que sigue en el disco no tiene que volver a entrar.
            grimorio_core::vigiladas::apartar(lib, &lib.index().ids_en_papelera()?)?;
            let a = Mutex::new(*aviso);
            let n = lib.vaciar_papelera(&|hechos, total| {
                if let Ok(av) = a.lock() {
                    eventos::progreso(&av, id_cmd, t("vaciar la papelera", "empty the trash"), hechos, total);
                }
            })?;
            let q = consulta_actual(vista);
            republicar(lib, q, id_cmd, aviso, vista)?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, borrados_para_siempre(n));
        }

        Comando::BorrarParaSiempre { ids } => {
            let tirados: std::collections::HashSet<String> =
                lib.index().ids_en_papelera()?.into_iter().collect();
            let elegidos: Vec<String> = ids.iter().filter(|i| tirados.contains(*i)).cloned().collect();
            grimorio_core::vigiladas::apartar(lib, &elegidos)?;
            let v = lib.borrar_para_siempre(ids, &|_, _| {})?;
            let q = consulta_actual(vista);
            republicar(lib, q, id_cmd, aviso, vista)?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            if let Some((_, motivo)) = v.fallos.first() {
                let msg = if idioma::ingles() {
                    format!("could not delete: {motivo}")
                } else {
                    format!("no se pudo borrar: {motivo}")
                };
                eventos::error(aviso, id_cmd, &msg);
            }
            eventos::hecho(aviso, id_cmd, borrados_para_siempre(v.borrados));
        }

        Comando::Deshacer | Comando::Rehacer => {
            let atras = matches!(cmd, Comando::Deshacer);
            let a = Mutex::new(*aviso);
            let que = match (atras, idioma::ingles()) {
                (true, true) => "undo",
                (true, false) => "deshacer",
                (false, true) => "redo",
                (false, false) => "rehacer",
            };
            let progreso = |hechos: usize, total: usize| {
                if let Ok(av) = a.lock() {
                    eventos::progreso(&av, id_cmd, que, hechos, total);
                }
            };
            let titulo = if atras {
                lib.deshacer(&progreso)?
            } else {
                lib.rehacer(&progreso)?
            };
            match titulo {
                Some(op) => {
                    // Se aplica la misma regla que en cualquier otro cambio, y
                    // por el mismo motivo: deshacer una estrella en una
                    // biblioteca de cien mil no puede costar una consulta
                    // entera solo porque la haya pedido el menú de deshacer.
                    let parches = if atras { &op.antes } else { &op.despues };
                    let toca = Toca::de(parches);
                    let arbol = op.carpetas_antes.is_some();
                    let q = consulta_actual(vista);
                    if arbol || parches.len() > LOTE_MENUDO || cambia_la_vista(&q, toca) {
                        republicar(lib, q, id_cmd, aviso, vista)?;
                    } else {
                        for (id, _) in parches {
                            if let Ok(item) = lib.load_item(id) {
                                eventos::item(aviso, id_cmd, &item);
                            }
                        }
                    }
                    if arbol || toca.carpetas || toca.adulto || toca.papelera || toca.pila {
                        eventos::carpetas(aviso, lib);
                    }
                    if toca.etiquetas {
                        eventos::etiquetas(
                            aviso,
                            id_cmd,
                            lib.index().tags_con_prefijo("", tope_etiquetas())?,
                        );
                    }
                    eventos::hecho(
                        aviso,
                        id_cmd,
                        format!(
                            "{}: {}",
                            if atras { t("deshecho", "undone") } else { t("rehecho", "redone") },
                            op.titulo
                        ),
                    );
                }
                None => {
                    let msg = if idioma::ingles() {
                        format!("nothing to {que}")
                    } else {
                        format!("no hay nada que {que}")
                    };
                    eventos::hecho(aviso, id_cmd, msg)
                }
            }
            eventos::registro(aviso, lib);
        }

        Comando::Etiquetas { prefijo, tope } => {
            let lista = lib
                .index()
                .tags_con_prefijo(prefijo, (*tope).clamp(1, 500))?;
            eventos::etiquetas(aviso, id_cmd, lista);
        }

        Comando::Importar {
            rutas,
            carpeta,
            etiquetas,
            origen,
            mover,
            copiar,
            etiqueta,
            contar_papelera,
        } => {
            if let Some(c) = carpeta {
                if !lib.folders().existe(c) {
                    if let Some(e) = etiqueta {
                        eventos::importado_mal(aviso, e, &no_existe_carpeta(c));
                    }
                    return Err(Error::Invalid(no_existe_carpeta(c)));
                }
            }
            let fuentes: Vec<PathBuf> = rutas.iter().map(PathBuf::from).collect();
            let opts = ImportOptions {
                mode: if *mover {
                    grimorio_core::item::OriginMode::Move
                } else if *copiar {
                    grimorio_core::item::OriginMode::Copy
                } else {
                    lib.meta().import_mode
                },
                folder: carpeta.clone(),
                tags: etiquetas.clone(),
                source: origen.clone(),
                contar_papelera: *contar_papelera,
                ..Default::default()
            };
            // El progreso lo llaman los hilos de importación, varios a la vez.
            // El cerrojo no está por rendimiento —son unos pocos avisos por
            // segundo— sino para poder prometer algo concreto al otro lado: el
            // callback puede llegar desde cualquier hilo, pero nunca desde dos
            // a la vez.
            let a = Mutex::new(*aviso);
            let informe = import::import(lib, &fuentes, &opts, &move |hechos, total| {
                if let Ok(av) = a.lock() {
                    eventos::progreso(&av, id_cmd, t("importar", "import"), hechos, total);
                }
            });
            let informe = match informe {
                Ok(i) => i,
                Err(e) => {
                    if let Some(et) = etiqueta {
                        eventos::importado_mal(aviso, et, &e.to_string());
                    }
                    return Err(e);
                }
            };
            if let Some(et) = etiqueta {
                eventos::importado(aviso, lib, et, &informe);
            }
            // Lo contrario de importar es mandar lo importado a la papelera, no
            // borrarlo: deshacer nunca debería poder perder un archivo.
            if !informe.ids.is_empty() {
                let n = informe.ids.len();
                let mut op = Operacion::nueva(if idioma::ingles() {
                    format!("import {}", n_en(n, "item", "items"))
                } else {
                    format!("importar {} elemento{}", n, plural(n))
                });
                for id in &informe.ids {
                    op.antes.push((id.clone(), Parche::papelera(true)));
                    op.despues.push((id.clone(), Parche::papelera(false)));
                }
                lib.anotar(op);
            }
            let q = consulta_actual(vista);
            republicar(lib, q, id_cmd, aviso, vista)?;
            eventos::carpetas(aviso, lib);
            eventos::etiquetas(
                aviso,
                id_cmd,
                lib.index().tags_con_prefijo("", tope_etiquetas())?,
            );
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, resumen_import(&informe));
            eventos::entraron(aviso, &informe.ids);
            // Lo que acaba de entrar y ya estaba en otro peso: se pregunta si
            // apilarlo. Preguntar y no hacerlo solo, porque «casi igual» a
            // veces es un recorte o un retoque que se quiere aparte.
            if !informe.ids.is_empty() {
                let parecidos = lib.index().parecidos(&informe.ids, 3)?;
                if !parecidos.is_empty() {
                    eventos::sugerencia_pila(aviso, lib, &parecidos);
                }
            }
        }

        Comando::Ficha { id } => {
            let it = lib.load_item(id)?;
            eventos::ficha(aviso, id_cmd, lib, &it);
        }

        Comando::EtiquetasDe { ids } => {
            eventos::etiquetas_de(aviso, id_cmd, lib.index().etiquetas_de(ids)?);
        }

        Comando::SugerirEtiquetas { ids } => {
            let lista = grimorio_core::sugerencias::sugerir(lib, ids, 6)?;
            eventos::sugerencias(aviso, id_cmd, ids, &lista);
        }

        Comando::CrearLienzo { nombre, ids, carpeta } => {
            let carpeta = carpeta.as_deref().filter(|c| lib.folders().existe(c));
            let id = grimorio_core::lienzo::crear(lib, nombre, ids, carpeta)?;
            let q = consulta_actual(vista);
            republicar(lib, q, id_cmd, aviso, vista)?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho_con_id(aviso, id_cmd, String::new(), id);
        }

        Comando::AbrirLienzo { id } => {
            let piezas = grimorio_core::lienzo::piezas(lib, id)?;
            let ids: Vec<String> = piezas.iter().filter_map(|p| p.id.clone()).collect();
            eventos::lienzo(aviso, lib, id, &piezas, &ids);
        }

        Comando::GuardarLienzo { id, piezas, cara } => {
            grimorio_core::lienzo::guardar(lib, id, piezas.clone(), *cara)?;
            if *cara {
                let q = consulta_actual(vista);
                republicar(lib, q, id_cmd, aviso, vista)?;
                eventos::item(aviso, id_cmd, &lib.load_item(id)?);
                eventos::lienzo_cara(aviso, id);
            }
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::AnadirALienzo { id, ids } => {
            let n = grimorio_core::lienzo::anadir(lib, id, ids)?;
            let q = consulta_actual(vista);
            republicar(lib, q, id_cmd, aviso, vista)?;
            eventos::lienzo_cara(aviso, id);
            let nombre = lib.load_item(id)?.name;
            eventos::hecho(
                aviso,
                id_cmd,
                match (n, idioma::ingles()) {
                    (0, true) => format!("already in «{nombre}»"),
                    (0, false) => format!("ya estaba en «{nombre}»"),
                    (_, true) => format!("{} added to «{nombre}»", n_en(n, "item", "items")),
                    (_, false) => format!("{n} añadido{} a «{nombre}»", plural(n)),
                },
            );
        }

        Comando::PiezasDe { ids } => eventos::lienzo(aviso, lib, "", &[], ids),

        Comando::BuscarPanel { texto, tope } => {
            let base = Query { limit: *tope, ..Default::default() };
            let (q, _) = filtro::parsear(texto, base);
            let ids: Vec<String> = lib.index().search(&Query { limit: *tope, ..q })?.into_iter().map(|h| h.id).collect();
            eventos::panel(aviso, lib, "biblioteca", &ids);
        }

        Comando::Parecidas { ids, tope } => {
            let v = grimorio_core::huellas::parecidas(lib, ids, *tope)?;
            eventos::panel(aviso, lib, "parecidas", &v);
        }

        Comando::HuellasPendientes { ids, tope } => {
            let v = grimorio_core::huellas::por_mirar(lib, ids, *tope)?;
            eventos::huellas(aviso, &v);
        }

        Comando::GuardarHuellas { lista } => {
            grimorio_core::huellas::guardar(lib, lista)?;
        }

        Comando::AplicarPropuestas { lista } => {
            let por_id: std::collections::HashMap<&str, &Propuesta> =
                lista.iter().map(|p| (p.id.as_str(), p)).collect();
            let ids: Vec<String> = lista.iter().map(|p| p.id.clone()).collect();
            let arbol = lib.folders().clone();
            let (n, _) = en_lote(
                lib,
                &ids,
                id_cmd,
                aviso,
                vista,
                t("aplicar una receta", "apply a recipe"),
                Toca { etiquetas: true, nota: true, carpetas: true, estrellas: true, nombre: true, ..Default::default() },
                |i| {
                    let Some(p) = por_id.get(i.id.as_str()) else { return Parche::default() };
                    let sumar = |hay: &[String], mas: &mut dyn Iterator<Item = &String>| {
                        let mut v = hay.to_vec();
                        for x in mas {
                            if !x.trim().is_empty() && !v.contains(x) {
                                v.push(x.clone());
                            }
                        }
                        (v != hay).then_some(v)
                    };
                    let carpeta = p.carpeta.iter().filter(|c| arbol.existe(c)).cloned().collect::<Vec<_>>();
                    let solas = arbol.etiquetas_solas(&carpeta);
                    Parche {
                        nombre: p.nombre.clone().filter(|n| !n.trim().is_empty()),
                        nota: p.nota.clone(),
                        estrellas: p.estrellas.map(|e| e.min(5)),
                        etiquetas: sumar(&i.tags, &mut p.etiquetas.iter().chain(&solas)),
                        carpetas: sumar(&i.folders, &mut carpeta.iter()),
                        ..Default::default()
                    }
                },
            )?;
            eventos::carpetas(aviso, lib);
            eventos::etiquetas(aviso, id_cmd, lib.index().tags_con_prefijo("", tope_etiquetas())?);
            eventos::hecho(
                aviso,
                id_cmd,
                if idioma::ingles() { format!("recipe applied to {}", n_en(n, "item", "items")) }
                else { format!("receta aplicada a {n} elemento{}", plural(n)) },
            );
        }

        Comando::EtiquetasCarpeta { id, etiquetas } => {
            lib.tag_folder(id, etiquetas)?;
            eventos::carpetas(aviso, lib);
            eventos::registro(aviso, lib);
            eventos::hecho(aviso, id_cmd, String::new());
        }

        Comando::Aplanar { id } => {
            let ruta = lib.aplanar(&id)?;
            eventos::aplanado(aviso, &id, &ruta.to_string_lossy());
        }

        Comando::RevisarCara { id } => {
            if import::revisar_cara(lib, id)? {
                // La ficha, de la que manda: es la que mira el visor, y con la
                // de la versión se quedaba un momento sin pila.
                let principal = lib.principal_de(id)?;
                pila_cambiada(lib, &principal, id_cmd, aviso, vista)?;
                eventos::lienzo_cara(aviso, id);
            }
        }

        Comando::RehacerCaras {} => {
            let ids = import::sin_cara(lib)?;
            let total = ids.len();
            // De pocas en pocas, para que se vea avanzar.
            for (k, tanda) in ids.chunks(8).enumerate() {
                import::refrescar(lib, tanda)?;
                eventos::progreso(aviso, id_cmd, t("rehacer miniaturas", "redo thumbnails"), (k * 8 + tanda.len()).min(total), total);
            }
            let quedan = import::sin_cara(lib)?.len();
            let n = total - quedan;
            if n > 0 {
                let q = consulta_actual(vista);
                republicar(lib, q, id_cmd, aviso, vista)?;
                for id in &ids {
                    eventos::lienzo_cara(aviso, id);
                }
            }
            eventos::hecho(
                aviso,
                id_cmd,
                if idioma::ingles() { format!("{} redone, {quedan} still without one", n_en(n, "thumbnail", "thumbnails")) }
                else { format!("{n} miniatura{} rehecha{}, {quedan} siguen sin ella", plural(n), plural(n)) },
            );
        }

        Comando::ListaLienzos {} => {
            let q = Query {
                familias: vec![grimorio_core::Familia::Lienzo],
                limit: 200,
                ..Default::default()
            };
            let hay = lib.index().search(&q)?;
            eventos::lienzos(aviso, hay.into_iter().map(|h| (h.id, h.name)));
        }

        Comando::LeerGeneracion { ids } => {
            let todos = ids.is_empty();
            let ids: Vec<String> = if todos {
                lib.index().search(&Query { limit: usize::MAX >> 1, ..Default::default() })?
                    .into_iter()
                    .map(|h| h.id)
                    .collect()
            } else {
                ids.clone()
            };
            // Primero se mira y luego se escribe: la mayoría no dice nada, y
            // pasarlas por el lote sería apuntar un cambio que no cambia.
            let notas = grimorio_core::generada::notas(lib, &ids);
            if !notas.is_empty() {
                let con: Vec<String> = ids.into_iter().filter(|id| notas.contains_key(id)).collect();
                en_lote(
                    lib,
                    &con,
                    id_cmd,
                    aviso,
                    vista,
                    t("apuntar cómo se generó", "note how it was generated"),
                    Toca::nota(),
                    |i| notas.get(&i.id).map(|n| Parche::nota(n)).unwrap_or_default(),
                )?;
            }
            // Al importar no se dice nada si no había nada: nadie lo ha pedido.
            let n = notas.len();
            let mensaje = match (n, todos) {
                (0, false) => String::new(),
                (0, true) if idioma::ingles() => "no image says how it was generated".into(),
                (0, true) => "ninguna imagen dice cómo se generó".into(),
                _ if idioma::ingles() => format!("prompt saved in the note of {}", n_en(n, "image", "images")),
                _ => format!("prompt apuntado en la nota de {n} {}", if n == 1 { "imagen" } else { "imágenes" }),
            };
            eventos::hecho(aviso, id_cmd, mensaje);
        }

        Comando::AbrirFuera { id } => {
            let item = lib.load_item(id)?;
            let ruta = lib.original_path(&item);
            if !ruta.exists() {
                return Err(Error::Invalid(if idioma::ingles() {
                    format!("the original file is not at {}", ruta.display())
                } else {
                    format!("el archivo original no está en {}", ruta.display())
                }));
            }
            grimorio_core::externo::abrir_fuera(&ruta).map_err(|e| {
                Error::Invalid(if idioma::ingles() {
                    format!("couldn't open it with the system app: {e}")
                } else {
                    format!("no pude abrirlo con el programa del sistema: {e}")
                })
            })?;
            eventos::hecho(aviso, id_cmd, String::new());
        }
    }
    Ok(())
}

/// Cuántos elementos caben en un cambio antes de dejar de avisar de uno en uno.
///
/// Por debajo de esto sale un evento por elemento con su estado nuevo, y la
/// interfaz lo pinta sin volver a consultar nada. Por encima, cien mil eventos
/// ahogarían el hilo de interfaz, así que se manda progreso y al final se
/// republica la vista de una vez: una consulta de ochenta y cinco milisegundos
/// es mucho para una estrella y muy poco para diez mil.
const LOTE_MENUDO: usize = 64;

/// Qué campos toca un cambio. Sirve para una sola decisión, pero es la que
/// separa una interfaz que responde de una que se piensa cada pulsación.
#[derive(Clone, Copy, Default)]
struct Toca {
    papelera: bool,
    adulto: bool,
    giro: bool,
    pila: bool,
    carpetas: bool,
    etiquetas: bool,
    estrellas: bool,
    nombre: bool,
    nota: bool,
    orden: bool,
}

impl Toca {
    fn papelera() -> Toca {
        Toca {
            papelera: true,
            ..Default::default()
        }
    }
    fn carpetas() -> Toca {
        Toca {
            carpetas: true,
            ..Default::default()
        }
    }
    fn etiquetas() -> Toca {
        Toca {
            etiquetas: true,
            ..Default::default()
        }
    }
    fn estrellas() -> Toca {
        Toca {
            estrellas: true,
            ..Default::default()
        }
    }
    fn nombre() -> Toca {
        Toca {
            nombre: true,
            ..Default::default()
        }
    }
    fn nota() -> Toca {
        Toca {
            nota: true,
            ..Default::default()
        }
    }
    fn adulto() -> Toca {
        Toca {
            adulto: true,
            ..Default::default()
        }
    }
    fn giro() -> Toca {
        Toca {
            giro: true,
            ..Default::default()
        }
    }
    fn orden() -> Toca {
        Toca {
            orden: true,
            ..Default::default()
        }
    }

    /// Lo que de verdad cambió, leído de los parches. Lo usa el deshacer, que
    /// no sabe de antemano qué operación le va a tocar revertir.
    fn de(parches: &[(String, Parche)]) -> Toca {
        let mut t = Toca::default();
        for (_, p) in parches {
            t.papelera |= p.papelera.is_some();
            t.carpetas |= p.carpetas.is_some();
            t.etiquetas |= p.etiquetas.is_some();
            t.estrellas |= p.estrellas.is_some();
            t.nombre |= p.nombre.is_some();
            t.nota |= p.nota.is_some();
            t.adulto |= p.adulto.is_some();
            t.giro |= p.giro.is_some() || p.espejo.is_some();
            t.pila |= p.pila.is_some();
            t.orden |= p.orden.is_some();
        }
        t
    }
}

/// ¿Este cambio puede sacar un elemento de lo que se está mirando?
///
/// Si la respuesta es sí hay que rehacer la vista aunque sean tres elementos:
/// dejar en la malla algo que ya no cumple el filtro es enseñar una mentira, y
/// se nota enseguida —quitas la cuarta estrella dentro de «estrellas:>=4» y la
/// foto sigue ahí—. Si es no, basta con avisar de esos elementos, que con cien
/// mil en la vista cuesta mil veces menos que volver a consultar.
fn cambia_la_vista(q: &Query, t: Toca) -> bool {
    // Tirar algo saca de todas las vistas menos de la papelera, y sacarlo de la
    // papelera lo saca de esa. En los dos casos hay que rehacer.
    // Cambiar de pila cambia qué se ve siempre: una versión sale de la malla
    // al entrar en una pila y vuelve al salir.
    t.papelera
        || t.pila
        || (t.carpetas && q.folder.is_some())
        || (t.etiquetas
            && (!q.tags.is_empty()
                || !q.alguna_tag.is_empty()
                || !q.sin_tags.is_empty()
                || q.text.is_some()
                || !q.sin_texto.is_empty()))
        || (t.estrellas
            && (q.min_stars.is_some() || q.max_stars.is_some() || matches!(q.sort, SortBy::StarsDesc | SortBy::StarsAsc)))
        || (t.nombre
            && (q.text.is_some()
                || !q.sin_texto.is_empty()
                || matches!(q.sort, SortBy::NameAsc | SortBy::NameDesc)))
        || (t.nota && (q.text.is_some() || !q.sin_texto.is_empty()))
        // Marcar como +18 solo saca de la vista si se está mirando justo por
        // esa marca. Con el modo seguro puesto no cambia qué se ve, solo cómo
        // se ve, y eso lo resuelve la celda sola.
        || (t.adulto && q.adulto.is_some())
        // Cambiar el orden a mano solo mueve algo si se mira por ese orden.
        || (t.orden && q.sort == SortBy::Manual)
        || q.grupos.iter().flatten().any(|a| cambia_la_vista(a, t))
}

/// Aplica un cambio a varios elementos y avisa de la forma que corresponda.
///
/// El trabajo lo hace el motor del núcleo, que guarda por tandas y mete cada
/// tanda en el índice de una sola vez; aquí solo se decide **cómo se cuenta**:
/// uno a uno con su estado nuevo si son pocos, o progreso y una vista nueva al
/// final si son muchos.
///
/// El título es el que verá la persona en el menú de deshacer, así que se
/// escribe en cristiano —«poner 4 estrellas»— y sirve además de etiqueta para
/// la barra de progreso.
///
/// Devuelve cuántos cambiaron y cuántos no se pudieron leer.
fn en_lote(
    lib: &mut Library,
    ids: &[String],
    id_cmd: u64,
    aviso: &Aviso,
    vista: &Arc<Mutex<Arc<Vista>>>,
    titulo: &str,
    toca: Toca,
    que: impl Fn(&Item) -> Parche + Sync,
) -> Result<(usize, usize)> {
    let menudo = ids.len() <= LOTE_MENUDO;
    // El mismo cerrojo que en la importación, y por el mismo motivo: el aviso
    // lleva un puntero opaco y el motor pide un cierre que se pueda compartir
    // entre hilos. No está por rendimiento, está para poder prometer que dos
    // avisos nunca se solapan.
    let a = Mutex::new(*aviso);
    let (tocados, ilegibles) = lib.editar(ids, titulo, que, &|hechos, total| {
        if !menudo {
            if let Ok(av) = a.lock() {
                eventos::progreso(&av, id_cmd, titulo, hechos, total);
            }
        }
    })?;
    avisar(lib, ids, id_cmd, aviso, vista, toca, ilegibles)?;
    Ok((tocados, ilegibles))
}

/// La mitad de [`en_lote`] que cuenta lo que pasó, para los cambios que no
/// salen de un solo parche por elemento —tirar una pila decide uno distinto
/// para cada miembro— y llaman al motor por su cuenta.
fn avisar(
    lib: &mut Library,
    ids: &[String],
    id_cmd: u64,
    aviso: &Aviso,
    vista: &Arc<Mutex<Arc<Vista>>>,
    toca: Toca,
    ilegibles: usize,
) -> Result<()> {
    let menudo = ids.len() <= LOTE_MENUDO;
    let q = consulta_actual(vista);
    if !menudo || cambia_la_vista(&q, toca) {
        republicar(lib, q, id_cmd, aviso, vista)?;
    }
    // El aviso de cada uno va también cuando se rehízo la vista: es lo que
    // hace que el panel de detalle vuelva a pedir su ficha. Sin él, buscando
    // algo y quitando una etiqueta, la malla se rehacía pero el panel seguía
    // enseñando la etiqueta quitada hasta volver a elegir el elemento.
    if menudo {
        // Releer sesenta y cuatro `item.json` cuesta menos de un milisegundo y
        // evita tener que sacar los elementos del motor solo para esto.
        for id in ids {
            if let Ok(item) = lib.load_item(id) {
                eventos::item(aviso, id_cmd, &item);
            }
        }
    }
    eventos::busquedas(aviso, lib);
    eventos::registro(aviso, lib);
    if ilegibles > 0 {
        eventos::error(
            aviso,
            id_cmd,
            &if idioma::ingles() {
                format!("{} could not be read", n_en(ilegibles, "item", "items"))
            } else {
                format!("{ilegibles} elemento{} no se pudo leer", plural(ilegibles))
            },
        );
    }
    Ok(())
}

/// Lo que hay que contar después de cambiar una pila: la vista entera, porque
/// lo que se ve en la malla es justo lo que cambió; los números de la barra,
/// que no cuentan las versiones; y la ficha de la pila, que es donde se están
/// mirando sus versiones.
fn pila_cambiada(
    lib: &mut Library,
    id: &str,
    id_cmd: u64,
    aviso: &Aviso,
    vista: &Arc<Mutex<Arc<Vista>>>,
) -> Result<()> {
    let q = consulta_actual(vista);
    republicar(lib, q, id_cmd, aviso, vista)?;
    eventos::carpetas(aviso, lib);
    eventos::registro(aviso, lib);
    if let Ok(it) = lib.load_item(id) {
        eventos::ficha(aviso, id_cmd, lib, &it);
    }
    Ok(())
}

/// «1,4 MB», «380 KB»: para decir lo que pesa una versión recién hecha.
fn humano(bytes: u64) -> String {
    humano_en(bytes, idioma::ingles())
}

/// [`humano`] con el idioma dicho: en inglés el decimal va con punto.
fn humano_en(bytes: u64, ingles: bool) -> String {
    let b = bytes as f64;
    if b >= 1024.0 * 1024.0 {
        let s = format!("{:.1} MB", b / (1024.0 * 1024.0));
        if ingles {
            s
        } else {
            s.replace('.', ",")
        }
    } else if b >= 1024.0 {
        format!("{:.0} KB", b / 1024.0)
    } else {
        format!("{bytes} B")
    }
}

/// Rehace la vista y la publica. Es lo único que sustituye la vista viva.
fn republicar(
    lib: &mut Library,
    q: Query,
    id_cmd: u64,
    aviso: &Aviso,
    vista: &Arc<Mutex<Arc<Vista>>>,
) -> Result<()> {
    let pack = leer(vista).pack();
    let nueva = Arc::new(Vista::nueva(lib, &q, pack)?);
    let n = nueva.len();
    match vista.lock() {
        Ok(mut v) => *v = nueva,
        Err(envenenado) => *envenenado.into_inner() = nueva,
    }
    eventos::vista(aviso, id_cmd, &n);
    Ok(())
}

fn leer(vista: &Arc<Mutex<Arc<Vista>>>) -> Arc<Vista> {
    match vista.lock() {
        Ok(v) => Arc::clone(&v),
        Err(e) => Arc::clone(&e.into_inner()),
    }
}

fn consulta_actual(vista: &Arc<Mutex<Arc<Vista>>>) -> Query {
    leer(vista).consulta().clone()
}

fn plural(n: usize) -> &'static str {
    if n == 1 {
        ""
    } else {
        "s"
    }
}

/// «1 item», «3 items»: en inglés el plural no siempre es una s más, así que
/// se dan las dos formas.
fn n_en(n: usize, uno: &str, varios: &str) -> String {
    format!("{n} {}", if n == 1 { uno } else { varios })
}

fn no_existe_carpeta(c: &str) -> String {
    if idioma::ingles() {
        format!("folder {c} doesn't exist")
    } else {
        format!("no existe la carpeta {c}")
    }
}

fn borrados_para_siempre(n: usize) -> String {
    if idioma::ingles() {
        format!("{} deleted forever", n_en(n, "item", "items"))
    } else {
        format!("{n} elemento{} borrado{} para siempre", plural(n), plural(n))
    }
}

fn resumen_sincronia(s: &grimorio_core::vigiladas::Sincronia) -> String {
    let en = idioma::ingles();
    let mut partes = Vec::new();
    let mut parte = |n: usize, uno: &str, varios: &str, ing: &str| {
        if n > 0 {
            partes.push(format!("{n} {}", if en { ing } else if n == 1 { uno } else { varios }));
        }
    };
    parte(s.ids.len(), "nuevo", "nuevos", "new");
    parte(s.movidos, "movido", "movidos", "moved");
    parte(s.cambiados, "cambiado", "cambiados", "changed");
    parte(s.ausentes, "a la papelera", "a la papelera", "to the trash");
    parte(s.vueltos, "de vuelta", "de vuelta", "back");
    parte(s.fallidos.len(), "con error", "con error", "with errors");
    format!("{}: {}", t("carpeta enlazada", "linked folder"), partes.join(", "))
}

fn resumen_import(r: &import::ImportReport) -> String {
    resumen_import_en(r, idioma::ingles())
}

fn resumen_import_en(r: &import::ImportReport, ingles: bool) -> String {
    let mut partes = Vec::new();
    if ingles {
        partes.push(format!("{} imported", r.imported));
        if r.duplicates > 0 {
            partes.push(n_en(r.duplicates, "duplicate", "duplicates"));
        }
        if r.unsupported > 0 {
            partes.push(format!("{} unsupported", r.unsupported));
        }
        if r.sin_miniatura > 0 {
            partes.push(format!("{} without thumbnail", r.sin_miniatura));
        }
        if !r.failed.is_empty() {
            partes.push(n_en(r.failed.len(), "error", "errors"));
        }
    } else {
        partes.push(format!("{} importado{}", r.imported, plural(r.imported)));
        if r.duplicates > 0 {
            partes.push(format!("{} repetido{}", r.duplicates, plural(r.duplicates)));
        }
        if r.unsupported > 0 {
            partes.push(format!("{} sin soporte", r.unsupported));
        }
        if r.sin_miniatura > 0 {
            partes.push(format!("{} sin miniatura", r.sin_miniatura));
        }
        if !r.failed.is_empty() {
            partes.push(format!("{} con error", r.failed.len()));
        }
    }
    let mut linea = partes.join(", ");
    // El primer aviso va en el mismo mensaje: si faltan las herramientas para
    // ver los vídeos, eso es lo único que hay que leer.
    if let Some(a) = r.avisos.first() {
        linea.push_str(" · ");
        linea.push_str(a);
    }
    linea
}

#[cfg(test)]
mod tests {
    use super::*;

    fn parse(s: &str) -> Comando {
        serde_json::from_str(s).expect("el comando debería entenderse")
    }

    #[test]
    fn los_comandos_se_leen_del_json_que_manda_qml() {
        match parse(r#"{"cmd":"estrellas","ids":["a","b"],"valor":4}"#) {
            Comando::Estrellas { ids, valor } => {
                assert_eq!(ids.len(), 2);
                assert_eq!(valor, 4);
            }
            otro => panic!("salió {otro:?}"),
        }
        match parse(r#"{"cmd":"crear_carpeta","nombre":"Rótulos"}"#) {
            Comando::CrearCarpeta { nombre, padre } => {
                assert_eq!(nombre, "Rótulos");
                assert!(padre.is_none(), "sin padre es una carpeta de la raíz");
            }
            otro => panic!("salió {otro:?}"),
        }
    }

    #[test]
    fn los_comandos_de_pilas_se_leen_del_json() {
        match parse(r#"{"cmd":"crear_version","id":"x","formato":"jpg","calidad":70,"lado":1600}"#) {
            Comando::CrearVersion { id, receta } => {
                assert_eq!(id, "x");
                assert_eq!((receta.formato.as_str(), receta.calidad, receta.lado), ("jpg", 70, 1600));
            }
            otro => panic!("salió {otro:?}"),
        }
        match parse(r#"{"cmd":"crear_version","id":"x","formato":"webp"}"#) {
            Comando::CrearVersion { receta, .. } => {
                assert_eq!(receta.lado, 0, "sin lado, el tamaño se queda");
            }
            otro => panic!("salió {otro:?}"),
        }
        match parse(r#"{"cmd":"papelera","ids":["a"],"dentro":true}"#) {
            Comando::Papelera { con_versiones, .. } => {
                assert!(!con_versiones, "por defecto la principal va sola");
            }
            otro => panic!("salió {otro:?}"),
        }
        assert!(matches!(
            parse(r#"{"cmd":"apilar","principal":"a","ids":["b"]}"#),
            Comando::Apilar { .. }
        ));
    }

    #[test]
    fn una_consulta_sin_campos_es_la_consulta_por_defecto() {
        match parse(r#"{"cmd":"consulta"}"#) {
            Comando::Consulta { q, .. } => {
                assert_eq!(q.limit, 200);
                assert!(q.folder_recursive, "por defecto la carpeta arrastra hijas");
            }
            otro => panic!("salió {otro:?}"),
        }
    }

    #[test]
    fn un_comando_que_no_existe_no_se_inventa_nada() {
        let r: std::result::Result<Comando, _> =
            serde_json::from_str(r#"{"cmd":"formatear_disco"}"#);
        assert!(r.is_err());
        let r: std::result::Result<Comando, _> = serde_json::from_str(r#"{"cmd":"estrellas"}"#);
        assert!(r.is_err(), "faltan campos obligatorios");
    }

    #[test]
    fn el_resumen_de_importacion_habla_en_singular_cuando_toca() {
        let mut r = import::ImportReport {
            imported: 1,
            ..Default::default()
        };
        assert_eq!(resumen_import(&r), "1 importado");
        r.imported = 3;
        r.duplicates = 1;
        assert_eq!(resumen_import(&r), "3 importados, 1 repetido");
    }

    // Con el idioma de parámetro y no con el interruptor global: las pruebas
    // corren a la vez y las demás esperan el español.
    #[test]
    fn en_ingles_el_resumen_y_los_pesos_cambian_de_forma() {
        let mut r = import::ImportReport {
            imported: 3,
            duplicates: 1,
            ..Default::default()
        };
        assert_eq!(resumen_import_en(&r, true), "3 imported, 1 duplicate");
        r.duplicates = 2;
        assert_eq!(resumen_import_en(&r, true), "3 imported, 2 duplicates");
        assert_eq!(humano_en(1_572_864, true), "1.5 MB");
        assert_eq!(humano_en(1_572_864, false), "1,5 MB");
        assert_eq!(n_en(1, "copy", "copies"), "1 copy");
    }
}
