//! Los lienzos: una mesa donde se colocan elementos de la biblioteca.
//!
//! Un lienzo es un elemento como otro cualquiera —tiene nombre, carpetas,
//! etiquetas, estrellas y miniatura— cuyo original es un `.lienzo`, un JSON:
//!
//! ```json
//! { "schema": 1, "id": "01J…", "piezas": [
//!     { "id": "01JKX7…", "x": 0, "y": 0, "w": 260 },
//!     { "texto": "probar con más aire", "x": 300, "y": 40, "w": 26 } ] }
//! ```
//!
//! Dentro solo hay **punteros**: qué elemento y dónde. La misma imagen puede
//! estar en cien lienzos sin ocupar nada, y girarla o cambiarle el nombre se ve
//! en todos. Quitarla de un lienzo no la toca; tirarla a la papelera la
//! esconde, y al recuperarla vuelve a su sitio, porque la pieza sigue apuntada.
//!
//! El alto no se guarda: sale de las medidas del elemento. En una nota, `w` es
//! el tamaño de la letra. El `id` de dentro solo hace distintos dos lienzos
//! vacíos: la importación se salta los archivos idénticos.

use crate::error::{Error, Result};
use crate::idioma::t;
use crate::import::{self, ImportOptions};
use crate::item::{write_atomic, Item, OriginMode};
use crate::library::Library;
use crate::registro::{Operacion, Parche};
use image::{imageops, DynamicImage, Rgb, RgbImage};
use serde::{Deserialize, Serialize};
use std::path::{Path, PathBuf};

pub const EXT: &str = "lienzo";

/// Más que esto no lo coloca nadie a mano; es el freno a un archivo roto.
const TOPE_PIEZAS: usize = 5000;

#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
pub struct Pieza {
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub id: Option<String>,
    #[serde(default, skip_serializing_if = "Option::is_none")]
    pub texto: Option<String>,
    pub x: f64,
    pub y: f64,
    pub w: f64,
    /// Se mira en gris, o del revés, en este lienzo y solo en él.
    #[serde(default, skip_serializing_if = "es_no")]
    pub gris: bool,
    #[serde(default, skip_serializing_if = "es_no")]
    pub espejo: bool,
}

fn es_no(b: &bool) -> bool {
    !*b
}

#[derive(Debug, Clone, Serialize, Deserialize)]
pub struct Documento {
    #[serde(default)]
    pub schema: u32,
    #[serde(default)]
    pub id: String,
    #[serde(default)]
    pub piezas: Vec<Pieza>,
}

impl Documento {
    fn nuevo(piezas: Vec<Pieza>) -> Documento {
        Documento { schema: 1, id: crate::id::new_id(), piezas }
    }

    pub fn leer(bytes: &[u8]) -> Option<Documento> {
        let mut d: Documento = serde_json::from_slice(bytes).ok()?;
        // Un número imposible descoloca la mesa entera: fuera esa pieza.
        d.piezas.retain(|p| {
            (p.id.is_some() || p.texto.is_some())
                && [p.x, p.y, p.w].iter().all(|v| v.is_finite() && v.abs() < 1e7)
                && p.w > 0.0
        });
        d.piezas.truncate(TOPE_PIEZAS);
        Some(d)
    }

    fn escribir(&self, ruta: &Path) -> Result<()> {
        let json = serde_json::to_vec(self).map_err(|e| Error::json(ruta, e))?;
        write_atomic(ruta, &json)
    }
}

/// Alto entre ancho de un elemento tal como se mira, con su giro.
pub fn proporcion(it: &Item) -> f64 {
    // Sin medidas (un sonido, una tipografía), la caja de su miniatura.
    if it.width == 0 || it.height == 0 {
        return 0.75;
    }
    let p = it.height as f64 / it.width as f64;
    if it.rotation % 180 == 90 { 1.0 / p } else { p }
}

/// Coloca `ids` en columnas, cada uno en la más corta, a partir de (x, y).
fn colocar(lib: &Library, ids: &[String], x: f64, y: f64) -> Vec<Pieza> {
    const ANCHO: f64 = 260.0;
    const AIRE: f64 = 20.0;
    let items: Vec<Item> = ids.iter().filter_map(|id| lib.load_item(id).ok()).collect();
    let columnas = (items.len() as f64).sqrt().ceil().max(1.0) as usize;
    let mut hasta = vec![y; columnas];
    items
        .iter()
        .map(|it| {
            let c = (0..columnas).min_by(|a, b| hasta[*a].total_cmp(&hasta[*b])).unwrap_or(0);
            let p = Pieza {
                id: Some(it.id.clone()),
                texto: None,
                x: x + c as f64 * (ANCHO + AIRE),
                y: hasta[c],
                w: ANCHO,
                gris: false,
                espejo: false,
            };
            hasta[c] += ANCHO * proporcion(it) + AIRE;
            p
        })
        .collect()
}

