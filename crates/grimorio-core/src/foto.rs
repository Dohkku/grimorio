//! Fotos en formatos que `image` no decodifica: HEIC, AVIF, JPEG XL y SVG.
//!
//! El SVG se dibuja aquí con `resvg`. Los demás los decodifica una herramienta
//! de fuera —ffmpeg, y si no puede, la de libheif o ImageMagick—, porque HEVC y
//! AV1 son códecs de vídeo enteros.
//!
//! El HEIC tiene trampa. Un iPhone parte la foto en decenas de teselas y mete al
//! lado la miniatura, el mapa de HDR y el de profundidad, cada uno como una
//! imagen más. A quien le pide «la imagen» sin más, ffmpeg le da la mayor que no
//! está partida: el mapa de HDR, que es la misma foto en gris. Por eso aquí se
//! lee del propio archivo cuál es la principal, cuánto mide y cómo va girada, se
//! montan las teselas a mano, y lo que salga se acepta solo si mide eso.

use crate::externo::{correr, correr_leyendo, Fallo, Temporal};
use crate::idioma::t;
use image::DynamicImage;
use serde_json::Value;
use std::path::Path;
use std::time::Duration;

pub const EXTENSIONES: &[&str] = &["heic", "heif", "hif", "avif", "jxl", "svg"];

const TOPE: Duration = Duration::from_secs(40);
/// Para lo que solo se mira en pequeño. Las medidas buenas van aparte.
pub const LADO_CARA: u32 = 2048;

pub fn es_foto(ext: &str) -> bool {
    EXTENSIONES.contains(&ext.to_ascii_lowercase().as_str())
}

/// La imagen y lo que mide el original. Con `lado`, no más grande que eso.
pub fn leer(ruta: &Path, ext: &str, lado: Option<u32>) -> Result<(DynamicImage, u32, u32), String> {
    if ext.eq_ignore_ascii_case("svg") {
        return de_svg(ruta, lado);
    }
    let salida = Temporal::nuevo("foto").map_err(|e| e.to_string())?;
    let (de, bmp) = (ruta.to_string_lossy(), salida.con_extension("bmp"));
    let bmp_s = bmp.to_string_lossy();
    // Sin comprimir: 24 megapíxeles en PNG son dos segundos más, para nada.
    let abre = || image::open(&bmp).map_err(|e| e.to_string());
    let principal = Principal::de(ruta);

    let mut fallo = t("no se pudo decodificar", "could not decode it").to_string();
    let mut prueba = |hecho: Result<(), Fallo>, quien: &str| -> Option<DynamicImage> {
        match hecho {
            Ok(()) => match abre() {
                Ok(img) if principal.as_ref().is_none_or(|p| p.cuadra(&img)) => return Some(img),
                Ok(_) => fallo = format!("{quien}: {}", t("no salió la foto principal", "the main photo did not come out")),
                Err(e) => fallo = format!("{quien}: {e}"),
            },
            Err(Fallo::NoEsta) => {}
            Err(f) => fallo = format!("{quien}: {f}"),
        }
        None
    };

    let mut img = None;
    if crate::externo::hay("ffmpeg") {
        let mut args: Vec<String> = ["-v", "error", "-y", "-i", &de].map(String::from).to_vec();
        args.extend(principal.as_ref().map(|p| p.filtro(&de)).unwrap_or_default());
        args.extend(["-frames:v", "1", "-pix_fmt", "bgr24", "-update", "1", &bmp_s].map(String::from));
        let args: Vec<&str> = args.iter().map(String::as_str).collect();
        img = prueba(correr("ffmpeg", &args, TOPE), "ffmpeg");
    }
    if img.is_none() && !ext.eq_ignore_ascii_case("jxl") {
        // No escribe BMP: PNG sin apretar.
        let png = salida.con_extension("png");
        let png_s = png.to_string_lossy();
        for quien in ["heif-dec", "heif-convert"] {
            let hecho = correr(quien, &[&de, &png_s], TOPE);
            if hecho.is_ok() {
                if let Ok(i) = image::open(&png) {
                    let _ = i.to_rgb8().save(&bmp);
                }
            }
            img = prueba(hecho, quien);
            if img.is_some() {
                break;
            }
        }
        let _ = std::fs::remove_file(&png);
    }
    if img.is_none() {
        let magick = if cfg!(windows) || crate::externo::hay("magick") { "magick" } else { "convert" };
        img = prueba(correr(magick, &[&format!("{de}[0]"), "-auto-orient", &bmp_s], TOPE), "ImageMagick");
    }
    let _ = std::fs::remove_file(&bmp);
    let Some(img) = img else {
        return Err(if crate::externo::hay("ffmpeg") {
            fallo
        } else {
            t("hace falta ffmpeg para ver esta foto", "ffmpeg is needed to see this photo").into()
        });
    };
    let (w, h) = (img.width(), img.height());
    let img = match lado {
        Some(l) if w.max(h) > l => img.resize(l, l, image::imageops::FilterType::Triangle),
        _ => img,
    };
    Ok((img, w, h))
}

