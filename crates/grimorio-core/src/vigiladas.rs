//! Carpetas del disco que se importan solas.
//!
//! Lo que aparece en una carpeta vigilada —una descarga, una exportación de
//! otro programa— entra en la biblioteca sin pasar por «importar». Se guarda
//! en `vigiladas.json`, en la biblioteca, con el momento de la última pasada:
//! al volver a abrir solo entra lo nuevo desde entonces, y lo que ya estaba la
//! primera vez entra entero.
//!
//! Lo nuevo se reconoce por la fecha más reciente entre la de modificación y
//! la de cambio de estado (ctime): mover un archivo dentro de la carpeta no
//! toca su fecha de modificación —sigue siendo la del día que se hizo— pero sí
//! su ctime.
//!
//! Una carpeta también se puede **enlazar** en vez de vigilar: entonces no se
//! copia nada. Cada archivo entra como referencia a donde está, sus
//! subcarpetas se reflejan como carpetas de la biblioteca y lo que se mueve,
//! cambia o desaparece en el disco se sigue (ver [`sincronizar`]). Las notas,
//! etiquetas y estrellas viven en la biblioteca, como las de cualquier otro
//! elemento; la carpeta del disco no se toca nunca.
//!
//! Aquí solo está qué se vigila y qué hay de nuevo. Quién mira y cuándo está
//! en el puente (un hilo que pasa cada pocos segundos).

use crate::error::{Error, Result};
use crate::library::Library;
use serde::{Deserialize, Serialize};
use std::path::{Path, PathBuf};

pub const ARCHIVO: &str = "vigiladas.json";

#[derive(Debug, Clone, Serialize, Deserialize, PartialEq)]
pub struct Vigilada {
    pub id: String,
    /// La carpeta del disco.
    pub ruta: String,
    /// La carpeta de la biblioteca a la que entra lo nuevo, si alguna.
    #[serde(default)]
    pub carpeta: Option<String>,
    /// Lo que cambió hasta este momento (ms Unix) ya se miró. En una
    /// enlazada, la última vez que entró o cambió algo.
    #[serde(default)]
    pub desde_ms: u64,
    /// Enlazada: no se copia nada. Cada archivo entra como referencia a donde
    /// está (`origin.mode = ref`), las subcarpetas del disco se reflejan
    /// debajo de `carpeta`, y lo que se mueve, cambia o desaparece en el
    /// disco se sigue. Ver [`sincronizar`].
    #[serde(default, skip_serializing_if = "std::ops::Not::not")]
    pub enlazada: bool,
    /// Los que la sincronización mandó a la papelera porque su archivo dejó
    /// de estar. Si vuelve, salen solos de la papelera; lo que tiró una
    /// persona se queda tirado.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub ausentes: Vec<String>,
    /// Archivos del disco que se borraron de la biblioteca para siempre y que
    /// no tienen que volver a entrar mientras sigan ahí.
    #[serde(default, skip_serializing_if = "Vec::is_empty")]
    pub fuera: Vec<String>,
}

#[derive(Debug, Default, Serialize, Deserialize)]
struct Archivo {
    schema: u32,
    vigiladas: Vec<Vigilada>,
}

pub fn cargar(raiz: &Path) -> Result<Vec<Vigilada>> {
    let ruta = raiz.join(ARCHIVO);
    if !ruta.exists() {
        return Ok(Vec::new());
    }
    let bytes = std::fs::read(&ruta).map_err(|e| Error::io(&ruta, e))?;
    let a: Archivo = serde_json::from_slice(&bytes).map_err(|e| Error::json(&ruta, e))?;
    Ok(a.vigiladas)
}

fn guardar(raiz: &Path, v: &[Vigilada]) -> Result<()> {
    let ruta = raiz.join(ARCHIVO);
    let a = Archivo {
        schema: 1,
        vigiladas: v.to_vec(),
    };
    let json = serde_json::to_vec_pretty(&a).map_err(|e| Error::json(&ruta, e))?;
    crate::item::write_atomic(&ruta, &json)
}

/// Empieza a vigilar `ruta`. Lo que ya hay dentro entra en la primera pasada.
pub fn anadir(raiz: &Path, ruta: &str, carpeta: Option<&str>) -> Result<String> {
    comprobar(raiz, ruta)?;
    let mut todas = cargar(raiz)?;
    if todas.iter().any(|v| v.ruta == ruta && !v.enlazada && v.carpeta.as_deref() == carpeta) {
        return Err(Error::Invalid(if crate::idioma::ingles() { format!("«{ruta}» is already linked") } else { format!("«{ruta}» ya está vinculada") }));
    }
    let id = crate::id::new_id();
    todas.push(Vigilada {
        id: id.clone(),
        ruta: ruta.to_string(),
        carpeta: carpeta.map(str::to_string),
        desde_ms: 0,
        enlazada: false,
        ausentes: Vec::new(),
        fuera: Vec::new(),
    });
    guardar(raiz, &todas)?;
    Ok(id)
}

