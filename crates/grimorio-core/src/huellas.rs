//! Las huellas de las imágenes, para «parecidas a esta».
//!
//! Aquí no se calculan: las saca `grim-recorte --huellas`, en su proceso y con
//! su modelo. Esto las guarda y las compara. Viven en `cache/huellas.bin`, que
//! es derivado: borrarlo solo cuesta volver a pasar por la biblioteca.
//!
//! El archivo es una cabecera y registros de tamaño fijo, uno detrás de otro:
//! el id, el principio del hash del original —si cambia, la huella ya no vale—
//! y los números. Solo crece; el último registro de un id es el bueno.

use crate::error::{Error, Result};
use crate::library::Library;
use std::collections::HashMap;
use std::io::{Seek, SeekFrom, Write};
use std::path::PathBuf;

pub const LARGO: usize = 384;
const CABECERA: &[u8; 8] = b"GRIMHUE1";
const ID: usize = 26;
const HASH: usize = 16;
const REGISTRO: usize = ID + HASH + LARGO;

type Tabla = HashMap<String, ([u8; HASH], Box<[i8]>)>;

fn ruta(lib: &Library) -> PathBuf {
    lib.root().join("cache").join("huellas.bin")
}

/// Todas, por id. Sin archivo, o con uno de otra cosa, ninguna.
fn cargar(lib: &Library) -> Tabla {
    let Ok(b) = std::fs::read(ruta(lib)) else { return Tabla::new() };
    let Some(cuerpo) = b.strip_prefix(CABECERA) else { return Tabla::new() };
    // Un registro a medias al final —se fue la luz— se queda fuera solo.
    cuerpo
        .chunks_exact(REGISTRO)
        .filter_map(|r| {
            let id = std::str::from_utf8(&r[..ID]).ok()?.to_string();
            let hash = r[ID..ID + HASH].try_into().ok()?;
            Some((id, (hash, r[ID + HASH..].iter().map(|x| *x as i8).collect())))
        })
        .collect()
}

fn principio(hash: &str) -> [u8; HASH] {
    let mut h = [b'0'; HASH];
    for (a, b) in h.iter_mut().zip(hash.bytes()) {
        *a = b;
    }
    h
}

/// Qué toca mirar, y cómo va la biblioteca.
#[derive(Debug, Default)]
pub struct PorMirar {
    /// `(id, previsualización)`, lo más cercano primero.
    pub lista: Vec<(String, PathBuf)>,
    pub miradas: usize,
    pub total: usize,
}

/// Las que faltan por mirar para comparar con `ids`, `tope` como mucho.
///
/// No se recorre la biblioteca entera por una búsqueda: van primero las
/// propias `ids` y detrás las que ya se sabe que tienen algo que ver, por lo
/// que dice el índice (carpetas, etiquetas, color y forma). Lo mirado se queda,
/// así que cada búsqueda sabe un poco más. Sin `ids`, las últimas que entraron.
pub fn por_mirar(lib: &Library, ids: &[String], tope: usize) -> Result<PorMirar> {
    let hay = cargar(lib);
    let todas = lib.index().para_comparar()?;
    let mut r = PorMirar::default();
    let bases: Vec<_> = todas.iter().filter(|x| ids.contains(&x.id)).collect();
    let mut vecinos: HashMap<String, u32> = HashMap::new();
    for id in ids {
        for (otro, n) in lib.index().vecinos(id)? {
            *vecinos.entry(otro).or_insert(0) += n;
        }
    }
    let cerca = |x: &crate::index::ParaComparar| -> f32 {
        if ids.contains(&x.id) {
            return f32::MAX;
        }
        let comun = vecinos.get(&x.id).copied().unwrap_or(0).min(4) as f32 * 0.4;
        let visto = bases
            .iter()
            .map(|b| {
                let color = match (b.color, x.color) {
                    (Some(p), Some(q)) => {
                        let d: f32 = (0..3).map(|i| (p[i] as f32 - q[i] as f32).powi(2)).sum();
                        1.0 - d.sqrt() / 442.0
                    }
                    _ => 0.0,
                };
                let forma = match (b.phash, x.phash) {
                    (Some(p), Some(q)) => 1.0 - crate::image_ops::hamming(p, q) as f32 / 64.0,
                    _ => 0.0,
                };
                color * 1.5 + forma
            })
            .fold(0.0, f32::max);
        comun + visto
    };
    let mut faltan: Vec<(f32, &str)> = Vec::new();
    for x in &todas {
        if hay.get(&x.id).is_some_and(|(h, _)| *h == principio(&x.hash)) {
            r.miradas += 1;
            r.total += 1;
            continue;
        }
        // Sin color ni forma no hubo imagen de la que sacarlos: un sonido sin
        // carátula no se mirará nunca, y contarlo dejaría la cuenta a medias.
        r.total += usize::from(x.color.is_some() || x.phash.is_some());
        if tope > 0 {
            faltan.push((if ids.is_empty() { 0.0 } else { cerca(x) }, &x.id));
        }
    }
    // Estable: a igual cercanía, las últimas que entraron.
    faltan.sort_by(|a, b| b.0.total_cmp(&a.0));
    r.lista = faltan
        .into_iter()
        .map(|(_, id)| (id.to_string(), lib.preview_path(id)))
        .filter(|(_, p)| p.is_file())
        .take(tope)
        .collect();
    Ok(r)
}