fn de_svg(ruta: &Path, tope: Option<u32>) -> Result<(DynamicImage, u32, u32), String> {
    let bytes = std::fs::read(ruta).map_err(|e| e.to_string())?;
    // Lo que enlace fuera de sí mismo no se busca: un SVG de internet no tiene
    // por qué abrir archivos de este disco. Lo que lleve dentro, sí.
    let recursos = resvg::usvg::Resolvers {
        image_href: resvg::usvg::ImageHrefResolver {
            resolve_string: Box::new(|_, _, _| None),
            ..Default::default()
        },
        font: letras(),
    };
    let arbol = resvg::usvg::Tree::from_data(&bytes, &resvg::usvg::Options::default(), &recursos)
        .map_err(|e| e.to_string())?;
    let (w, h) = (arbol.size().width(), arbol.size().height());
    // Un icono de 16 px se dibuja grande: es un vector, y a su tamaño no se
    // vería más que una mancha.
    // Para la miniatura, ni un píxel más de los que se van a guardar: dibujar
    // cuatro mil iconos a 2048 era minuto y medio, y a 512 son segundos.
    let lado = match tope {
        None => 4096,
        Some(t) if w.max(h) <= 256.0 => t.min(512),
        Some(t) => t.min(crate::THUMB_PREVIEW),
    };
    let escala = lado as f32 / w.max(h);
    let (pw, ph) = ((w * escala).round().max(1.0) as u32, (h * escala).round().max(1.0) as u32);
    let mut lienzo = resvg::tiny_skia::Pixmap::new(pw, ph).ok_or("SVG 0×0")?;
    // Las miniaturas son JPEG, sin transparencia, y casi todo SVG está pensado
    // para papel blanco: en negro, un icono negro desaparecía.
    lienzo.fill(resvg::tiny_skia::Color::WHITE);
    resvg::render(&arbol, resvg::tiny_skia::Transform::from_scale(escala, escala), &mut lienzo.as_mut());
    let img = image::RgbaImage::from_raw(pw, ph, lienzo.take()).ok_or("SVG")?;
    Ok((DynamicImage::ImageRgba8(img), w.ceil() as u32, h.ceil() as u32))
}

/// Las letras del sistema: son cientos de archivos, así que se buscan una vez y
/// solo si algún SVG lleva texto.
fn letras() -> &'static resvg::usvg::FontdbResolver {
    static LETRAS: std::sync::OnceLock<resvg::usvg::FontdbResolver> = std::sync::OnceLock::new();
    LETRAS.get_or_init(resvg::usvg::FontdbResolver::system)
}

// ------------------------------------------------------ la principal de un HEIF

/// La imagen principal de un HEIC o un AVIF, según su cabecera.
#[derive(Debug, Clone, PartialEq)]
struct Principal {
    /// Sin girar.
    ancho: u32,
    alto: u32,
    /// Cuartos de vuelta a la izquierda.
    giro: u8,
    /// `Some(0)` espejo arriba-abajo, `Some(1)` izquierda-derecha.
    espejo: Option<u8>,
}

/// Las cajas de un tramo: tipo, principio y final de lo de dentro.
fn cajas(b: &[u8]) -> Vec<(&[u8], &[u8])> {
    let mut salida = Vec::new();
    let mut i = 0usize;
    while let Some(cab) = b.get(i..i + 8) {
        let corto = u32::from_be_bytes([cab[0], cab[1], cab[2], cab[3]]) as usize;
        let (largo, desde) = match corto {
            0 => (b.len() - i, 8),
            1 => match b.get(i + 8..i + 16) {
                Some(l) => (u64::from_be_bytes(l.try_into().unwrap_or_default()) as usize, 16),
                None => break,
            },
            n => (n, 8),
        };
        let Some(dentro) = i.checked_add(largo).and_then(|f| b.get(i + desde..f.min(b.len()))) else { break };
        if largo < desde {
            break;
        }
        salida.push((&cab[4..8], dentro));
        i += largo;
    }
    salida
}

fn caja<'a>(b: &'a [u8], tipo: &[u8]) -> Option<&'a [u8]> {
    cajas(b).into_iter().find(|(t, _)| *t == tipo).map(|(_, d)| d)
}