pub fn quitar(raiz: &Path, id: &str) -> Result<()> {
    let mut todas = cargar(raiz)?;
    let antes = todas.len();
    todas.retain(|v| v.id != id);
    if todas.len() == antes {
        return Err(Error::Invalid(if crate::idioma::ingles() { format!("no linked folder with id {id}") } else { format!("no hay ninguna carpeta vinculada con id {id}") }));
    }
    guardar(raiz, &todas)
}

/// Deja de vigilar `id`. Si estaba **enlazada**, se lleva también lo suyo:
/// los elementos que apuntan a esa carpeta del disco van a la papelera (de
/// ahí se sacan si hacía falta alguno, con sus etiquetas y notas) y la carpeta
/// que la reflejaba se borra con sus subcarpetas. Los archivos del disco no se tocan
/// nunca; volver a enlazarla los trae otra vez. Una vinculada (la que copia)
/// deja lo copiado donde está: esas copias ya son de la biblioteca.
///
/// Devuelve cuántos elementos fueron a la papelera.
pub fn desenlazar(
    lib: &mut Library,
    id: &str,
    progreso: &(dyn Fn(usize, usize) + Sync),
) -> Result<usize> {
    let Some(v) = cargar(lib.root())?.into_iter().find(|v| v.id == id) else {
        return Err(Error::Invalid(if crate::idioma::ingles() {
            format!("no linked folder with id {id}")
        } else {
            format!("no hay ninguna carpeta vinculada con id {id}")
        }));
    };
    // Primero se deja de vigilar: si algo falla después, al menos no vuelve a
    // entrar en la siguiente pasada.
    quitar(lib.root(), id)?;
    if !v.enlazada {
        return Ok(0);
    }
    let prefijo = format!(
        "{}{}",
        v.ruta.trim_end_matches(['/', '\\']),
        std::path::MAIN_SEPARATOR
    );
    let ids: Vec<String> = lib
        .index()
        .enlazados_bajo(&prefijo)?
        .into_iter()
        .filter(|e| !e.tirado)
        .map(|e| e.id)
        .collect();
    let mut fuera = 0;
    if !ids.is_empty() {
        fuera = lib.tirar_pilas(&ids, true, true, progreso)?.0;
    }
    if let Some(c) = v.carpeta.filter(|c| lib.folders().existe(c)) {
        lib.delete_folder(&c)?;
    }
    Ok(fuera)
}

/// Que `ruta` sea una carpeta y que no sea la biblioteca ni la contenga.
fn comprobar(raiz: &Path, ruta: &str) -> Result<()> {
    let p = Path::new(ruta);
    if !p.is_dir() {
        return Err(Error::Invalid(if crate::idioma::ingles() { format!("«{ruta}» is not a folder") } else { format!("«{ruta}» no es una carpeta") }));
    }
    // Vigilar la propia biblioteca metería cada importación de vuelta en sí
    // misma, para siempre.
    if let (Ok(a), Ok(b)) = (p.canonicalize(), raiz.canonicalize()) {
        if a.starts_with(&b) || b.starts_with(&a) {
            return Err(Error::Invalid(
                crate::idioma::t("no se puede vigilar la biblioteca ni una carpeta que la contenga", "can't watch the library or a folder that contains it").into(),
            ));
        }
    }
    Ok(())
}

/// Enlaza `ruta`: crea en la biblioteca una carpeta con su nombre (dentro de
/// `padre`, si se dice) y la apunta como enlazada. Lo que hay dentro entra en
/// la primera pasada de [`sincronizar`], sin copiar nada.
pub fn anadir_enlazada(lib: &mut Library, ruta: &str, padre: Option<&str>) -> Result<String> {
    // Sin la barra del final: las rutas de dentro se comparan por su
    // principio, y `/fotos/` + `/` no es el principio de nada.
    //
    // Y con el separador del sistema: el diálogo de Windows da `C:/Fotos`, y
    // las rutas de dentro saldrían `C:/Fotos\viaje\a.png`. Funciona, pero
    // es lo que se ve en la ficha.
    let ruta: String = Path::new(ruta)
        .components()
        .collect::<PathBuf>()
        .to_string_lossy()
        .into_owned();
    let ruta = ruta.as_str();
    comprobar(lib.root(), ruta)?;
    let mut todas = cargar(lib.root())?;
    if todas.iter().any(|v| v.enlazada && v.ruta == ruta) {
        return Err(Error::Invalid(if crate::idioma::ingles() { format!("«{ruta}» is already linked") } else { format!("«{ruta}» ya está enlazada") }));
    }
    let carpeta = lib.carpeta_automatica(&nombre_de(Path::new(ruta)), padre, false)?;
    let id = crate::id::new_id();
    todas.push(Vigilada {
        id: id.clone(),
        ruta: ruta.to_string(),
        carpeta: Some(carpeta),
        desde_ms: 0,
        enlazada: true,
        ausentes: Vec::new(),
        fuera: Vec::new(),
    });
    guardar(lib.root(), &todas)?;
    Ok(id)
}

