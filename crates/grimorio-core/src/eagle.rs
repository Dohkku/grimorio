//! Traer una biblioteca de Eagle, con lo que se sabe de cada cosa.
//!
//! Una biblioteca de Eagle es una carpeta `Nombre.library`:
//!
//! ```text
//! metadata.json                 el árbol de carpetas (y más cosas)
//! images/<ID>.info/
//!     metadata.json             nombre, etiquetas, estrellas, nota, web…
//!     <nombre>.<ext>            el original
//!     <nombre>_thumbnail.png    su miniatura, que aquí se vuelve a hacer
//! ```
//!
//! Solo se lee: la de Eagle queda como estaba y los originales se copian. Lo
//! que estaba en su papelera no se trae.
//!
//! Lo que ya estaba en la biblioteca no se toca, igual que en cualquier otra
//! importación: por eso repetirla solo trae lo que falte. Dos copias del mismo
//! archivo dentro de Eagle quedan en un elemento, con las carpetas y las
//! etiquetas de las dos.

use crate::error::{Error, Result};
use crate::idioma::{ingles, t};
use crate::import::{self, ImportOptions, ImportReport};
use crate::index::Index;
use crate::item::Item;
use crate::library::Library;
use crate::registro::{Operacion, Parche};
use rayon::prelude::*;
use serde::Deserialize;
use std::collections::{HashMap, HashSet};
use std::path::{Path, PathBuf};

#[derive(Debug, Default, Deserialize)]
#[serde(default)]
struct Meta {
    folders: Vec<Carpeta>,
}

#[derive(Debug, Default, Deserialize)]
#[serde(default)]
struct Carpeta {
    id: String,
    name: String,
    children: Vec<Carpeta>,
}

/// Lo que Eagle apunta de un elemento. Todo es opcional: hay bibliotecas de
/// muchos años y versiones, y un campo que falte no deja fuera el archivo.
#[derive(Debug, Default, Clone, Deserialize)]
#[serde(default)]
struct Ficha {
    name: String,
    ext: String,
    tags: Vec<String>,
    folders: Vec<String>,
    #[serde(rename = "isDeleted")]
    tirado: bool,
    url: Option<String>,
    annotation: Option<String>,
    star: Option<f64>,
    /// Cuándo entró en Eagle, en ms.
    #[serde(rename = "modificationTime")]
    entro: Option<f64>,
}

#[derive(Debug, Default)]
pub struct Informe {
    pub importacion: ImportReport,
    pub carpetas: usize,
    /// Los que estaban en la papelera de Eagle.
    pub en_papelera: usize,
    /// Carpetas `.info` sin ficha legible o sin original.
    pub ilegibles: Vec<PathBuf>,
}

/// Si `ruta` es una biblioteca de Eagle.
pub fn es_de_eagle(ruta: &Path) -> bool {
    ruta.join("metadata.json").is_file() && ruta.join("images").is_dir()
}

fn leer_json<T: serde::de::DeserializeOwned>(ruta: &Path) -> Result<T> {
    let bytes = std::fs::read(ruta).map_err(|e| Error::io(ruta, e))?;
    // Algunas salen de Windows con la marca de orden de bytes delante.
    let bytes = bytes.strip_prefix(b"\xEF\xBB\xBF").unwrap_or(&bytes);
    serde_json::from_slice(bytes).map_err(|e| Error::Invalid(format!("{}: {e}", ruta.display())))
}

/// El original dentro de una `.info`. Por el nombre que dice la ficha y, si no
/// está, el archivo con su extensión que no sea la miniatura: el nombre del
/// disco no siempre coincide con el de la ficha (caracteres que el sistema no
/// admite, acentos guardados de otra forma).
fn original(dir: &Path, f: &Ficha) -> Option<PathBuf> {
    let simple = !f.name.contains(['/', '\\']) && !f.ext.contains(['/', '\\']);
    if simple {
        let directo = dir.join(format!("{}.{}", f.name, f.ext));
        if directo.is_file() {
            return Some(directo);
        }
    }
    let mut hay: Vec<PathBuf> = std::fs::read_dir(dir)
        .ok()?
        .flatten()
        .filter(|e| e.file_type().is_ok_and(|t| t.is_file()))
        .map(|e| e.path())
        .filter(|p| {
            let ext = p.extension().unwrap_or_default().to_string_lossy();
            let base = p.file_stem().unwrap_or_default().to_string_lossy();
            ext.eq_ignore_ascii_case(&f.ext) && !base.ends_with("_thumbnail")
        })
        .filter(|p| p.file_name().is_some_and(|n| n != "metadata.json"))
        .collect();
    hay.sort();
    hay.into_iter().next()
}