/// Un lienzo dentro de otro no se deja: se podría meter en sí mismo.
fn sin_lienzos(lib: &Library, ids: &[String]) -> Vec<String> {
    ids.iter().filter(|id| lib.load_item(id).is_ok_and(|i| i.ext != EXT)).cloned().collect()
}

pub fn crear(lib: &mut Library, nombre: &str, ids: &[String], carpeta: Option<&str>) -> Result<String> {
    let ids = sin_lienzos(lib, ids);
    let doc = Documento::nuevo(colocar(lib, &ids, 0.0, 0.0));
    let tmp = lib.temporal_de_version(EXT)?;
    doc.escribir(&tmp)?;
    let opts = ImportOptions {
        mode: OriginMode::Move,
        folder: carpeta.map(String::from),
        ..Default::default()
    };
    let informe = import::import(lib, &[tmp], &opts, &|_, _| {})?;
    let Some(id) = informe.ids.first().cloned() else {
        return Err(Error::Invalid(t("no se pudo crear el lienzo", "the canvas could not be created").into()));
    };
    let mut it = lib.load_item(&id)?;
    it.name = match nombre.trim() {
        "" => t("Lienzo", "Canvas").into(),
        n => n.into(),
    };
    it.origin.path = None;
    lib.save_item(&it)?;
    let mut op = Operacion::nueva(t("crear un lienzo", "create a canvas"));
    op.antes.push((id.clone(), Parche::papelera(true)));
    op.despues.push((id.clone(), Parche::papelera(false)));
    lib.anotar(op);
    Ok(id)
}

fn abrir(lib: &Library, id: &str) -> Result<(PathBuf, Documento)> {
    let it = lib.load_item(id)?;
    let ruta = lib.original_path(&it);
    let bytes = std::fs::read(&ruta).map_err(|e| Error::io(&ruta, e))?;
    let doc = (it.ext == EXT).then(|| Documento::leer(&bytes)).flatten();
    match doc {
        Some(d) => Ok((ruta, d)),
        None => Err(Error::Invalid(t("ese archivo no es un lienzo", "that file is not a canvas").into())),
    }
}

pub fn piezas(lib: &Library, id: &str) -> Result<Vec<Pieza>> {
    Ok(abrir(lib, id)?.1.piezas)
}

/// Guarda cómo han quedado las piezas. Con `cara` se rehace además la
/// miniatura, que es lo que cuesta: se pide al cerrar, no a cada movimiento.
pub fn guardar(lib: &mut Library, id: &str, piezas: Vec<Pieza>, cara: bool) -> Result<()> {
    let (ruta, mut doc) = abrir(lib, id)?;
    doc.piezas = piezas;
    doc.escribir(&ruta)?;
    if cara {
        import::refrescar(lib, &[id.to_string()])?;
    }
    Ok(())
}

/// Suma elementos a la derecha de lo que haya. Los que ya están no se repiten.
pub fn anadir(lib: &mut Library, id: &str, ids: &[String]) -> Result<usize> {
    let mut piezas = piezas(lib, id)?;
    let nuevos: Vec<String> = sin_lienzos(lib, ids)
        .into_iter()
        .filter(|n| !piezas.iter().any(|p| p.id.as_ref() == Some(n)))
        .collect();
    let derecha = piezas.iter().filter(|p| p.id.is_some()).map(|p| p.x + p.w).fold(f64::NAN, f64::max);
    let arriba = piezas.iter().filter(|p| p.id.is_some()).map(|p| p.y).fold(f64::NAN, f64::min);
    let (x, y) = if derecha.is_nan() { (0.0, 0.0) } else { (derecha + 40.0, arriba) };
    let puestas = colocar(lib, &nuevos, x, y);
    let n = puestas.len();
    if n > 0 {
        piezas.extend(puestas);
        guardar(lib, id, piezas, true)?;
    }
    Ok(n)
}

// ------------------------------------------------------------------- la cara