fn nombre_de(p: &Path) -> String {
    p.file_name()
        .map(|n| n.to_string_lossy().into_owned())
        .filter(|n| !n.trim().is_empty())
        .unwrap_or_else(|| p.to_string_lossy().into_owned())
}

/// Apunta que hasta `hasta_ms` ya está mirado.
pub fn marcar(raiz: &Path, id: &str, hasta_ms: u64) -> Result<()> {
    let mut todas = cargar(raiz)?;
    if let Some(v) = todas.iter_mut().find(|v| v.id == id) {
        v.desde_ms = v.desde_ms.max(hasta_ms);
        guardar(raiz, &todas)?;
    }
    Ok(())
}

/// Cuándo cambió por última vez, en ms: lo más reciente entre modificación y
/// cambio de estado.
#[cfg(unix)]
fn cuando(m: &std::fs::Metadata) -> u64 {
    use std::os::unix::fs::MetadataExt;
    let mtime = (m.mtime() as u64) * 1000 + (m.mtime_nsec() as u64) / 1_000_000;
    let ctime = (m.ctime() as u64) * 1000 + (m.ctime_nsec() as u64) / 1_000_000;
    mtime.max(ctime)
}

/// Windows no tiene «cambio de estado». Lo que más se le parece es la fecha de
/// creación: un archivo copiado o movido a la carpeta conserva su fecha de
/// modificación antigua, pero estrena la de creación. Así que se toma la más
/// reciente de las dos, que es lo que hace el `ctime` en Linux en ese caso.
#[cfg(not(unix))]
fn cuando(m: &std::fs::Metadata) -> u64 {
    let ms = |t: std::io::Result<std::time::SystemTime>| {
        t.ok()
            .and_then(|t| t.duration_since(std::time::UNIX_EPOCH).ok())
            .map(|d| d.as_millis() as u64)
            .unwrap_or(0)
    };
    ms(m.modified()).max(ms(m.created()))
}

/// Oculto a la manera de cada sistema. En todos, el punto delante: `.part`,
/// `.DS_Store`, las carpetas de configuración. En Windows además el atributo
/// de oculto, que es como marca él `desktop.ini`, `Thumbs.db` y compañía.
fn es_oculto(nombre: &std::ffi::OsStr, _m: &std::fs::Metadata) -> bool {
    if nombre.to_string_lossy().starts_with('.') {
        return true;
    }
    #[cfg(windows)]
    {
        use std::os::windows::fs::MetadataExt;
        const FILE_ATTRIBUTE_HIDDEN: u32 = 0x2;
        if _m.file_attributes() & FILE_ATTRIBUTE_HIDDEN != 0 {
            return true;
        }
    }
    false
}

/// Lo que hay en la carpeta que se puede importar y cambió después de
/// `desde_ms`, con su tamaño (para saber si se sigue escribiendo).
pub fn nuevos(v: &Vigilada) -> Vec<(PathBuf, u64)> {
    let mut out = Vec::new();
    recorrer(Path::new(&v.ruta), v.desde_ms, &mut out, 0);
    out.into_iter().map(|(p, len, _)| (p, len)).collect()
}

fn recorrer(dir: &Path, desde: u64, out: &mut Vec<(PathBuf, u64, u64)>, hondo: u32) {
    // Un tope de profundidad, por si alguien vigila algo con enlaces en bucle.
    if hondo > 12 {
        return;
    }
    let Ok(rd) = std::fs::read_dir(dir) else {
        return;
    };
    for e in rd.flatten() {
        let p = e.path();
        let nombre = e.file_name();
        let Ok(m) = std::fs::metadata(&p) else {
            continue;
        };
        // Ocultos fuera: `.part`, `.DS_Store`, las carpetas de configuración.
        if es_oculto(&nombre, &m) {
            continue;
        }
        if m.is_dir() {
            recorrer(&p, desde, out, hondo + 1);
        } else if m.is_file() {
            let ext = p.extension().and_then(|x| x.to_str()).unwrap_or("");
            let c = cuando(&m);
            if crate::medio::se_puede_guardar(ext) && c > desde {
                out.push((p, m.len(), c));
            }
        }
    }
}

// ------------------------------------------------------------ enlazadas