/// Apunta las recién sacadas, en hexadecimal como las da el programa.
pub fn guardar(lib: &Library, nuevas: &[(String, String)]) -> Result<usize> {
    let mut b = Vec::new();
    let mut n = 0;
    for (id, hex) in nuevas {
        let v: Option<Vec<u8>> = (0..hex.len() / 2)
            .map(|i| u8::from_str_radix(hex.get(i * 2..i * 2 + 2)?, 16).ok())
            .collect();
        let (Some(v), Ok(it)) = (v, lib.load_item(id)) else { continue };
        if v.len() != LARGO || id.len() != ID {
            continue;
        }
        b.extend_from_slice(id.as_bytes());
        b.extend_from_slice(&principio(&it.hash));
        b.extend_from_slice(&v);
        n += 1;
    }
    let p = ruta(lib);
    if let Some(d) = p.parent() {
        std::fs::create_dir_all(d).map_err(|e| Error::io(d, e))?;
    }
    let sano = std::fs::read(&p).ok().filter(|b| b.starts_with(CABECERA)).map(|b| b.len());
    // Con `write` y no con `append`: en Windows un archivo abierto solo para
    // añadir no se deja recortar.
    let mut f = std::fs::OpenOptions::new()
        .create(true)
        .write(true)
        .truncate(false)
        .open(&p)
        .map_err(|e| Error::io(&p, e))?;
    let empezar = |f: &mut std::fs::File, largo: usize| {
        f.set_len(largo as u64)?;
        f.seek(SeekFrom::End(0)).map(|_| ())
    };
    match sano {
        // Se cuadra antes de seguir: detrás de un registro a medias, todos los
        // demás se leerían corridos.
        Some(largo) => empezar(&mut f, CABECERA.len() + (largo - CABECERA.len()) / REGISTRO * REGISTRO),
        None => empezar(&mut f, 0).and_then(|_| f.write_all(CABECERA)),
    }
    .and_then(|_| f.write_all(&b))
    .map_err(|e| Error::io(&p, e))?;
    Ok(n)
}

const CLARO: f32 = 0.35;
const SUELO: f32 = 0.15;
const AL_MENOS: usize = 12;

