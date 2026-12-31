//! Los eventos que el núcleo manda hacia la interfaz.
//!
//! Todos salen del hilo trabajador, así que quien los recibe tiene que
//! reenviarlos a su hilo de interfaz antes de tocar nada de la ventana.
//!
//! Van en JSON por la misma razón que los comandos: se pueden leer en un
//! registro, se pueden falsificar en una prueba, y el día que un plugin quiera
//! escuchar no hay que inventar un segundo idioma.

use crate::Aviso;
use grimorio_core::idioma::t;
use grimorio_core::Library;
use serde::Serialize;

#[derive(Serialize)]
#[serde(tag = "tipo", rename_all = "snake_case")]
pub enum Evento<'a> {
    /// La biblioteca está abierta y el hilo en marcha.
    Listo {
        raiz: &'a str,
        nombre: &'a str,
        total: u64,
    },
    /// La biblioteca se ha renombrado.
    Nombre { nombre: &'a str },
    /// Hay una vista nueva publicada: la malla tiene que recogerla entera.
    Vista { cmd: u64, n: usize },
    /// El árbol de carpetas ha cambiado, con cuántos elementos hay en cada una.
    Carpetas {
        arbol: Vec<CarpetaJson<'a>>,
        conteos: std::collections::HashMap<String, u64>,
        /// Cuántos hay en la papelera. Viaja con el árbol porque se pinta en el
        /// mismo sitio y cambia por los mismos motivos.
        papelera: u64,
        /// Cuántos hay en la biblioteca sin contar la papelera.
        ///
        /// Viaja aquí y no solo en «listo» porque si no, el «Todo 100.000» de
        /// la barra lateral se queda con el número del arranque: tiras tres
        /// elementos y sigue diciendo cien mil.
        total: u64,
        /// Cuántos hay marcados como adultos. Viaja aquí por lo mismo: cambia
        /// cuando cambia el resto y se mira desde la misma barra.
        adultos: u64,
        /// Cuánto hay de cada familia y cuánto pesa: el pie de la barra
        /// lateral. Cambia con lo mismo que el total, así que viaja con él.
        reparto: Vec<RepartoJson>,
    },
    /// Todas las etiquetas con su número, para el gestor. Va aparte de
    /// `etiquetas`, que es la del autocompletado y se pide por prefijo.
    TodasEtiquetas { lista: Vec<EtiquetaJson> },
    /// Las carpetas del disco que se importan solas.
    Vigiladas {
        lista: &'a [grimorio_core::vigiladas::Vigilada],
    },
    /// Los grupos de etiquetas, con su color y sus etiquetas.
    Grupos {
        lista: &'a [grimorio_core::grupos::Grupo],
    },
    /// Las carpetas inteligentes, con cuántos da cada una ahora.
    Busquedas { lista: Vec<BusquedaJson<'a>> },
    /// Un solo elemento ha cambiado, con su estado nuevo dentro.
    ///
    /// Lleva los datos y no solo el id a propósito: la vista publicada es de
    /// antes del cambio, así que avisar "el elemento X cambió" sin decir a qué
    /// dejaba la estrella sin aparecer hasta la siguiente consulta. Y volver a
    /// consultar entera la biblioteca por cada estrella son ochenta y cinco
    /// milisegundos por pulsación.
    Item {
        cmd: u64,
        id: &'a str,
        nombre: &'a str,
        estrellas: u8,
        etiquetas: &'a [String],
        nota: Option<&'a str>,
        carpetas: &'a [String],
        adulto: bool,
        giro: u16,
    },
    /// Algo largo va por la mitad.
    Progreso {
        cmd: u64,
        que: &'a str,
        hechos: usize,
        total: usize,
    },
    /// Etiquetas que probablemente les van a `ids`.
    Sugerencias {
        cmd: u64,
        ids: &'a [String],
        lista: &'a [grimorio_core::sugerencias::Sugerencia],
    },
    /// La ficha completa de un elemento.
    ///
    /// Va en un evento aparte y no dentro de la vista porque la vista lleva
    /// solo lo que la malla necesita para pintar —cien mil de esos tienen que
    /// caber en memoria— y el panel de detalle enseña una sola cosa cada vez.
    Ficha {
        cmd: u64,
        id: &'a str,
        nombre: &'a str,
        ext: &'a str,
        familia: &'a str,
        peso: u64,
        ancho: u32,
        alto: u32,
        duracion_s: Option<u64>,
        paginas: Option<u32>,
        triangulos: Option<u64>,
        medidas_mm: Option<[f32; 3]>,
        estrellas: u8,
        etiquetas: &'a [String],
        nota: Option<&'a str>,
        /// `[{ms, name}]`, por orden.
        marcas: &'a [grimorio_core::item::Marca],
        carpetas: &'a [String],
        importado: &'a str,
        modificado: &'a str,
        adulto: bool,
        origen: &'a str,
        ruta: String,
        fuente: Option<&'a str>,
        papelera: bool,
        /// La paleta, de más a menos presente: `{color: "#rrggbb", peso}`.
        paleta: Vec<MuestraJson>,
        /// De dónde se importó, tal como estaba en el disco entonces.
        procedencia: Option<&'a str>,
        /// La pila a la que pertenece, de la más pesada a la más ligera, con
        /// la principal marcada. Vacía si no es de ninguna: un elemento suelto
        /// no tiene versiones que elegir.
        versiones: Vec<VersionJson>,
    },
    /// Cómo acabó una importación que pidió saberlo (ver `Importar::etiqueta`).
    Importado {
        etiqueta: &'a str,
        nuevos: Vec<ElementoJson>,
        repetidos: Vec<ElementoJson>,
        fallos: Vec<String>,
    },
    /// Lo que hay en un lienzo y cómo es cada elemento de los que apunta. Con
    /// `id` vacío, solo los elementos: los pidió `piezas_de`.
    Lienzo {
        id: &'a str,
        piezas: &'a [grimorio_core::lienzo::Pieza],
        elementos: Vec<PiezaJson>,
    },
    /// Lo que encontró el panel de buscar, y con qué.
    Panel { que: &'a str, elementos: Vec<PiezaJson> },
    Aplanado { id: &'a str, ruta: &'a str },
    /// Las huellas que toca sacar: `[id, previsualización]`, y cuántas hay ya
    /// de cuántas.
    Huellas { faltan: Vec<(&'a str, String)>, miradas: usize, total: usize },
    /// La miniatura de un lienzo cambió: la URL es la misma y hay que decirlo.
    LienzoCara { id: &'a str },
    Lienzos { lista: Vec<ElementoJson> },
    /// Los ids de lo que acaba de entrar, venga de donde venga. Es a lo que se
    /// agarran los complementos que trabajan al importar.
    Entraron { ids: &'a [String] },
    /// Lo que pesaría una versión, antes de crearla.
    Estimacion {
        cmd: u64,
        id: &'a str,
        peso: u64,
        ancho: u32,
        alto: u32,
        original: u64,
    },
    /// Lo recién importado que se parece a algo que ya estaba: la interfaz
    /// pregunta si apilarlo.
    SugerenciaPila { pares: Vec<SugerenciaJson> },
    /// Las etiquetas que hay, para el autocompletado.
    Etiquetas { cmd: u64, lista: Vec<EtiquetaJson> },
    /// Las de lo elegido, con cuántos lleva cada una.
    EtiquetasDe { cmd: u64, lista: Vec<EtiquetaJson> },
    /// Qué se puede deshacer y qué se puede rehacer, con su nombre.
    ///
    /// Va con el título dentro para que el menú pueda decir «Deshacer poner 4
    /// estrellas» en vez de «Deshacer» a secas: saber qué va a pasar antes de
    /// pulsar es la mitad de para qué sirve un deshacer.
    Registro {
        deshacer: Option<&'a str>,
        rehacer: Option<&'a str>,
    },
    /// Un comando terminó bien.
    /// `id` va aparte del mensaje: el mensaje se enseña en la barra de estado,
    /// y antes llevaba ahí el id de la carpeta recién creada —un churro de
    /// letras para quien lo leía—.
    Hecho {
        cmd: u64,
        mensaje: String,
        #[serde(skip_serializing_if = "Option::is_none")]
        id: Option<String>,
    },
    /// Un comando terminó mal. Nunca es fatal: la interfaz lo enseña y sigue.
    Error { cmd: u64, mensaje: &'a str },
}

#[derive(Serialize)]
pub struct EtiquetaJson {
    pub nombre: String,
    pub n: u64,
}

#[derive(Serialize)]
pub struct MuestraJson {
    pub color: String,
    pub peso: f32,
}

#[derive(Serialize)]
pub struct ElementoJson {
    pub id: String,
    pub nombre: String,
}

#[derive(Serialize)]
pub struct SugerenciaJson {
    pub nuevo: String,
    pub nombre_nuevo: String,
    pub peso_nuevo: u64,
    pub existente: String,
    pub nombre_existente: String,
    pub peso_existente: u64,
}

#[derive(Serialize)]
pub struct VersionJson {
    pub id: String,
    pub nombre: String,
    pub ext: String,
    pub peso: u64,
    pub ancho: u32,
    pub alto: u32,
    /// La ruta del archivo, para enseñarlo, copiarlo o arrastrarlo tal cual.
    pub ruta: String,
    pub principal: bool,
    /// Es lo que quedó al quitarle el fondo a otra.
    pub sin_fondo: bool,
    /// Salió del editor con su giro ya hecho: se mira tal cual, no como la
    /// principal.
    pub derecha: bool,
    /// Con qué se hizo, si la hizo Grimorio: «jpg · 1600 px · 82 %».
    pub receta: Option<String>,
}

/// Un elemento visto desde un lienzo. Los que ya no están no salen.
#[derive(Serialize)]
pub struct PiezaJson {
    pub id: String,
    pub nombre: String,
    /// Alto entre ancho, con el giro ya contado.
    pub proporcion: f64,
    pub giro: u16,
    pub previa: String,
    /// "video" o "gif" si se mueve; si no, vacío. Y su archivo, para moverlo.
    pub movil: &'static str,
    pub original: String,
    pub adulto: bool,
    pub duracion: u64,
    pub lienzo: bool,
    /// Lo que ya tiene puesto: para que una receta no lo pise.
    pub nota: bool,
    pub etiquetas: Vec<String>,
    pub carpetas: Vec<String>,
}

#[derive(Serialize)]
pub struct RepartoJson {
    pub familia: String,
    pub n: u64,
    pub bytes: u64,
}

#[derive(Serialize)]
pub struct CarpetaJson<'a> {
    pub id: &'a str,
    pub nombre: &'a str,
    pub padre: Option<&'a str>,
    pub color: Option<&'a str>,
    pub icono: Option<&'a str>,
    pub etiquetas: &'a [String],
    pub pos: i64,
}

fn manda(aviso: &Aviso, e: &Evento<'_>) {
    match serde_json::to_vec(e) {
        Ok(bytes) => aviso.manda(&bytes),
        // Serializar un evento no puede fallar con estos tipos, pero si algún
        // día falla, callarse sería peor que un mensaje feo.
        Err(err) => {
            let apaño = format!(
                r#"{{"tipo":"error","cmd":0,"mensaje":"evento no serializable: {}"}}"#,
                err.to_string().replace('"', "'")
            );
            aviso.manda(apaño.as_bytes());
        }
    }
}

pub fn listo(aviso: &Aviso, lib: &Library) {
    let total = lib.index().count().unwrap_or(0);
    manda(
        aviso,
        &Evento::Listo {
            raiz: &lib.root().to_string_lossy(),
            nombre: &lib.meta().name,
            total,
        },
    );
}

pub fn nombre(aviso: &Aviso, lib: &Library) {
    manda(aviso, &Evento::Nombre { nombre: &lib.meta().name });
}

pub fn vista(aviso: &Aviso, cmd: u64, n: &usize) {
    manda(aviso, &Evento::Vista { cmd, n: *n });
}

pub fn todas_etiquetas(aviso: &Aviso, lib: &Library) {
    let lista = lib
        .index()
        .tags_con_prefijo("", 100_000)
        .unwrap_or_default()
        .into_iter()
        .map(|(nombre, n)| EtiquetaJson { nombre, n })
        .collect();
    manda(aviso, &Evento::TodasEtiquetas { lista });
}

pub fn vigiladas(aviso: &Aviso, lib: &Library) {
    let lista = grimorio_core::vigiladas::cargar(lib.root()).unwrap_or_default();
    manda(aviso, &Evento::Vigiladas { lista: &lista });
}

pub fn grupos(aviso: &Aviso, lib: &Library) {
    let lista = grimorio_core::grupos::cargar(lib.root()).unwrap_or_default();
    manda(aviso, &Evento::Grupos { lista: &lista });
}

#[derive(Serialize)]
pub struct BusquedaJson<'a> {
    id: &'a str,
    nombre: &'a str,
    consulta: &'a str,
    cuenta: u64,
}

/// Las carpetas inteligentes y su número. Va con las carpetas —se manda cada
/// vez que se mandan ellas— porque cambia por los mismos motivos: importar,
/// tirar, mover.
pub fn busquedas(aviso: &Aviso, lib: &Library) {
    let todas = grimorio_core::busquedas::cargar(lib.root()).unwrap_or_default();
    let base = grimorio_core::Query {
        limit: 0,
        ..Default::default()
    };
    let lista = todas
        .iter()
        .map(|b| {
            let (q, _) = grimorio_core::filtro::parsear(&b.consulta, base.clone());
            BusquedaJson {
                id: &b.id,
                nombre: &b.nombre,
                consulta: &b.consulta,
                cuenta: lib.index().contar(&q).unwrap_or(0),
            }
        })
        .collect();
    manda(aviso, &Evento::Busquedas { lista });
}

pub fn carpetas(aviso: &Aviso, lib: &Library) {
    let conteos = lib.index().folder_counts().unwrap_or_default();
    let arbol: Vec<CarpetaJson> = lib
        .folders()
        .folders
        .iter()
        .map(|f| CarpetaJson {
            id: &f.id,
            nombre: &f.name,
            padre: f.parent.as_deref(),
            color: f.color.as_deref(),
            icono: f.icon.as_deref(),
            etiquetas: &f.tags,
            pos: f.pos,
        })
        .collect();
    let papelera = lib.index().contar_papelera().unwrap_or(0);
    let total = lib.index().count().unwrap_or(0);
    let adultos = lib.index().contar_adultos().unwrap_or(0);
    let reparto = lib
        .index()
        .reparto()
        .unwrap_or_default()
        .into_iter()
        .map(|(familia, n, bytes)| RepartoJson { familia, n, bytes })
        .collect();
    manda(
        aviso,
        &Evento::Carpetas {
            arbol,
            conteos,
            papelera,
            total,
            adultos,
            reparto,
        },
    );
    busquedas(aviso, lib);
}

pub fn item(aviso: &Aviso, cmd: u64, it: &grimorio_core::Item) {
    manda(
        aviso,
        &Evento::Item {
            cmd,
            id: &it.id,
            nombre: &it.name,
            estrellas: it.stars,
            etiquetas: &it.tags,
            nota: it.note.as_deref(),
            carpetas: &it.folders,
            adulto: it.adult,
            giro: it.vista(),
        },
    );
}

/// La pila entera de `it`, para la ficha. Una consulta por el índice parcial
/// de las versiones y una lectura de `item.json` por versión: las pilas son de
/// unas pocas, y la receta y la ruta solo están ahí.
fn versiones(lib: &Library, it: &grimorio_core::Item) -> Vec<VersionJson> {
    let Ok(principal) = lib.principal_de(&it.id) else {
        return Vec::new();
    };
    let q = grimorio_core::Query {
        pila: Some(principal.clone()),
        papelera: false,
        sort: grimorio_core::SortBy::SizeDesc,
        limit: 0,
        ..Default::default()
    };
    let hits = lib.index().search(&q).unwrap_or_default();
    if hits.len() < 2 {
        return Vec::new();
    }
    hits.into_iter()
        .filter_map(|h| lib.load_item(&h.id).ok())
        .map(|v| VersionJson {
            ruta: lib.original_path(&v).to_string_lossy().into_owned(),
            principal: v.id == principal,
            derecha: v.receta.as_ref().is_some_and(|r| r.vista.is_some()),
            sin_fondo: v.receta.as_ref().is_some_and(|r| r.recorte.is_some()),
            receta: v.receta.as_ref().map(|r| {
                if r.recorte.is_some() {
                    return t("sin fondo", "no background").to_string();
                }
                let mut s = r.formato.clone();
                if r.lado > 0 {
                    s.push_str(&format!(" · {} px", r.lado));
                }
                if grimorio_core::pilas::con_perdida(r) {
                    s.push_str(&format!(" · {} %", r.calidad));
                }
                s
            }),
            id: v.id,
            nombre: v.name,
            ext: v.ext,
            peso: v.size,
            ancho: v.width,
            alto: v.height,
        })
        .collect()
}

pub fn lienzo(
    aviso: &Aviso,
    lib: &Library,
    id: &str,
    piezas: &[grimorio_core::lienzo::Pieza],
    ids: &[String],
) {
    manda(aviso, &Evento::Lienzo { id, piezas, elementos: elementos(lib, ids) });
}

pub fn panel(aviso: &Aviso, lib: &Library, que: &str, ids: &[String]) {
    manda(aviso, &Evento::Panel { que, elementos: elementos(lib, ids) });
}

pub fn huellas(aviso: &Aviso, p: &grimorio_core::huellas::PorMirar) {
    let faltan = p.lista.iter().map(|(id, p)| (id.as_str(), p.to_string_lossy().into_owned())).collect();
    manda(aviso, &Evento::Huellas { faltan, miradas: p.miradas, total: p.total });
}

fn elementos(lib: &Library, ids: &[String]) -> Vec<PiezaJson> {
    let mut vistos = std::collections::HashSet::new();
    ids
        .iter()
        .filter(|i| vistos.insert(i.as_str()))
        .filter_map(|i| lib.load_item(i).ok())
        .filter(|i| !i.trashed)
        .map(|i| PiezaJson {
            proporcion: grimorio_core::lienzo::proporcion(&i),
            giro: i.vista(),
            movil: match (i.kind, i.ext.as_str()) {
                (grimorio_core::Familia::Video, _) => "video",
                (grimorio_core::Familia::Imagen, "gif") => "gif",
                _ => "",
            },
            original: lib.original_path(&i).to_string_lossy().into_owned(),
            previa: Some(lib.preview_path(&i.id))
                .filter(|p| p.is_file())
                .map(|p| p.to_string_lossy().into_owned())
                .unwrap_or_default(),
            adulto: i.adult,
            duracion: i.duration_ms.unwrap_or(0),
            lienzo: i.ext == grimorio_core::lienzo::EXT,
            nota: i.note.as_deref().is_some_and(|n| !n.trim().is_empty()),
            etiquetas: i.tags,
            carpetas: i.folders,
            nombre: i.name,
            id: i.id,
        })
        .collect()
}

pub fn aplanado(aviso: &Aviso, id: &str, ruta: &str) {
    manda(aviso, &Evento::Aplanado { id, ruta });
}

pub fn lienzo_cara(aviso: &Aviso, id: &str) {
    manda(aviso, &Evento::LienzoCara { id });
}

pub fn lienzos(aviso: &Aviso, lista: impl Iterator<Item = (String, String)>) {
    let lista = lista.map(|(id, nombre)| ElementoJson { id, nombre }).collect();
    manda(aviso, &Evento::Lienzos { lista });
}

pub fn entraron(aviso: &Aviso, ids: &[String]) {
    if !ids.is_empty() {
        manda(aviso, &Evento::Entraron { ids });
    }
}

pub fn importado(aviso: &Aviso, lib: &Library, etiqueta: &str, r: &grimorio_core::import::ImportReport) {
    let elemento = |id: &String| ElementoJson {
        id: id.clone(),
        nombre: lib.load_item(id).map(|i| i.name).unwrap_or_default(),
    };
    manda(
        aviso,
        &Evento::Importado {
            etiqueta,
            nuevos: r.ids.iter().map(elemento).collect(),
            repetidos: r.repetidos.iter().map(|(_, id)| elemento(id)).collect(),
            fallos: r
                .failed
                .iter()
                .map(|(_, e)| e.clone())
                .chain((r.unsupported > 0).then(|| {
                    t(
                        "no es un tipo de archivo que Grimorio sepa abrir",
                        "Grimorio can't open this file type",
                    )
                    .to_string()
                }))
                .collect(),
        },
    );
}

pub fn importado_mal(aviso: &Aviso, etiqueta: &str, error: &str) {
    manda(
        aviso,
        &Evento::Importado {
            etiqueta,
            nuevos: Vec::new(),
            repetidos: Vec::new(),
            fallos: vec![error.to_string()],
        },
    );
}

pub fn estimacion(aviso: &Aviso, cmd: u64, id: &str, e: &grimorio_core::pilas::Estimacion) {
    manda(
        aviso,
        &Evento::Estimacion {
            cmd,
            id,
            peso: e.peso,
            ancho: e.ancho,
            alto: e.alto,
            original: e.original,
        },
    );
}

/// Como mucho estas: después de importar mil fotos de un disco que ya estaba,
/// una lista de mil preguntas no la contesta nadie.
const TOPE_SUGERENCIAS: usize = 50;

pub fn sugerencia_pila(aviso: &Aviso, lib: &Library, pares: &[grimorio_core::index::Parecido]) {
    let pares: Vec<SugerenciaJson> = pares
        .iter()
        .take(TOPE_SUGERENCIAS)
        .filter_map(|p| {
            let n = lib.load_item(&p.nuevo).ok()?;
            let e = lib.load_item(&p.existente).ok()?;
            Some(SugerenciaJson {
                nuevo: n.id,
                nombre_nuevo: n.name,
                peso_nuevo: n.size,
                existente: e.id,
                nombre_existente: e.name,
                peso_existente: e.size,
            })
        })
        .collect();
    if !pares.is_empty() {
        manda(aviso, &Evento::SugerenciaPila { pares });
    }
}

pub fn sugerencias(
    aviso: &Aviso,
    cmd: u64,
    ids: &[String],
    lista: &[grimorio_core::sugerencias::Sugerencia],
) {
    manda(aviso, &Evento::Sugerencias { cmd, ids, lista });
}

pub fn ficha(aviso: &Aviso, cmd: u64, lib: &Library, it: &grimorio_core::Item) {
    manda(
        aviso,
        &Evento::Ficha {
            cmd,
            id: &it.id,
            nombre: &it.name,
            ext: &it.ext,
            familia: it.kind.as_str(),
            peso: it.size,
            ancho: it.width,
            alto: it.height,
            duracion_s: it.duration_ms.map(|ms| ms / 1000),
            paginas: it.pages,
            triangulos: it.triangles,
            medidas_mm: it.size_mm,
            estrellas: it.stars,
            etiquetas: &it.tags,
            nota: it.note.as_deref(),
            marcas: &it.marks,
            carpetas: &it.folders,
            importado: &it.imported_at,
            modificado: &it.modified_at,
            adulto: it.adult,
            origen: it.origin.mode.as_str(),
            ruta: lib.original_path(it).to_string_lossy().into_owned(),
            fuente: it.source.as_deref(),
            papelera: it.trashed,
            paleta: it
                .palette
                .iter()
                .map(|p| MuestraJson {
                    color: format!("#{:02x}{:02x}{:02x}", p.rgb[0], p.rgb[1], p.rgb[2]),
                    peso: p.w,
                })
                .collect(),
            procedencia: it.origin.path.as_deref(),
            versiones: versiones(lib, it),
        },
    );
}

pub fn etiquetas(aviso: &Aviso, cmd: u64, lista: Vec<(String, u64)>) {
    manda(
        aviso,
        &Evento::Etiquetas {
            cmd,
            lista: lista
                .into_iter()
                .map(|(nombre, n)| EtiquetaJson { nombre, n })
                .collect(),
        },
    );
}

pub fn etiquetas_de(aviso: &Aviso, cmd: u64, lista: Vec<(String, u64)>) {
    let lista = lista.into_iter().map(|(nombre, n)| EtiquetaJson { nombre, n }).collect();
    manda(aviso, &Evento::EtiquetasDe { cmd, lista });
}

/// Se manda **después de cada cambio**, no solo cuando se deshace algo: el
/// menú tiene que enterarse de que ahora hay algo que deshacer sin preguntar.
pub fn registro(aviso: &Aviso, lib: &Library) {
    manda(
        aviso,
        &Evento::Registro {
            deshacer: lib.que_se_deshace(),
            rehacer: lib.que_se_rehace(),
        },
    );
}

pub fn progreso(aviso: &Aviso, cmd: u64, que: &str, hechos: usize, total: usize) {
    manda(
        aviso,
        &Evento::Progreso {
            cmd,
            que,
            hechos,
            total,
        },
    );
}

pub fn hecho(aviso: &Aviso, cmd: u64, mensaje: String) {
    manda(aviso, &Evento::Hecho { cmd, mensaje, id: None });
}

/// Hecho, y con el id de lo que se acaba de crear.
pub fn hecho_con_id(aviso: &Aviso, cmd: u64, mensaje: String, id: String) {
    manda(aviso, &Evento::Hecho { cmd, mensaje, id: Some(id) });
}

pub fn error(aviso: &Aviso, cmd: u64, mensaje: &str) {
    manda(aviso, &Evento::Error { cmd, mensaje });
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn el_json_de_un_evento_lleva_su_tipo_delante() {
        let e = Evento::Vista { cmd: 7, n: 100 };
        let s = serde_json::to_string(&e).unwrap();
        assert_eq!(s, r#"{"tipo":"vista","cmd":7,"n":100}"#);
    }

    #[test]
    fn un_error_con_comillas_no_rompe_el_json() {
        let e = Evento::Error {
            cmd: 1,
            mensaje: r#"no encuentro «foto "buena".jpg»"#,
        };
        let s = serde_json::to_string(&e).unwrap();
        let v: serde_json::Value = serde_json::from_str(&s).expect("tiene que seguir siendo JSON");
        assert_eq!(v["tipo"], "error");
        assert!(v["mensaje"].as_str().unwrap().contains("buena"));
    }
}