/// Todo lo que hay ahora en una carpeta enlazada que se puede guardar, con su
/// tamaño y cuándo cambió. `None` si la carpeta no está: un disco sin montar
/// no es una carpeta vacía, y tratarlo así mandaría todo a la papelera.
pub fn listar(v: &Vigilada) -> Option<Vec<(PathBuf, u64, u64)>> {
    let base = Path::new(&v.ruta);
    if !base.is_dir() {
        return None;
    }
    let mut out = Vec::new();
    recorrer(base, 0, &mut out, 0);
    out.sort();
    Some(out)
}

/// Lo que hizo una pasada de [`sincronizar`].
#[derive(Debug, Default)]
pub struct Sincronia {
    /// Lo que entró nuevo, en el orden en que entró.
    pub ids: Vec<String>,
    /// Lo que se movió o cambió de nombre en el disco y se siguió.
    pub movidos: usize,
    /// Lo que cambió en su sitio y se volvió a leer.
    pub cambiados: usize,
    /// Lo que dejó de estar y fue a la papelera.
    pub ausentes: usize,
    /// Lo que volvió y salió de la papelera.
    pub vueltos: usize,
    pub avisos: Vec<String>,
    pub fallidos: Vec<(PathBuf, String)>,
}

impl Sincronia {
    pub fn algo(&self) -> bool {
        !self.ids.is_empty() || self.movidos + self.cambiados + self.ausentes + self.vueltos > 0
    }
}

/// Pone la biblioteca de acuerdo con lo que hay en una carpeta enlazada.
///
/// `archivos` es lo que hay en el disco, ya quieto (ver el vigía del puente).
/// Se compara con lo enlazado que la biblioteca tiene bajo esa ruta:
///
/// - Lo que solo está en el disco entra, sin copiar, en la carpeta de la
///   biblioteca que refleja su subcarpeta (creándola si no está).
/// - Lo que solo está en la biblioteca se ha movido o ha desaparecido. Si su
///   inodo aparece entre lo nuevo con el mismo tamaño, es el mismo archivo en
///   otro sitio: se le cambia la ruta y la carpeta y conserva todo lo demás
///   (notas, etiquetas, estrellas). Si no, va a la papelera, y sale sola si
///   el archivo vuelve.
/// - Lo que está en los dos con otro tamaño cambió en su sitio: se vuelve a
///   leer su cara.
///
/// El disco no se toca nunca.
pub fn sincronizar(
    lib: &mut Library,
    id: &str,
    archivos: &[PathBuf],
    progreso: &(dyn Fn(usize, usize) + Sync),
) -> Result<Sincronia> {
    sincronizar_con(lib, id, archivos, progreso, &mut |_| {})
}