/// La miniatura de un lienzo: sus piezas en pequeño, dibujadas con las
/// previsualizaciones que ya hay. `ruta` es la del `.lienzo`; la biblioteca se
/// busca subiendo desde ella. Suelto, fuera de una, sale la mesa vacía.
pub fn dibujar(ruta: &Path, bytes: &[u8]) -> Option<DynamicImage> {
    let doc = Documento::leer(bytes)?;
    let raiz = ruta.ancestors().find(|d| d.join("library.json").is_file());
    const FONDO: Rgb<u8> = Rgb([0x1c, 0x1b, 0x22]);
    const TAPADO: Rgb<u8> = Rgb([0x3a, 0x38, 0x44]);

    let items: Vec<(&Pieza, Item)> = raiz
        .map(|raiz| {
            doc.piezas
                .iter()
                .filter_map(|p| {
                    let id = p.id.as_ref()?;
                    let it = Item::read(&crate::index::Index::item_json_path(raiz, id)).ok()?;
                    (!it.trashed).then_some((p, it))
                })
                .collect()
        })
        .unwrap_or_default();
    let (Some(raiz), false) = (raiz, items.is_empty()) else {
        return Some(DynamicImage::ImageRgb8(RgbImage::from_pixel(800, 600, FONDO)));
    };
    let borde = |f: &dyn Fn(&Pieza, f64) -> f64, mayor: bool| {
        items
            .iter()
            .map(|(p, it)| f(p, p.w * proporcion(it)))
            .fold(if mayor { f64::MIN } else { f64::MAX }, |a, b| if mayor { a.max(b) } else { a.min(b) })
    };
    let (x0, y0) = (borde(&|p, _| p.x, false), borde(&|p, _| p.y, false));
    let (w, h) = (borde(&|p, _| p.x + p.w, true) - x0, borde(&|p, h| p.y + h, true) - y0);
    // Ni una tira ni una torre: en la galería no se vería nada.
    let alto = (1200.0 * h / w).clamp(720.0, 1800.0);
    let escala = (1120.0 / w).min((alto - 80.0) / h);
    let (ox, oy) = ((1200.0 - w * escala) / 2.0, (alto - h * escala) / 2.0);
    let mut mesa = RgbImage::from_pixel(1200, alto as u32, FONDO);
    for (p, it) in &items {
        let pw = (p.w * escala).round().max(1.0) as u32;
        let ph = (p.w * proporcion(it) * escala).round().max(1.0) as u32;
        // Lo marcado +18 va tapado siempre: la cara de un lienzo la ve también
        // quien tiene puesto el modo seguro.
        let img = if it.adult {
            None
        } else {
            // Por los bytes: la de algo transparente es PNG, se llame como se llame.
            std::fs::read(crate::library::preview_path(raiz, &it.id)).ok().and_then(|b| crate::image_ops::decode(&b).ok())
        };
        let img = match img {
            Some(i) => {
                let i = crate::image_ops::sobre_blanco(&i);
                let i = match it.rotation % 360 {
                    90 => imageops::rotate90(&i),
                    180 => imageops::rotate180(&i),
                    270 => imageops::rotate270(&i),
                    _ => i,
                };
                let mut i = imageops::resize(&i, pw, ph, imageops::FilterType::Triangle);
                if p.espejo != it.mirror {
                    imageops::flip_horizontal_in_place(&mut i);
                }
                if p.gris {
                    for px in i.pixels_mut() {
                        let l = (px[0] as f32 * 0.2126 + px[1] as f32 * 0.7152 + px[2] as f32 * 0.0722).round() as u8;
                        *px = Rgb([l, l, l]);
                    }
                }
                i
            }
            None => RgbImage::from_pixel(pw, ph, TAPADO),
        };
        imageops::overlay(
            &mut mesa,
            &img,
            (ox + (p.x - x0) * escala).round() as i64,
            (oy + (p.y - y0) * escala).round() as i64,
        );
    }
    Some(DynamicImage::ImageRgb8(mesa))
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::Query;

    fn montar(n: u8) -> (tempfile::TempDir, Library, Vec<String>) {
        let d = tempfile::tempdir().unwrap();
        let mut lib = Library::create(&d.path().join("b.grimorio"), "b").unwrap();
        let ids = (0..n)
            .map(|k| {
                let p = d.path().join(format!("f{k}.png"));
                RgbImage::from_pixel(100, 50, Rgb([200, k * 40, 10])).save(&p).unwrap();
                import::import(&mut lib, &[p], &ImportOptions::default(), &|_, _| {}).unwrap().ids[0].clone()
            })
            .collect();
        (d, lib, ids)
    }

    #[test]
    fn nace_con_sus_piezas_y_se_ve_como_un_elemento_mas() {
        let (_d, mut lib, ids) = montar(3);
        let id = crear(&mut lib, "Ideas", &ids, None).unwrap();
        let it = lib.load_item(&id).unwrap();
        assert_eq!((it.name.as_str(), it.kind), ("Ideas", crate::Familia::Lienzo));
        assert!(it.width > 0 && lib.preview_path(&id).is_file(), "con cara");
        let ps = piezas(&lib, &id).unwrap();
        assert_eq!(ps.len(), 3);
        // Dos columnas: la tercera va debajo de la primera, sin pisarla.
        assert_eq!((ps[2].x, ps[2].y), (0.0, 260.0 * 0.5 + 20.0));
        let q = Query { familias: vec![crate::Familia::Lienzo], ..Default::default() };
        assert_eq!(lib.index().search(&q).unwrap().len(), 1);
        // Dos vacíos no son el mismo archivo.
        let a = crear(&mut lib, "", &[], None).unwrap();
        let b = crear(&mut lib, "", &[], None).unwrap();
        assert_ne!(a, b);
        lib.deshacer(&|_, _| {}).unwrap().unwrap();
        assert!(lib.load_item(&b).unwrap().trashed);
    }

    #[test]
    fn son_punteros_y_no_copias() {
        let (_d, mut lib, ids) = montar(3);
        let id = crear(&mut lib, "x", &ids[..2], None).unwrap();
        let ruta = lib.original_path(&lib.load_item(&id).unwrap());
        assert!(std::fs::metadata(&ruta).unwrap().len() < 300);
        assert_eq!(anadir(&mut lib, &id, &ids).unwrap(), 1, "solo la que faltaba");
        assert_eq!(anadir(&mut lib, &id, &[id.clone()]).unwrap(), 0, "ni a sí mismo");
        // A la papelera: su pieza se queda apuntada, pero no se dibuja.
        let cara = |lib: &Library| std::fs::read(lib.preview_path(&id)).unwrap();
        let antes = cara(&lib);
        let mut it = lib.load_item(&ids[0]).unwrap();
        it.trashed = true;
        lib.save_item(&it).unwrap();
        let ps = piezas(&lib, &id).unwrap();
        assert_eq!(ps.len(), 3);
        guardar(&mut lib, &id, ps, true).unwrap();
        assert_ne!(antes, cara(&lib));
    }

    #[test]
    fn el_gris_y_el_espejo_son_del_lienzo_y_no_del_elemento() {
        let (_d, mut lib, ids) = montar(1);
        let id = crear(&mut lib, "x", &ids, None).unwrap();
        let ruta = lib.original_path(&lib.load_item(&id).unwrap());
        assert!(!std::fs::read_to_string(&ruta).unwrap().contains("gris"), "sin ellos no se escriben");
        let foto = std::fs::read(lib.original_path(&lib.load_item(&ids[0]).unwrap())).unwrap();
        let mut ps = piezas(&lib, &id).unwrap();
        ps[0].gris = true;
        ps[0].espejo = true;
        guardar(&mut lib, &id, ps.clone(), true).unwrap();
        assert_eq!(piezas(&lib, &id).unwrap(), ps);
        let cara = image::open(lib.preview_path(&id)).unwrap().to_rgb8();
        let c = cara.get_pixel(cara.width() / 2, cara.height() / 2);
        assert!(c[0].abs_diff(c[1]) < 4 && c[1].abs_diff(c[2]) < 4, "la cara también, en gris: {c:?}");
        assert_eq!(foto, std::fs::read(lib.original_path(&lib.load_item(&ids[0]).unwrap())).unwrap());
    }

    #[test]
    fn guardar_mueve_y_un_archivo_raro_no_rompe_nada() {
        let (_d, mut lib, ids) = montar(1);
        let id = crear(&mut lib, "x", &ids, None).unwrap();
        let mut ps = piezas(&lib, &id).unwrap();
        ps[0].x = -500.0;
        ps.push(Pieza { id: None, texto: Some("una nota".into()), x: 0.0, y: 0.0, w: 26.0, gris: false, espejo: false });
        guardar(&mut lib, &id, ps.clone(), false).unwrap();
        assert_eq!(piezas(&lib, &id).unwrap(), ps);
        assert!(guardar(&mut lib, &ids[0], ps, false).is_err(), "una foto no es un lienzo");
        let d = Documento::leer(br#"{"piezas":[{"id":"a","x":1e300,"y":0,"w":5},{"x":0,"y":0,"w":5},{"id":"b","x":0,"y":0,"w":-1}]}"#);
        assert!(d.unwrap().piezas.is_empty());
        assert!(dibujar(Path::new("/nada/x.lienzo"), b"{}").is_some());
        assert!(dibujar(Path::new("/nada/x.lienzo"), b"no").is_none());
    }
}