/// Los más parecidos a `ids`, del más al menos. Con varios, a lo que tienen en
/// común. Lo que no se parece en nada no sale, aunque sobre sitio.
pub fn parecidas(lib: &Library, ids: &[String], tope: usize) -> Result<Vec<String>> {
    let hay = cargar(lib);
    let mut centro = vec![0f32; LARGO];
    let mut n = 0;
    for (_, v) in ids.iter().filter_map(|id| hay.get(id)) {
        let largo = v.iter().map(|x| (*x as f32).powi(2)).sum::<f32>().sqrt().max(1.0);
        centro.iter_mut().zip(v.iter()).for_each(|(c, x)| *c += *x as f32 / largo);
        n += 1;
    }
    if n == 0 {
        return Ok(Vec::new());
    }
    let mio = centro.iter().map(|x| x * x).sum::<f32>().sqrt().max(1e-6);
    let mut v: Vec<(f32, String)> = lib
        .index()
        .para_comparar()?
        .into_iter()
        .map(|x| x.id)
        .filter(|id| !ids.contains(id))
        .filter_map(|id| {
            let (_, v) = hay.get(&id)?;
            let (mut punto, mut largo) = (0f32, 0f32);
            for (c, x) in centro.iter().zip(v.iter()) {
                let x = *x as f32;
                punto += c * x;
                largo += x * x;
            }
            Some((punto / (mio * largo.sqrt().max(1.0)), id))
        })
        .filter(|(p, _)| *p > SUELO)
        .collect();
    v.sort_by(|a, b| b.0.total_cmp(&a.0));
    // Por debajo del parecido claro, solo hasta completar una docena: en una
    // biblioteca pequeña, dos estampas del mismo autor andan por 0,25, y dejarlas
    // fuera parecía que no hubiera nada.
    let claras = v.iter().filter(|(p, _)| *p > CLARO).count();
    v.truncate(claras.max(AL_MENOS));
    Ok(v.into_iter().take(tope).map(|(_, id)| id).collect())
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::import::{import, ImportOptions};

    fn hex(v: impl Fn(usize) -> i8) -> String {
        (0..LARGO).map(|i| format!("{:02x}", v(i) as u8)).collect()
    }

    fn faltan(lib: &Library) -> Vec<(String, PathBuf)> {
        por_mirar(lib, &[], usize::MAX).unwrap().lista
    }

    #[test]
    fn se_mira_primero_lo_cercano_y_con_tope() {
        let d = tempfile::tempdir().unwrap();
        let mut lib = Library::create(&d.path().join("b.grimorio"), "b").unwrap();
        let ids: Vec<String> = [[200u8, 10, 10], [10, 10, 200], [190, 20, 20], [10, 200, 10], [180, 30, 10]]
            .iter()
            .enumerate()
            .map(|(k, c)| {
                let p = d.path().join(format!("{k}.png"));
                image::RgbImage::from_pixel(20, 20 + k as u32, image::Rgb(*c)).save(&p).unwrap();
                import(&mut lib, &[p], &ImportOptions::default(), &|_, _| {}).unwrap().ids[0].clone()
            })
            .collect();
        let v = |lib: &Library, q: &[String], tope| por_mirar(lib, q, tope).unwrap().lista.into_iter().map(|x| x.0).collect::<Vec<_>>();
        // La propia y las dos rojas, sin tocar la azul ni la verde.
        assert_eq!(v(&lib, &ids[..1], 3), [ids[0].clone(), ids[2].clone(), ids[4].clone()]);
        let r = por_mirar(&lib, &ids[..1], 0).unwrap();
        assert_eq!((r.lista.len(), r.miradas, r.total), (0, 0, 5));
        // Lo que no tiene imagen no cuenta: no se podrá mirar nunca.
        let p = d.path().join("roto.wav");
        std::fs::write(&p, b"nada").unwrap();
        import(&mut lib, &[p], &ImportOptions::default(), &|_, _| {}).unwrap();
        assert_eq!(lib.index().para_comparar().unwrap().len(), 6);
        assert_eq!(por_mirar(&lib, &ids[..1], 0).unwrap().total, 5);
        guardar(&lib, &[(ids[0].clone(), hex(|_| 9)), (ids[2].clone(), hex(|_| 9))]).unwrap();
        assert_eq!(v(&lib, &ids[..1], 1), [ids[4].clone()], "lo mirado no se repite");
        assert_eq!(por_mirar(&lib, &[], 0).unwrap().miradas, 2);
        // Una etiqueta en común pesa más que un color algo más cercano.
        let mut it = lib.load_item(&ids[0]).unwrap();
        it.tags = vec!["mar".into(), "sal".into(), "sol".into(), "pez".into()];
        lib.save_item(&it).unwrap();
        let mut it2 = lib.load_item(&ids[1]).unwrap();
        it2.tags = it.tags.clone();
        lib.save_item(&it2).unwrap();
        assert_eq!(v(&lib, &ids[..1], 1), [ids[1].clone()]);
    }

    #[test]
    fn se_guardan_se_comparan_y_un_archivo_cortado_se_arregla() {
        let d = tempfile::tempdir().unwrap();
        let mut lib = Library::create(&d.path().join("b.grimorio"), "b").unwrap();
        let ids: Vec<String> = (0..4u8)
            .map(|k| {
                let p = d.path().join(format!("{k}.png"));
                image::RgbImage::from_pixel(20, 20, image::Rgb([k * 60, 5, 5])).save(&p).unwrap();
                import(&mut lib, &[p], &ImportOptions::default(), &|_, _| {}).unwrap().ids[0].clone()
            })
            .collect();
        assert_eq!(faltan(&lib).len(), 4);
        assert!(parecidas(&lib, &ids[..1], 9).unwrap().is_empty(), "sin huellas no se inventa nada");
        // 0 y 1 apuntan casi igual; 2, a medias; 3, al revés.
        let lote = vec![
            (ids[0].clone(), hex(|_| 100)),
            (ids[1].clone(), hex(|i| if i < 20 { -100 } else { 90 })),
            (ids[2].clone(), hex(|i| if i < 100 { -50 } else { 50 })),
            (ids[3].clone(), hex(|_| -100)),
            ("roto".into(), "zz".into()),
        ];
        assert_eq!(guardar(&lib, &lote[..2]).unwrap(), 2);
        let p = ruta(&lib);
        let mut b = std::fs::read(&p).unwrap();
        b.extend_from_slice(b"a medias");
        std::fs::write(&p, b).unwrap();
        assert_eq!(guardar(&lib, &lote[2..]).unwrap(), 2);
        assert!(faltan(&lib).is_empty());
        assert_eq!(parecidas(&lib, &ids[..1], 9).unwrap(), [ids[1].clone(), ids[2].clone()]);
        assert_eq!(parecidas(&lib, &ids[..1], 1).unwrap().len(), 1);
        // Lo tirado ni sale ni cuenta; un archivo ajeno se empieza de cero.
        let mut it = lib.load_item(&ids[1]).unwrap();
        it.trashed = true;
        lib.save_item(&it).unwrap();
        assert_eq!(parecidas(&lib, &ids[..1], 9).unwrap(), [ids[2].clone()]);
        std::fs::write(&p, "otra cosa").unwrap();
        assert_eq!(faltan(&lib).len(), 3);
        guardar(&lib, &lote[..1]).unwrap();
        assert_eq!(faltan(&lib).len(), 2);
    }
}