/// Lo mismo, avisando a `entraron` cada vez que entra una tanda de lo nuevo,
/// con la biblioteca ya al día: quien lo llama puede enseñar lo que va
/// entrando sin esperar a que acabe la carpeta entera.
pub fn sincronizar_con(
    lib: &mut Library,
    id: &str,
    archivos: &[PathBuf],
    progreso: &(dyn Fn(usize, usize) + Sync),
    entraron: &mut dyn FnMut(&mut Library),
) -> Result<Sincronia> {
    use std::collections::{HashMap, HashSet};

    let mut out = Sincronia::default();
    let Some(mut v) = cargar(lib.root())?.into_iter().find(|v| v.id == id) else {
        return Ok(out); // se desenlazó mientras tanto
    };
    if !v.enlazada {
        return Err(Error::Invalid(
            crate::idioma::t("esa carpeta no está enlazada", "that folder is not linked").into(),
        ));
    }
    let base = PathBuf::from(&v.ruta);
    if !base.is_dir() {
        return Ok(out);
    }

    // La carpeta de arriba. Si alguien la borró en la biblioteca, vuelve:
    // mientras el enlace siga, lo de dentro tiene que tener dónde estar.
    let raiz_carpeta = match v.carpeta.clone().filter(|c| lib.folders().existe(c)) {
        Some(c) => c,
        None => {
            let c = lib.carpeta_automatica(&nombre_de(&base), None, false)?;
            v.carpeta = Some(c.clone());
            c
        }
    };
    let reflejadas: HashSet<String> =
        lib.folders().con_descendientes(&raiz_carpeta).into_iter().collect();

    let prefijo = format!(
        "{}{}",
        v.ruta.trim_end_matches(['/', '\\']),
        std::path::MAIN_SEPARATOR
    );
    let conocidos = lib.index().enlazados_bajo(&prefijo)?;
    let por_ruta: HashSet<&str> = conocidos.iter().map(|e| e.ruta.as_str()).collect();

    let en_disco: HashMap<String, (PathBuf, u64)> = archivos
        .iter()
        .filter(|p| p.starts_with(&base))
        .filter_map(|p| {
            let m = std::fs::metadata(p).ok()?;
            Some((p.to_string_lossy().into_owned(), (p.clone(), m.len())))
        })
        .collect();

    // Lo apartado a mano solo sigue apartado mientras siga en el disco.
    v.fuera.retain(|r| en_disco.contains_key(r));
    let fuera: HashSet<String> = v.fuera.iter().cloned().collect();

    let mut nuevos: Vec<PathBuf> = en_disco
        .iter()
        .filter(|(r, _)| !por_ruta.contains(r.as_str()) && !fuera.contains(*r))
        .map(|(_, (p, _))| p.clone())
        .collect();
    nuevos.sort();
    let faltan: Vec<crate::index::Enlazado> = conocidos
        .iter()
        .filter(|e| !en_disco.contains_key(&e.ruta))
        .cloned()
        .collect();

    let mut ausentes: HashSet<String> = v.ausentes.iter().cloned().collect();
    let mut carpetas: HashMap<PathBuf, String> = HashMap::new();

    // Movidos: lo que falta se busca entre lo nuevo. Primero por inodo y
    // tamaño, que no lee nada; si no, por tamaño y contenido. Windows no da
    // inodo y entre discos cambia, y sin esto mover un archivo allí lo
    // mandaba a la papelera y lo metía otra vez sin sus notas.
    let mut por_inodo: HashMap<(u64, u64), String> = HashMap::new();
    let mut por_tamano: HashMap<u64, Vec<(String, String)>> = HashMap::new();
    for e in &faltan {
        if let Ok(it) = lib.load_item(&e.id) {
            if let Some(ino) = it.origin.inode {
                por_inodo.insert((ino, it.size), e.id.clone());
            }
            if !it.hash.is_empty() {
                por_tamano.entry(it.size).or_default().push((it.hash.clone(), e.id.clone()));
            }
        }
    }
    let mut seguidos: HashSet<String> = HashSet::new();
    if !faltan.is_empty() {
        let mut quedan = Vec::with_capacity(nuevos.len());
        for p in nuevos {
            let len = en_disco.get(&*p.to_string_lossy()).map(|x| x.1);
            let mut hallado = crate::import::inode_of(&p)
                .zip(len)
                .and_then(|k| por_inodo.remove(&k))
                .filter(|id| !seguidos.contains(id));
            if hallado.is_none() {
                // Solo se lee el archivo si hay algo que falta con su tamaño.
                if let Some(candidatos) = len.and_then(|l| por_tamano.get_mut(&l)) {
                    candidatos.retain(|(_, id)| !seguidos.contains(id));
                    if !candidatos.is_empty() {
                        if let Some(h) = crate::import::hash_de(&p) {
                            if let Some(k) = candidatos.iter().position(|(x, _)| *x == h) {
                                hallado = Some(candidatos.remove(k).1);
                            }
                        }
                    }
                }
            }
            let Some(item_id) = hallado else {
                quedan.push(p);
                continue;
            };
            let carpeta = reflejar(lib, &base, &raiz_carpeta, &p, &mut carpetas)?;
            let mut it = lib.load_item(&item_id)?;
            it.origin.path = Some(p.to_string_lossy().into_owned());
            it.origin.inode = crate::import::inode_of(&p);
            it.folders.retain(|f| !reflejadas.contains(f));
            it.folders.push(carpeta);
            if ausentes.remove(&item_id) {
                it.trashed = false;
                out.vueltos += 1;
            }
            lib.save_item(&it)?;
            seguidos.insert(item_id);
            out.movidos += 1;
        }
        nuevos = quedan;
    }

    // Lo que está en los dos sitios: si volvió, fuera de la papelera; si
    // cambió de tamaño, se vuelve a leer.
    let mut cambiados = Vec::new();
    for e in &conocidos {
        let Some((_, len)) = en_disco.get(&e.ruta) else { continue };
        if e.tirado && ausentes.remove(&e.id) {
            let mut it = lib.load_item(&e.id)?;
            it.trashed = false;
            lib.save_item(&it)?;
            out.vueltos += 1;
        }
        if *len != e.size {
            cambiados.push(e.id.clone());
        }
    }
    out.cambiados = crate::import::refrescar(lib, &cambiados)?;

    // Lo nuevo entra por subcarpeta: cada tanda, en la suya.
    let mut tandas: Vec<(String, Vec<PathBuf>)> = Vec::new();
    for p in nuevos {
        let carpeta = reflejar(lib, &base, &raiz_carpeta, &p, &mut carpetas)?;
        match tandas.iter_mut().find(|(c, _)| *c == carpeta) {
            Some((_, v)) => v.push(p),
            None => tandas.push((carpeta, vec![p])),
        }
    }
    let total: usize = tandas.iter().map(|(_, v)| v.len()).sum();
    let mut hechos = 0usize;
    // En trozos pequeños aunque la subcarpeta sea grande: después de cada uno
    // se avisa a `entraron`, y así la galería se va llenando mientras se lee
    // en vez de quedarse vacía hasta el final.
    const TROZO: usize = 12;
    for (carpeta, rutas) in tandas {
        let opts = crate::import::ImportOptions {
            mode: crate::item::OriginMode::Ref,
            recursive: false,
            // Un espejo: si el disco tiene dos veces lo mismo, la biblioteca
            // también. Lo repetido ya se encuentra con su carpeta inteligente.
            skip_duplicates: false,
            folder: Some(carpeta),
            ..Default::default()
        };
        for trozo in rutas.chunks(TROZO) {
            let ya = hechos;
            let r = crate::import::import(lib, trozo, &opts, &|n, _| progreso(ya + n, total))?;
            hechos += trozo.len();
            out.ids.extend(r.ids);
            for a in r.avisos {
                if !out.avisos.contains(&a) {
                    out.avisos.push(a);
                }
            }
            out.fallidos.extend(r.failed);
            if hechos < total {
                entraron(lib);
            }
        }
    }

    // Lo que falta y no se movió: a la papelera, apuntado para que vuelva.
    for e in &faltan {
        if seguidos.contains(&e.id) || e.tirado {
            continue;
        }
        let Ok(mut it) = lib.load_item(&e.id) else { continue };
        it.trashed = true;
        lib.save_item(&it)?;
        ausentes.insert(e.id.clone());
        out.ausentes += 1;
    }

    // Lo que ya no existe en la biblioteca (se vació la papelera) no se apunta.
    let mut ausentes: Vec<String> = ausentes
        .into_iter()
        .filter(|id| lib.index().get(id).ok().flatten().is_some())
        .collect();
    ausentes.sort();
    v.ausentes = ausentes;
    if out.algo() {
        v.desde_ms = crate::time::now_ms();
    }
    let mut todas = cargar(lib.root())?;
    if let Some(x) = todas.iter_mut().find(|x| x.id == v.id) {
        *x = v;
        guardar(lib.root(), &todas)?;
    }
    Ok(out)
}