/// Un número de `n` bytes al principio de `b`, y lo que queda.
fn numero(b: &[u8], n: usize) -> Option<(u32, &[u8])> {
    let v = b.get(..n)?.iter().fold(0u32, |a, x| (a << 8) | *x as u32);
    Some((v, &b[n..]))
}

impl Principal {
    fn de(ruta: &Path) -> Option<Principal> {
        // La cabecera va delante y ocupa unos kilobytes; las fotos, detrás.
        use std::io::Read;
        let mut b = Vec::new();
        std::fs::File::open(ruta).ok()?.take(4 << 20).read_to_end(&mut b).ok()?;
        Self::leer(&b)
    }

    fn leer(b: &[u8]) -> Option<Principal> {
        let meta = caja(b, b"meta")?.get(4..)?;
        let pitm = caja(meta, b"pitm")?;
        let (cual, _) = numero(pitm.get(4..)?, if pitm[0] == 0 { 2 } else { 4 })?;
        let iprp = caja(meta, b"iprp")?;
        let props = cajas(caja(iprp, b"ipco")?);
        let ipma = caja(iprp, b"ipma")?;
        let (version, anchas) = (*ipma.first()?, ipma.get(3)? & 1 == 1);
        let (n, mut r) = numero(ipma.get(4..)?, 4)?;
        for _ in 0..n {
            let (id, resto) = numero(r, if version == 0 { 2 } else { 4 })?;
            let (k, resto) = numero(resto, 1)?;
            r = resto;
            let mut p = Principal { ancho: 0, alto: 0, giro: 0, espejo: None };
            for _ in 0..k {
                let (v, resto) = numero(r, if anchas { 2 } else { 1 })?;
                r = resto;
                let i = (v & if anchas { 0x7fff } else { 0x7f }) as usize;
                let Some((tipo, d)) = i.checked_sub(1).and_then(|i| props.get(i)) else { continue };
                match *tipo {
                    b"ispe" => {
                        let (w, d) = numero(d.get(4..)?, 4)?;
                        (p.ancho, p.alto) = (w, numero(d, 4)?.0);
                    }
                    b"irot" => p.giro = d.first()? & 3,
                    b"imir" => p.espejo = Some(d.first()? & 1),
                    _ => {}
                }
            }
            if id == cual {
                return (p.ancho > 0 && p.alto > 0).then_some(p);
            }
        }
        None
    }

    /// Si `img` puede ser esta foto ya girada.
    fn cuadra(&self, img: &DynamicImage) -> bool {
        let (w, h) = if self.giro % 2 == 1 { (self.alto, self.ancho) } else { (self.ancho, self.alto) };
        img.width().abs_diff(w) <= 2 && img.height().abs_diff(h) <= 2
    }