/// Rehace el árbol de Eagle en `padre`. Una hermana con el mismo nombre se
/// reutiliza, así que repetir la importación no duplica carpetas.
fn rehacer_arbol(
    lib: &mut Library,
    hijas: &[Carpeta],
    padre: Option<&str>,
    mapa: &mut HashMap<String, String>,
) -> Result<()> {
    for c in hijas {
        let nombre = match c.name.trim() {
            "" => t("sin nombre", "untitled"),
            n => n,
        };
        let id = lib.carpeta_automatica(nombre, padre, true)?;
        mapa.insert(c.id.clone(), id.clone());
        rehacer_arbol(lib, &c.children, Some(&id), mapa)?;
    }
    Ok(())
}

fn sumar(lista: &mut Vec<String>, mas: impl IntoIterator<Item = String>) {
    for x in mas {
        if !x.is_empty() && !lista.contains(&x) {
            lista.push(x);
        }
    }
}

/// Le pone a un elemento recién importado lo que Eagle sabía de él.
fn vestir(it: &mut Item, f: &Ficha, carpetas: &HashMap<String, String>) {
    if !f.name.trim().is_empty() {
        it.name = f.name.trim().to_string();
    }
    it.stars = f.star.unwrap_or(0.0).clamp(0.0, 5.0) as u8;
    let texto = |s: &Option<String>| s.as_deref().map(str::trim).filter(|s| !s.is_empty()).map(String::from);
    it.note = texto(&f.annotation);
    it.source = texto(&f.url);
    // Con su fecha, «Recientes» y el orden por fecha siguen contando lo mismo
    // que en Eagle en vez de poner años de golpe en el día de hoy.
    if let Some(ms) = f.entro.filter(|ms| *ms > 0.0 && *ms <= crate::time::now_ms() as f64) {
        it.imported_at = crate::time::to_rfc3339(ms as u64);
    }
    juntar(it, f, carpetas);
}

fn juntar(it: &mut Item, f: &Ficha, carpetas: &HashMap<String, String>) {
    sumar(&mut it.tags, f.tags.iter().map(|t| t.trim().to_string()));
    sumar(&mut it.folders, f.folders.iter().filter_map(|c| carpetas.get(c).cloned()));
}