/// La carpeta de la biblioteca que refleja la subcarpeta del disco donde está
/// `archivo`, creando lo que falte por el camino.
fn reflejar(
    lib: &mut Library,
    base: &Path,
    raiz_carpeta: &str,
    archivo: &Path,
    hechas: &mut std::collections::HashMap<PathBuf, String>,
) -> Result<String> {
    let dir = archivo.parent().unwrap_or(base);
    if let Some(c) = hechas.get(dir) {
        if lib.folders().existe(c) {
            return Ok(c.clone());
        }
    }
    let mut actual = raiz_carpeta.to_string();
    if let Ok(rel) = dir.strip_prefix(base) {
        for trozo in rel.components() {
            let nombre = trozo.as_os_str().to_string_lossy();
            actual = lib.carpeta_automatica(&nombre, Some(&actual), true)?;
        }
    }
    hechas.insert(dir.to_path_buf(), actual.clone());
    Ok(actual)
}

/// Antes de borrar para siempre: lo enlazado cuyo archivo sigue en el disco
/// se apunta como apartado, para que la siguiente pasada no lo vuelva a meter.
/// Quitar algo de la biblioteca no es quitarlo del disco, y lo uno no tiene
/// que deshacer lo otro.
pub fn apartar(lib: &Library, ids: &[String]) -> Result<()> {
    let mut todas = cargar(lib.root())?;
    if !todas.iter().any(|v| v.enlazada) {
        return Ok(());
    }
    let mut cambio = false;
    for id in ids {
        let Ok(it) = lib.load_item(id) else { continue };
        if it.origin.mode != crate::item::OriginMode::Ref {
            continue;
        }
        let Some(ruta) = it.origin.path else { continue };
        if !Path::new(&ruta).is_file() {
            continue;
        }
        for v in todas.iter_mut().filter(|v| v.enlazada) {
            if Path::new(&ruta).starts_with(&v.ruta) && !v.fuera.contains(&ruta) {
                v.fuera.push(ruta.clone());
                cambio = true;
            }
        }
    }
    if cambio {
        guardar(lib.root(), &todas)?;
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn primero_entra_todo_y_luego_solo_lo_nuevo() {
        let lib = tempfile::tempdir().unwrap();
        let disco = tempfile::tempdir().unwrap();
        std::fs::write(disco.path().join("a.png"), b"x").unwrap();
        std::fs::write(disco.path().join("notas.txt"), b"x").unwrap();
        std::fs::write(disco.path().join(".oculto.png"), b"x").unwrap();
        std::fs::create_dir(disco.path().join("sub")).unwrap();
        std::fs::write(disco.path().join("sub/b.jpg"), b"x").unwrap();

        let ruta = disco.path().to_str().unwrap();
        let id = anadir(lib.path(), ruta, Some("carpeta1")).unwrap();
        let v = cargar(lib.path()).unwrap().remove(0);
        let mut n: Vec<String> = nuevos(&v)
            .into_iter()
            .map(|(p, _)| p.file_name().unwrap().to_string_lossy().into_owned())
            .collect();
        n.sort();
        assert_eq!(n, vec!["a.png", "b.jpg"], "ni el txt ni el oculto");

        marcar(lib.path(), &id, crate::time::now_ms() + 1000).unwrap();
        let v = cargar(lib.path()).unwrap().remove(0);
        assert!(nuevos(&v).is_empty(), "lo ya mirado no vuelve");

        assert!(anadir(lib.path(), ruta, Some("carpeta1")).is_err(), "dos veces no");
        quitar(lib.path(), &id).unwrap();
        assert!(cargar(lib.path()).unwrap().is_empty());
    }

    fn png(p: &Path, tono: u8, ancho: u32) {
        std::fs::create_dir_all(p.parent().unwrap()).unwrap();
        image::RgbImage::from_pixel(ancho, 12, image::Rgb([tono, 10, 200]))
            .save(p)
            .unwrap();
    }

    fn pasada(lib: &mut Library, id: &str) -> Sincronia {
        let v = cargar(lib.root()).unwrap().into_iter().find(|v| v.id == id).unwrap();
        let archivos: Vec<PathBuf> = listar(&v).unwrap().into_iter().map(|(p, _, _)| p).collect();
        sincronizar(lib, id, &archivos, &|_, _| {}).unwrap()
    }

    fn por_ruta(lib: &Library, ruta: &Path) -> crate::Item {
        let id = lib
            .index()
            .enlazados_bajo("")
            .unwrap()
            .into_iter()
            .find(|e| Path::new(&e.ruta) == ruta)
            .unwrap_or_else(|| panic!("nada enlazado en {}", ruta.display()))
            .id;
        lib.load_item(&id).unwrap()
    }

    #[test]
    fn desenlazar_quita_lo_suyo_y_deja_el_disco() {
        let dir = tempfile::tempdir().unwrap();
        let mut lib = Library::create(&dir.path().join("x.grimorio"), "x").unwrap();
        let disco = dir.path().join("Grabaciones");
        png(&disco.join("a.png"), 10, 16);
        png(&disco.join("tomas/b.png"), 90, 16);
        // Algo de fuera, que no tiene que moverse.
        let suelto = dir.path().join("suelto.png");
        png(&suelto, 200, 16);
        let r = crate::import::import(&mut lib, &[suelto.clone()], &Default::default(), &|_, _| {}).unwrap();
        assert_eq!(r.ids.len(), 1);

        let id = anadir_enlazada(&mut lib, disco.to_str().unwrap(), None).unwrap();
        let raiz = cargar(lib.root()).unwrap()[0].carpeta.clone().unwrap();
        assert_eq!(pasada(&mut lib, &id).ids.len(), 2);

        let fuera = desenlazar(&mut lib, &id, &|_, _| {}).unwrap();
        assert_eq!(fuera, 2);
        assert!(cargar(lib.root()).unwrap().is_empty(), "ya no se vigila");
        assert!(lib.index().enlazados_bajo("").unwrap().iter().all(|e| e.tirado), "a la papelera");
        assert!(!lib.folders().existe(&raiz), "su carpeta se va");
        assert!(lib.index().get(&r.ids[0]).unwrap().is_some(), "lo de fuera sigue");
        // El disco, intacto.
        assert!(disco.join("a.png").is_file());
        assert!(disco.join("tomas/b.png").is_file());
    }

    #[test]
    fn una_enlazada_refleja_el_disco_sin_tocarlo() {
        let dir = tempfile::tempdir().unwrap();
        let mut lib = Library::create(&dir.path().join("x.grimorio"), "x").unwrap();
        let disco = dir.path().join("Referencias");
        png(&disco.join("a.png"), 10, 16);
        png(&disco.join("luz/b.png"), 90, 16);
        png(&disco.join("luz/noche/c.png"), 180, 16);
        std::fs::write(disco.join("notas.txt"), b"no entra").unwrap();

        let id = anadir_enlazada(&mut lib, &format!("{}/", disco.display()), None).unwrap();
        let v = cargar(lib.root()).unwrap().remove(0);
        assert!(v.enlazada);
        assert_eq!(v.ruta, disco.to_string_lossy(), "sin la barra del final");
        assert!(anadir_enlazada(&mut lib, disco.to_str().unwrap(), None).is_err(), "dos veces no");
        let raiz = v.carpeta.clone().unwrap();
        assert_eq!(lib.folders().ruta(&raiz), "Referencias");

        let s = pasada(&mut lib, &id);
        assert_eq!(s.ids.len(), 3);

        // Nada copiado: el original es el del disco.
        let b = por_ruta(&lib, &disco.join("luz/b.png"));
        assert_eq!(b.origin.mode, crate::item::OriginMode::Ref);
        assert_eq!(lib.original_path(&b), disco.join("luz/b.png"));
        assert!(!lib.item_dir(&b.id).join("original.png").exists());
        // Y en la carpeta que refleja la suya.
        assert_eq!(lib.folders().ruta(&b.folders[0]), "Referencias / luz");
        let c = por_ruta(&lib, &disco.join("luz/noche/c.png"));
        assert_eq!(lib.folders().ruta(&c.folders[0]), "Referencias / luz / noche");

        // Lo que pone una persona vive en la biblioteca.
        let mut b2 = b.clone();
        b2.note = Some("la luz del farol".into());
        lib.save_item(&b2).unwrap();

        // Otra pasada sin cambios no hace nada.
        assert!(!pasada(&mut lib, &id).algo());

        // Se mueve en el disco: se sigue, con su nota.
        std::fs::create_dir_all(disco.join("calle")).unwrap();
        std::fs::rename(disco.join("luz/b.png"), disco.join("calle/b.png")).unwrap();
        let s = pasada(&mut lib, &id);
        assert_eq!((s.movidos, s.ids.len(), s.ausentes), (1, 0, 0));
        let b = lib.load_item(&b.id).unwrap();
        assert_eq!(b.note.as_deref(), Some("la luz del farol"));
        assert_eq!(lib.original_path(&b), disco.join("calle/b.png"));
        assert_eq!(b.folders.len(), 1);
        assert_eq!(lib.folders().ruta(&b.folders[0]), "Referencias / calle");

        // Movido sin conservar el inodo (otro disco, o Windows, que no lo da):
        // se reconoce por el contenido.
        std::fs::copy(disco.join("calle/b.png"), disco.join("luz/b-copia.png")).unwrap();
        std::fs::remove_file(disco.join("calle/b.png")).unwrap();
        let s = pasada(&mut lib, &id);
        assert_eq!((s.movidos, s.ids.len(), s.ausentes), (1, 0, 0));
        let b = lib.load_item(&b.id).unwrap();
        assert_eq!(b.note.as_deref(), Some("la luz del farol"));
        assert_eq!(lib.original_path(&b), disco.join("luz/b-copia.png"));
        assert_eq!(lib.folders().ruta(&b.folders[0]), "Referencias / luz");

        // Cambia en su sitio: se vuelve a leer.
        png(&disco.join("a.png"), 10, 40);
        let s = pasada(&mut lib, &id);
        assert_eq!(s.cambiados, 1);
        assert_eq!(por_ruta(&lib, &disco.join("a.png")).width, 40);

        // Desaparece: a la papelera. Vuelve: sale sola.
        let a = por_ruta(&lib, &disco.join("a.png"));
        std::fs::remove_file(disco.join("a.png")).unwrap();
        assert_eq!(pasada(&mut lib, &id).ausentes, 1);
        assert!(lib.load_item(&a.id).unwrap().trashed);
        png(&disco.join("a.png"), 10, 40);
        assert_eq!(pasada(&mut lib, &id).vueltos, 1);
        assert!(!lib.load_item(&a.id).unwrap().trashed);

        // Lo que tira una persona se queda tirado aunque el archivo siga.
        let mut c2 = lib.load_item(&c.id).unwrap();
        c2.trashed = true;
        lib.save_item(&c2).unwrap();
        assert!(!pasada(&mut lib, &id).algo());
        assert!(lib.load_item(&c.id).unwrap().trashed);
        // Y borrado para siempre, no vuelve a entrar.
        apartar(&lib, &[c.id.clone()]).unwrap();
        lib.borrar_para_siempre(&[c.id.clone()], &|_, _| {}).unwrap();
        assert!(pasada(&mut lib, &id).ids.is_empty());
        assert!(disco.join("luz/noche/c.png").exists(), "el disco no se toca");

        // Sin la carpeta (un disco desmontado) no pasa nada.
        std::fs::rename(&disco, dir.path().join("fuera")).unwrap();
        let v = cargar(lib.root()).unwrap().remove(0);
        assert!(listar(&v).is_none());
        assert!(!sincronizar(&mut lib, &id, &[], &|_, _| {}).unwrap().algo());
        assert!(!lib.load_item(&a.id).unwrap().trashed);
    }

    #[test]
    fn no_se_vigila_la_propia_biblioteca() {
        let lib = tempfile::tempdir().unwrap();
        let ruta = lib.path().to_str().unwrap();
        assert!(anadir(lib.path(), ruta, None).is_err());
        assert!(anadir(lib.path(), "/no/existe/esto", None).is_err());
    }
}