    /// Lo que hay que decirle a ffmpeg para que saque esta y no otra.
    fn filtro(&self, de: &str) -> Vec<String> {
        let dijo = correr_leyendo(
            "ffprobe",
            &["-v", "error", "-show_stream_groups", "-show_entries", "stream=index,width,height", "-of", "json", de],
            TOPE,
        )
        .ok()
        .and_then(|s| serde_json::from_str::<Value>(&s).ok())
        .unwrap_or(Value::Null);
        let es = |v: &Value| v["width"] == self.ancho && v["height"] == self.alto;
        // Partida en teselas: se pegan, se recorta lo que sobra del borde y se
        // gira aquí, porque ffmpeg no lleva el giro de la rejilla a las piezas.
        let rejilla = dijo["stream_groups"].as_array().into_iter().flatten().find_map(|g| {
            let c = &g["components"][0];
            let teselas = c["subcomponents"].as_array()?;
            (es(c) && !teselas.is_empty() && teselas.len() <= 1024).then_some((g, c, teselas))
        });
        if let Some((g, c, teselas)) = rejilla {
            // El índice de la tesela cuenta dentro del grupo.
            let global = |t: &Value| {
                let i = t["stream_index"].as_u64().unwrap_or(0) as usize;
                g["streams"][i]["index"].as_u64().unwrap_or(i as u64)
            };
            let entradas: String = teselas.iter().map(|t| format!("[0:{}]", global(t))).collect();
            let sitios: Vec<String> = teselas
                .iter()
                .map(|t| format!("{}_{}", t["tile_horizontal_offset"], t["tile_vertical_offset"]))
                .collect();
            let mut f = if teselas.len() > 1 {
                format!("{entradas}xstack=inputs={}:layout={}", teselas.len(), sitios.join("|"))
            } else {
                format!("{entradas}null")
            };
            f += &format!(
                ",crop={}:{}:{}:{}:exact=1",
                self.ancho, self.alto, c["horizontal_offset"], c["vertical_offset"]
            );
            f += match self.giro {
                1 => ",transpose=2",
                2 => ",hflip,vflip",
                3 => ",transpose=1",
                _ => "",
            };
            f += match self.espejo {
                Some(0) => ",vflip",
                Some(_) => ",hflip",
                None => "",
            };
            return vec!["-filter_complex".into(), f];
        }
        // De una pieza: la que mida lo que tiene que medir. El giro lo pone él.
        match dijo["streams"].as_array().into_iter().flatten().find(|s| es(s)) {
            Some(s) => vec!["-map".into(), format!("0:{}", s["index"])],
            None => Vec::new(),
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn en_caja(tipo: &[u8], dentro: &[u8]) -> Vec<u8> {
        [&(dentro.len() as u32 + 8).to_be_bytes(), tipo, dentro].concat()
    }

    /// La cabecera de un HEIC con dos imágenes: la 1 pequeña, la 2 principal.
    fn cabecera() -> Vec<u8> {
        let ispe = |w: u32, h: u32| en_caja(b"ispe", &[&[0; 4][..], &w.to_be_bytes(), &h.to_be_bytes()].concat());
        let ipco = en_caja(b"ipco", &[ispe(320, 240), ispe(4032, 3024), en_caja(b"irot", &[3])].concat());
        let ipma = en_caja(b"ipma", &[0, 0, 0, 0, 0, 0, 0, 2, 0, 1, 1, 1, 0, 2, 2, 0x82, 3]);
        let iprp = en_caja(b"iprp", &[ipco, ipma].concat());
        let pitm = en_caja(b"pitm", &[0, 0, 0, 0, 0, 2]);
        let meta = en_caja(b"meta", &[&[0; 4][..], &pitm, &iprp].concat());
        [en_caja(b"ftyp", b"heicmif1"), meta].concat()
    }

    #[test]
    fn la_principal_sale_de_la_cabecera_con_su_giro() {
        let p = Principal::leer(&cabecera()).unwrap();
        assert_eq!(p, Principal { ancho: 4032, alto: 3024, giro: 3, espejo: None });
        // La foto de pie, sí; tumbada o la pequeña, no.
        assert!(p.cuadra(&DynamicImage::new_luma8(3024, 4032)));
        assert!(!p.cuadra(&DynamicImage::new_luma8(4032, 3024)));
        assert!(!p.cuadra(&DynamicImage::new_luma8(240, 320)));
    }

    #[test]
    fn una_cabecera_cortada_no_rompe_nada() {
        let b = cabecera();
        for n in 0..b.len() {
            let _ = Principal::leer(&b[..n]);
        }
        assert_eq!(Principal::leer(b"\0\0\0\x04meta"), None);
        assert_eq!(Principal::leer(&[0xff; 64]), None);
    }

    #[test]
    fn los_formatos_de_siempre_tienen_cara() {
        let d = tempfile::tempdir().unwrap();
        let img = image::RgbaImage::from_pixel(32, 24, image::Rgba([9, 120, 200, 255]));
        for ext in ["tiff", "tga", "ico"] {
            let p = d.path().join(format!("a.{ext}"));
            img.save(&p).unwrap();
            let l = crate::medio::abrir(&p, ext, &std::fs::read(&p).unwrap()).unwrap();
            assert_eq!((l.ancho, l.alto, l.imagen.is_some()), (32, 24, true), "{ext}: {:?}", l.sin_imagen);
            // Y uno roto entra a ciegas en vez de quedarse fuera.
            assert!(crate::medio::abrir(&p, ext, b"nada").unwrap().imagen.is_none());
        }
    }

    #[test]
    fn un_svg_pequeno_se_dibuja_grande_y_dice_su_medida() {
        let d = tempfile::tempdir().unwrap();
        let p = d.path().join("i.svg");
        std::fs::write(&p, r##"<svg xmlns="http://www.w3.org/2000/svg" width="16" height="8"><rect width="8" height="8" fill="#f00"/></svg>"##).unwrap();
        let (img, w, h) = leer(&p, "svg", Some(400)).unwrap();
        assert_eq!((w, h, img.width(), img.height()), (16, 8, 400, 200));
        let rgb = img.to_rgb8();
        assert_eq!((rgb.get_pixel(100, 100).0, rgb.get_pixel(300, 100).0), ([255, 0, 0], [255, 255, 255]));
        std::fs::write(&p, "<svg").unwrap();
        assert!(leer(&p, "svg", None).is_err());
    }
}