/// Trae la biblioteca de Eagle de `eagle` dentro de `lib`. Todo queda como una
/// sola cosa que se deshace.
pub fn importar(
    lib: &mut Library,
    eagle: &Path,
    progreso: &(dyn Fn(usize, usize) + Sync),
) -> Result<Informe> {
    if !es_de_eagle(eagle) {
        return Err(Error::Invalid(if ingles() {
            format!("{} is not an Eagle library (the folder ending in .library)", eagle.display())
        } else {
            format!("{} no es una biblioteca de Eagle (la carpeta que acaba en .library)", eagle.display())
        }));
    }
    let meta: Meta = leer_json(&eagle.join("metadata.json"))?;
    let images = eagle.join("images");
    let dirs: Vec<PathBuf> = std::fs::read_dir(&images)
        .map_err(|e| Error::io(&images, e))?
        .flatten()
        .map(|e| e.path())
        .filter(|p| p.extension().is_some_and(|e| e == "info") && p.is_dir())
        .collect();

    let mut informe = Informe::default();
    let leidas: Vec<(PathBuf, Option<(PathBuf, Ficha)>, bool)> = dirs
        .into_par_iter()
        .map(|dir| match leer_json::<Ficha>(&dir.join("metadata.json")) {
            Ok(f) if f.tirado => (dir, None, true),
            Ok(f) => {
                let o = original(&dir, &f).map(|o| (o, f));
                (dir, o, false)
            }
            Err(_) => (dir, None, false),
        })
        .collect();
    let mut fichas: HashMap<PathBuf, Ficha> = HashMap::new();
    for (dir, hay, tirado) in leidas {
        match hay {
            Some((ruta, f)) => {
                fichas.insert(ruta, f);
            }
            None if tirado => informe.en_papelera += 1,
            None => informe.ilegibles.push(dir),
        }
    }

    let rutas: Vec<PathBuf> = fichas.keys().cloned().collect();
    informe.importacion = import::import(lib, &rutas, &ImportOptions::default(), progreso)?;
    let nuevos: HashSet<&String> = informe.importacion.ids.iter().collect();
    if nuevos.is_empty() {
        return Ok(informe);
    }

    // El árbol, después de importar: si importar falla no quedan carpetas
    // vacías.
    let arbol_antes = lib.folders().clone();
    let mut carpetas = HashMap::new();
    rehacer_arbol(lib, &meta.folders, None, &mut carpetas)?;
    informe.carpetas = lib.folders().folders.len() - arbol_antes.folders.len();

    // Cada elemento recuerda de qué archivo salió, y por ahí se casa.
    let raiz = lib.root().to_path_buf();
    let mut items: HashMap<String, Item> = HashMap::new();
    let mut usadas: HashSet<PathBuf> = HashSet::new();
    for id in &informe.importacion.ids {
        let mut it = lib.load_item(id)?;
        if let Some(ruta) = it.origin.path.as_deref().map(PathBuf::from) {
            if let Some(f) = fichas.get(&ruta) {
                vestir(&mut it, f, &carpetas);
                usadas.insert(ruta);
            }
        }
        items.insert(id.clone(), it);
    }
    // Copias dentro de Eagle: solo entró una, y la otra podía estar en otra
    // carpeta o llevar otras etiquetas.
    if informe.importacion.duplicates > 0 {
        let por_hash: HashMap<String, String> =
            items.values().map(|it| (it.hash.clone(), it.id.clone())).collect();
        let fuera: HashSet<&PathBuf> = informe
            .importacion
            .repetidos
            .iter()
            .map(|(p, _)| p)
            .chain(informe.importacion.failed.iter().map(|(p, _)| p))
            .collect();
        for (ruta, f) in &fichas {
            if usadas.contains(ruta) || fuera.contains(ruta) {
                continue;
            }
            let id = import::hash_de(ruta).and_then(|h| por_hash.get(&h));
            if let Some(it) = id.and_then(|id| items.get_mut(id)) {
                juntar(it, f, &carpetas);
            }
        }
    }
    items
        .par_iter()
        .map(|(id, it)| it.write(&Index::item_json_path(&raiz, id)))
        .collect::<Result<Vec<()>>>()?;
    lib.index_mut().upsert_many(items.values().map(|it| (it, None)))?;

    let n = informe.importacion.ids.len();
    let mut op = Operacion::nueva(if ingles() {
        format!("import {n} from Eagle")
    } else {
        format!("importar {n} de Eagle")
    });
    for id in &informe.importacion.ids {
        op.antes.push((id.clone(), Parche::papelera(true)));
        op.despues.push((id.clone(), Parche::papelera(false)));
    }
    op.carpetas_antes = Some(arbol_antes);
    op.carpetas_despues = Some(lib.folders().clone());
    lib.anotar(op);
    Ok(informe)
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::Query;

    fn poner(eagle: &Path, id: &str, nombre: &str, tono: u8, extra: &str) {
        let d = eagle.join("images").join(format!("{id}.info"));
        std::fs::create_dir_all(&d).unwrap();
        let img = image::RgbImage::from_fn(40, 30, |x, y| image::Rgb([tono, x as u8 * 5, y as u8 * 7]));
        img.save(d.join(format!("{nombre}.png"))).unwrap();
        img.save(d.join(format!("{nombre}_thumbnail.png"))).unwrap();
        std::fs::write(
            d.join("metadata.json"),
            format!(r#"{{"id":"{id}","name":"{nombre}","ext":"png"{extra}}}"#),
        )
        .unwrap();
    }

    fn montar() -> (tempfile::TempDir, PathBuf, Library) {
        let tmp = tempfile::tempdir().unwrap();
        let eagle = tmp.path().join("Mia.library");
        std::fs::create_dir_all(eagle.join("images")).unwrap();
        std::fs::write(
            eagle.join("metadata.json"),
            r#"{"folders":[{"id":"A","name":"Carteles","children":[{"id":"B","name":"Rusos","children":[]}]}]}"#,
        )
        .unwrap();
        poner(&eagle, "1", "uno", 10,
            r#","tags":["rojo"],"folders":["B"],"star":4,"annotation":"mirar la letra","url":"https://ejemplo.org/x","modificationTime":1600000000000"#);
        poner(&eagle, "2", "dos", 90, r#","isDeleted":true"#);
        // La misma imagen que la 1, en otra carpeta.
        poner(&eagle, "3", "uno otra vez", 10, r#","tags":["copia"],"folders":["A"]"#);
        poner(&eagle, "4", "cuatro", 200, "");
        let raiz = tmp.path().join("b.grimorio");
        std::fs::create_dir_all(&raiz).unwrap();
        let lib = Library::create(&raiz, "b").unwrap();
        (tmp, eagle, lib)
    }

    fn todos(lib: &Library) -> Vec<Item> {
        let q = Query { limit: 0, ..Default::default() };
        lib.index().search(&q).unwrap().iter().map(|h| lib.load_item(&h.id).unwrap()).collect()
    }

    #[test]
    fn trae_lo_que_eagle_sabia() {
        let (_tmp, eagle, mut lib) = montar();
        let inf = importar(&mut lib, &eagle, &|_, _| {}).unwrap();
        assert_eq!(inf.importacion.imported, 2, "ni la tirada ni la miniatura: {inf:?}");
        assert_eq!((inf.carpetas, inf.en_papelera), (2, 1));
        let items = todos(&lib);
        let uno = items.iter().find(|i| i.name.starts_with("uno")).unwrap();
        assert!(uno.tags.contains(&"rojo".into()) && uno.tags.contains(&"copia".into()));
        let nombres: HashSet<&str> =
            uno.folders.iter().map(|f| lib.folders().get(f).unwrap().name.as_str()).collect();
        assert_eq!(nombres, HashSet::from(["Carteles", "Rusos"]));
        let rusos = lib.folders().folders.iter().find(|f| f.name == "Rusos").unwrap();
        assert!(rusos.parent.is_some(), "la jerarquía se conserva");
    }

    #[test]
    fn estrellas_nota_web_y_fecha() {
        let (_tmp, eagle, mut lib) = montar();
        std::fs::remove_dir_all(eagle.join("images/3.info")).unwrap();
        importar(&mut lib, &eagle, &|_, _| {}).unwrap();
        let uno = todos(&lib).into_iter().find(|i| i.name == "uno").unwrap();
        assert_eq!(uno.stars, 4);
        assert_eq!(uno.note.as_deref(), Some("mirar la letra"));
        assert_eq!(uno.source.as_deref(), Some("https://ejemplo.org/x"));
        assert!(uno.imported_at.starts_with("2020-09-13"), "{}", uno.imported_at);
    }

    #[test]
    fn repetir_no_duplica_y_deshacer_lo_quita() {
        let (_tmp, eagle, mut lib) = montar();
        importar(&mut lib, &eagle, &|_, _| {}).unwrap();
        let otra = importar(&mut lib, &eagle, &|_, _| {}).unwrap();
        assert_eq!((otra.importacion.imported, otra.carpetas), (0, 0));
        assert_eq!(lib.folders().folders.len(), 2);
        lib.deshacer(&|_, _| {}).unwrap().unwrap();
        assert!(todos(&lib).is_empty());
        assert!(lib.folders().folders.is_empty());
        lib.rehacer(&|_, _| {}).unwrap().unwrap();
        assert_eq!(todos(&lib).len(), 2);
        assert_eq!(lib.folders().folders.len(), 2);
    }

    #[test]
    fn una_carpeta_cualquiera_no_vale() {
        let (tmp, _eagle, mut lib) = montar();
        assert!(importar(&mut lib, tmp.path(), &|_, _| {}).is_err());
    }
}
