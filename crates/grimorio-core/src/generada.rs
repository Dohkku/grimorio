//! Cómo se generó una imagen, leído del propio archivo.
//!
//! Los programas que dibujan con IA dejan dentro del archivo lo que se les
//! pidió: el prompt, el modelo, la semilla. Aquí solo se lee eso; no hay ningún
//! modelo ni sale nada por la red. Se entienden cuatro formas de guardarlo:
//!
//!   * AUTOMATIC1111, Forge, Civitai: un texto, `parameters` en el PNG o el
//!     comentario del EXIF en JPEG y WebP;
//!   * ComfyUI: el grafo de nodos en JSON, `prompt` en el PNG o dentro de una
//!     etiqueta del EXIF en WebP;
//!   * InvokeAI: `invokeai_metadata`, en JSON;
//!   * NovelAI: la descripción y un `Comment` en JSON.
//!
//! Un archivo de internet puede traer cualquier cosa: cada lectura tiene tope,
//! y lo que no se entiende es como si no estuviera.

use crate::Library;
use rayon::prelude::*;
use serde_json::Value;
use std::collections::{BTreeMap, HashMap};
use std::fs::File;
use std::io::{Read, Seek, SeekFrom};
use std::path::Path;

/// Un grafo de ComfyUI grande pasa del mega; más de esto ya no es un prompt.
const TOPE: usize = 8 << 20;

#[derive(Debug, Clone, Default, PartialEq)]
pub struct Generada {
    pub prompt: String,
    pub negativo: String,
    pub modelo: String,
    pub semilla: String,
}

impl Generada {
    /// Como se escribe en la nota: una cosa por línea y solo lo que se sabe.
    pub fn nota(&self) -> String {
        use crate::idioma::t;
        [
            (t("prompt", "prompt"), &self.prompt),
            (t("negativo", "negative"), &self.negativo),
            (t("modelo", "model"), &self.modelo),
            (t("semilla", "seed"), &self.semilla),
        ]
        .iter()
        .filter(|(_, v)| !v.is_empty())
        .map(|(k, v)| format!("{k}: {v}"))
        .collect::<Vec<_>>()
        .join("\n")
    }
}

/// Las extensiones en las que merece la pena mirar.
pub fn puede_llevar(ext: &str) -> bool {
    matches!(ext.to_ascii_lowercase().as_str(), "png" | "jpg" | "jpeg" | "webp")
}

/// `None` si el archivo no dice nada de cómo se hizo.
pub fn leer(ruta: &Path) -> Option<Generada> {
    let mut f = File::open(ruta).ok()?;
    let mut cabeza = [0u8; 12];
    f.read_exact(&mut cabeza).ok()?;
    let textos = if cabeza.starts_with(b"\x89PNG\r\n\x1a\n") {
        textos_png(&mut f)
    } else if cabeza.starts_with(&[0xff, 0xd8]) {
        exif_jpeg(&mut f).map(|e| textos_exif(&e)).unwrap_or_default()
    } else if cabeza.starts_with(b"RIFF") && &cabeza[8..] == b"WEBP" {
        exif_webp(&mut f).map(|e| textos_exif(&e)).unwrap_or_default()
    } else {
        return None;
    };
    entender(&textos)
}

/// Lo que habría que apuntar en la nota de cada uno, por id. Los que ya tienen
/// nota no salen: lo escrito a mano no se toca.
pub fn notas(lib: &Library, ids: &[String]) -> HashMap<String, String> {
    let items: Vec<_> = ids.iter().filter_map(|id| lib.load_item(id).ok()).collect();
    let raiz = lib.root();
    items
        .par_iter()
        .filter(|i| i.note.as_deref().unwrap_or("").trim().is_empty() && puede_llevar(&i.ext))
        .filter_map(|i| Some((i.id.clone(), leer(&crate::library::original_en(raiz, i))?.nota())))
        .collect()
}

fn entender(t: &BTreeMap<String, String>) -> Option<Generada> {
    let json = |k: &str| t.get(k).and_then(|s| serde_json::from_str::<Value>(s).ok());
    let g = t
        .get("parameters")
        .and_then(|s| de_a1111(s))
        .or_else(|| json("prompt").and_then(|v| de_comfy(&v)))
        .or_else(|| json("invokeai_metadata").and_then(|v| de_invoke(&v)))
        .or_else(|| {
            // NovelAI firma en `Software`: una descripción suelta puede ser de
            // cualquier programa.
            t.get("Software").filter(|s| s.contains("NovelAI"))?;
            let c = json("Comment").unwrap_or(Value::Null);
            Some(Generada {
                prompt: t.get("Description").cloned().or_else(|| cadena(&c["prompt"])).unwrap_or_default(),
                negativo: cadena(&c["uc"]).unwrap_or_default(),
                modelo: t.get("Source").cloned().unwrap_or_default(),
                semilla: cadena(&c["seed"]).unwrap_or_default(),
            })
        })?;
    let limpia = Generada {
        prompt: g.prompt.trim().to_string(),
        negativo: g.negativo.trim().to_string(),
        modelo: g.modelo.trim().to_string(),
        semilla: g.semilla.trim().to_string(),
    };
    // Una semilla sola no le sirve a nadie para encontrar la imagen.
    (!limpia.prompt.is_empty()).then_some(limpia)
}

fn cadena(v: &Value) -> Option<String> {
    match v {
        Value::String(s) if !s.trim().is_empty() => Some(s.trim().to_string()),
        Value::Number(n) => Some(n.to_string()),
        _ => None,
    }
}

// --------------------------------------------------------------- los dialectos

fn de_a1111(s: &str) -> Option<Generada> {
    // La última línea son los ajustes. Sin ella, esto es otra cosa.
    let ajustes = s.rfind("\nSteps: ").map(|i| i + 1).or_else(|| s.starts_with("Steps: ").then_some(0))?;
    let (cuerpo, ajustes) = s.split_at(ajustes);
    let (prompt, negativo) = match cuerpo.find("Negative prompt:") {
        Some(i) => (&cuerpo[..i], &cuerpo[i + "Negative prompt:".len()..]),
        None => (cuerpo, ""),
    };
    let ajuste = |clave: &str| {
        let buscada = format!("{clave}: ");
        ajustes
            .split(", ")
            .find_map(|p| p.trim().strip_prefix(&buscada).map(|v| v.lines().next().unwrap_or("").to_string()))
            .unwrap_or_default()
    };
    Some(Generada {
        prompt: prompt.into(),
        negativo: negativo.into(),
        modelo: ajuste("Model"),
        semilla: ajuste("Seed"),
    })
}

/// El grafo de ComfyUI: `{"3": {"class_type": …, "inputs": {…}}}`, donde una
/// entrada es un valor o `["id del nodo", salida]`.
fn de_comfy(v: &Value) -> Option<Generada> {
    let nodos = v.as_object()?;
    let entrada = |k: &str| nodos.values().find_map(|n| cadena(&n["inputs"][k]));
    // Quien tiene entrada `positive` sabe cuál es cuál; con varios, el que
    // lleva la semilla, que es el que dibuja.
    let muestrea = nodos
        .values()
        .filter(|n| n["inputs"]["positive"].is_array())
        .max_by_key(|n| !n["inputs"]["seed"].is_null() || !n["inputs"]["noise_seed"].is_null());
    let (mut prompt, mut negativo) = (String::new(), String::new());
    if let Some(m) = muestrea {
        prompt = seguir(nodos, &m["inputs"]["positive"], "positive", 0).unwrap_or_default();
        negativo = seguir(nodos, &m["inputs"]["negative"], "negative", 0).unwrap_or_default();
    }
    if prompt.is_empty() {
        // Flujos sin `positive` (Flux y compañía): el texto más largo que
        // entre en un codificador.
        prompt = nodos
            .values()
            .filter(|n| n["class_type"].as_str().is_some_and(|c| c.contains("TextEncode")))
            .filter_map(|n| ["text", "t5xxl", "clip_l"].iter().find_map(|k| seguir(nodos, &n["inputs"][*k], k, 0)))
            .max_by_key(|s| s.len())?;
    }
    Some(Generada {
        prompt,
        negativo,
        modelo: ["ckpt_name", "unet_name", "model_name"].iter().find_map(|k| entrada(k)).unwrap_or_default(),
        semilla: ["seed", "noise_seed"].iter().find_map(|k| entrada(k)).unwrap_or_default(),
    })
}

/// Tira de un cable hasta dar con el texto que lo alimenta.
fn seguir(nodos: &serde_json::Map<String, Value>, v: &Value, lado: &str, hondo: u8) -> Option<String> {
    if let Some(s) = v.as_str() {
        return cadena(&Value::String(s.into()));
    }
    // El tope corta los grafos que se muerden la cola.
    if hondo > 24 {
        return None;
    }
    let entradas = nodos.get(v.get(0)?.as_str()?)?["inputs"].as_object()?;
    ["text", "t5xxl", "clip_l", "string", "value", lado, "conditioning", "conditioning_1"]
        .iter()
        .filter_map(|k| entradas.get(*k))
        .find_map(|e| seguir(nodos, e, lado, hondo + 1))
}

fn de_invoke(v: &Value) -> Option<Generada> {
    Some(Generada {
        prompt: cadena(&v["positive_prompt"])?,
        negativo: cadena(&v["negative_prompt"]).unwrap_or_default(),
        modelo: cadena(&v["model"]["name"]).or_else(|| cadena(&v["model"]["model_name"])).unwrap_or_default(),
        semilla: cadena(&v["seed"]).unwrap_or_default(),
    })
}

// ------------------------------------------------------------- los contenedores

/// Los textos de un PNG: `tEXt`, `zTXt` e `iTXt`. Se salta la imagen sin
/// leerla, así que da igual lo que pese.
fn textos_png(f: &mut File) -> BTreeMap<String, String> {
    let mut salida = BTreeMap::new();
    if f.seek(SeekFrom::Start(8)).is_err() {
        return salida;
    }
    let mut c = [0u8; 8];
    while f.read_exact(&mut c).is_ok() {
        let largo = u32::from_be_bytes([c[0], c[1], c[2], c[3]]) as usize;
        let tipo = &c[4..8];
        if tipo == b"IEND" {
            break;
        }
        if matches!(tipo, b"tEXt" | b"zTXt" | b"iTXt") && largo <= TOPE {
            let mut d = vec![0; largo];
            if f.read_exact(&mut d).is_err() || f.seek(SeekFrom::Current(4)).is_err() {
                break;
            }
            if let Some((k, v)) = texto_png(tipo, &d) {
                salida.insert(k, v);
            }
        } else if f.seek(SeekFrom::Current(largo as i64 + 4)).is_err() {
            break;
        }
    }
    salida
}

fn texto_png(tipo: &[u8], d: &[u8]) -> Option<(String, String)> {
    let corte = |d: &[u8]| d.iter().position(|b| *b == 0);
    let i = corte(d)?;
    let clave = latin1(&d[..i]);
    let resto = &d[i + 1..];
    let inflar = |z: &[u8]| miniz_oxide::inflate::decompress_to_vec_zlib_with_limit(z, TOPE).ok();
    let valor = match tipo {
        // Dice ser Latin-1, pero casi todos escriben UTF-8.
        b"tEXt" => suelto(resto),
        b"zTXt" => suelto(&inflar(resto.get(1..)?)?),
        _ => {
            let comprimido = *resto.first()? == 1;
            let r = resto.get(2..)?;
            let r = &r[corte(r)? + 1..];
            let r = &r[corte(r)? + 1..];
            if comprimido { suelto(&inflar(r)?) } else { suelto(r) }
        }
    };
    Some((clave, valor))
}

fn latin1(b: &[u8]) -> String {
    b.iter().map(|c| *c as char).collect()
}

fn suelto(b: &[u8]) -> String {
    std::str::from_utf8(b).map(str::to_string).unwrap_or_else(|_| latin1(b))
}

fn exif_jpeg(f: &mut File) -> Option<Vec<u8>> {
    f.seek(SeekFrom::Start(2)).ok()?;
    let mut c = [0u8; 4];
    loop {
        f.read_exact(&mut c).ok()?;
        // A partir de `SOS` ya es la imagen.
        if c[0] != 0xff || c[1] == 0xda {
            return None;
        }
        let largo = (u16::from_be_bytes([c[2], c[3]]) as usize).checked_sub(2)?;
        if c[1] == 0xe1 {
            let mut d = vec![0; largo];
            f.read_exact(&mut d).ok()?;
            if let Some(e) = d.strip_prefix(b"Exif\0\0") {
                return Some(e.to_vec());
            }
        } else {
            f.seek(SeekFrom::Current(largo as i64)).ok()?;
        }
    }
}

fn exif_webp(f: &mut File) -> Option<Vec<u8>> {
    f.seek(SeekFrom::Start(12)).ok()?;
    let mut c = [0u8; 8];
    loop {
        f.read_exact(&mut c).ok()?;
        let largo = u32::from_le_bytes([c[4], c[5], c[6], c[7]]) as usize;
        if &c[..4] == b"EXIF" && largo <= TOPE {
            let mut d = vec![0; largo];
            f.read_exact(&mut d).ok()?;
            return Some(d.strip_prefix(b"Exif\0\0").map(<[u8]>::to_vec).unwrap_or(d));
        }
        f.seek(SeekFrom::Current((largo + largo % 2) as i64)).ok()?;
    }
}

/// Lo que hay escrito en un EXIF: el comentario (`parameters`, como lo deja
/// A1111) y las etiquetas de texto con forma `prompt:{…}`, que es como guarda
/// ComfyUI el grafo en un WebP.
fn textos_exif(e: &[u8]) -> BTreeMap<String, String> {
    let mut salida = BTreeMap::new();
    let Some(pequeno) = e.get(..2).map(|b| b == b"II") else { return salida };
    let n16 = |i: usize| -> Option<usize> {
        let b: [u8; 2] = e.get(i..i.checked_add(2)?)?.try_into().ok()?;
        Some(if pequeno { u16::from_le_bytes(b) } else { u16::from_be_bytes(b) } as usize)
    };
    let n32 = |i: usize| -> Option<usize> {
        let b: [u8; 4] = e.get(i..i.checked_add(4)?)?.try_into().ok()?;
        Some(if pequeno { u32::from_le_bytes(b) } else { u32::from_be_bytes(b) } as usize)
    };
    // El directorio principal y el del EXIF, que cuelga de él. Nada más.
    let mut pendientes: Vec<usize> = n32(4).into_iter().collect();
    let mut vistos = 0;
    while let Some(dir) = pendientes.pop() {
        vistos += 1;
        if vistos > 2 {
            break;
        }
        for k in 0..n16(dir).unwrap_or(0) {
            let Some(p) = dir.checked_add(2 + k * 12) else { break };
            let (Some(etiqueta), Some(tipo), Some(cuantos), Some(valor)) =
                (n16(p), n16(p + 2), n32(p + 4), n32(p + 8))
            else {
                break;
            };
            if etiqueta == 0x8769 {
                pendientes.push(valor);
                continue;
            }
            let desde = if cuantos <= 4 { p + 8 } else { valor };
            let Some(d) = desde.checked_add(cuantos).and_then(|h| e.get(desde..h)) else { continue };
            if etiqueta == 0x9286 && d.len() > 8 {
                salida.insert("parameters".into(), comentario(&d[..8], &d[8..], pequeno));
            } else if tipo == 2 {
                let s = suelto(d);
                let s = s.trim_end_matches('\0');
                if let Some((clave, v)) = s.split_once(':') {
                    if v.trim_start().starts_with('{') {
                        salida.insert(clave.trim().to_lowercase(), v.to_string());
                    }
                }
            }
        }
    }
    salida
}

/// El comentario del EXIF dice en ocho letras cómo va escrito. En `UNICODE` no
/// dice en qué orden van los bytes: se prueba con el que deje más ceros en su
/// sitio, y si no hay manera, con el del propio EXIF.
fn comentario(marca: &[u8], d: &[u8], pequeno: bool) -> String {
    if !marca.starts_with(b"UNICODE") {
        return suelto(d).trim_end_matches('\0').to_string();
    }
    let ceros = |resto: usize| d.iter().skip(resto).step_by(2).filter(|b| **b == 0).count();
    let (pares, impares) = (ceros(0), ceros(1));
    let pequeno = if pares == impares { pequeno } else { impares > pares };
    let u: Vec<u16> = d
        .chunks_exact(2)
        .map(|b| if pequeno { u16::from_le_bytes([b[0], b[1]]) } else { u16::from_be_bytes([b[0], b[1]]) })
        .collect();
    String::from_utf16_lossy(&u).trim_end_matches('\0').to_string()
}

#[cfg(test)]
mod tests {
    use super::*;

    const A1111: &str = "a red fox, ink\non paper\nNegative prompt: blurry, text\nSteps: 20, Sampler: Euler a, CFG scale: 7, Seed: 1234, Size: 512x512, Model: dreamshaper_8, Version: v1.6";

    fn trozo(tipo: &[u8], d: &[u8]) -> Vec<u8> {
        let mut v = (d.len() as u32).to_be_bytes().to_vec();
        v.extend_from_slice(tipo);
        v.extend_from_slice(d);
        v.extend_from_slice(&[0; 4]);
        v
    }
    fn png(trozos: &[Vec<u8>]) -> Vec<u8> {
        let mut v = b"\x89PNG\r\n\x1a\n".to_vec();
        v.extend(trozo(b"IHDR", &[0; 13]));
        v.extend(trozo(b"IDAT", &[7; 300]));
        trozos.iter().for_each(|t| v.extend_from_slice(t));
        v.extend(trozo(b"IEND", b""));
        v
    }
    fn lee(bytes: &[u8]) -> Option<Generada> {
        let d = tempfile::tempdir().unwrap();
        let p = d.path().join("x");
        std::fs::write(&p, bytes).unwrap();
        leer(&p)
    }
    fn exif(comentario: &[u8], maker: &str) -> Vec<u8> {
        let mut e = b"II*\0\x08\0\0\0".to_vec();
        let maker = format!("{maker}\0");
        let entrada = |t: u16, tipo: u16, n: u32, v: u32| {
            [t.to_le_bytes().to_vec(), tipo.to_le_bytes().to_vec(), n.to_le_bytes().to_vec(), v.to_le_bytes().to_vec()].concat()
        };
        // 8 + 2 + 2·12 + 4 = 38; el segundo directorio mide 2 + 12 + 4 = 18.
        e.extend(2u16.to_le_bytes());
        e.extend(entrada(0x010f, 2, maker.len() as u32, 56 + comentario.len() as u32));
        e.extend(entrada(0x8769, 4, 1, 38));
        e.extend([0; 4]);
        e.extend(1u16.to_le_bytes());
        e.extend(entrada(0x9286, 7, comentario.len() as u32, 56));
        e.extend([0; 4]);
        e.extend_from_slice(comentario);
        e.extend_from_slice(maker.as_bytes());
        e
    }
    fn webp(e: &[u8]) -> Vec<u8> {
        let mut v = b"RIFF\0\0\0\0WEBPVP8 \x03\0\0\0abc\0EXIF".to_vec();
        v.extend((e.len() as u32).to_le_bytes());
        v.extend_from_slice(e);
        v
    }
    fn zorro() -> Generada {
        Generada {
            prompt: "a red fox, ink\non paper".into(),
            negativo: "blurry, text".into(),
            modelo: "dreamshaper_8".into(),
            semilla: "1234".into(),
        }
    }

    #[test]
    fn a1111_en_png_normal_y_comprimido() {
        let texto = [b"parameters\0".as_slice(), A1111.as_bytes()].concat();
        assert_eq!(lee(&png(&[trozo(b"tEXt", &texto)])), Some(zorro()));
        let z = miniz_oxide::deflate::compress_to_vec_zlib(A1111.as_bytes(), 6);
        assert_eq!(lee(&png(&[trozo(b"zTXt", &[b"parameters\0\0".as_slice(), &z].concat())])), Some(zorro()));
        assert_eq!(lee(&png(&[trozo(b"iTXt", &[b"parameters\0\x01\0\0\0".as_slice(), &z].concat())])), Some(zorro()));
    }

    #[test]
    fn a1111_en_el_exif_de_jpeg_y_webp() {
        for grande in [false, true] {
            let mut c = b"UNICODE\0".to_vec();
            A1111.encode_utf16().for_each(|u| c.extend(if grande { u.to_be_bytes() } else { u.to_le_bytes() }));
            let e = exif(&c, "Canon");
            assert_eq!(lee(&webp(&e)), Some(zorro()), "webp, grande={grande}");
            let app = [b"Exif\0\0".as_slice(), &e].concat();
            let mut j = vec![0xff, 0xd8, 0xff, 0xe0, 0, 4, 1, 2, 0xff, 0xe1];
            j.extend((app.len() as u16 + 2).to_be_bytes());
            j.extend(app);
            j.extend([0xff, 0xda, 0, 0, 0, 0]);
            assert_eq!(lee(&j), Some(zorro()), "jpeg, grande={grande}");
        }
    }

    #[test]
    fn comfyui_sigue_los_cables_del_grafo() {
        let g = r#"{"3":{"class_type":"KSampler","inputs":{"seed":42,"positive":["9",0],"negative":["7",0],"model":["4",0]}},
            "9":{"class_type":"ControlNetApply","inputs":{"conditioning":["6",0]}},
            "4":{"class_type":"CheckpointLoaderSimple","inputs":{"ckpt_name":"sdxl.safetensors"}},
            "6":{"class_type":"CLIPTextEncode","inputs":{"text":["8",0]}},
            "7":{"class_type":"CLIPTextEncode","inputs":{"text":"feo"}},
            "8":{"class_type":"PrimitiveString","inputs":{"value":"un faro de noche"}}}"#;
        let es = Generada { prompt: "un faro de noche".into(), negativo: "feo".into(), modelo: "sdxl.safetensors".into(), semilla: "42".into() };
        assert_eq!(lee(&png(&[trozo(b"tEXt", format!("prompt\0{g}").as_bytes())])), Some(es.clone()));
        assert_eq!(lee(&webp(&exif(b"ASCII\0\0\0", &format!("prompt:{g}")))), Some(es));
        // Uno que se muerde la cola acaba, y sin nada que decir.
        let bucle = r#"{"1":{"class_type":"KSampler","inputs":{"positive":["2",0]}},"2":{"class_type":"X","inputs":{"text":["2",0]}}}"#;
        assert_eq!(lee(&png(&[trozo(b"tEXt", format!("prompt\0{bucle}").as_bytes())])), None);
    }

    #[test]
    fn una_foto_normal_no_dice_nada() {
        assert_eq!(lee(&png(&[])), None);
        assert_eq!(lee(&png(&[trozo(b"tEXt", b"Description\0vacaciones")])), None);
        assert_eq!(lee(&png(&[trozo(b"tEXt", b"parameters\0cualquier cosa")])), None);
        assert_eq!(lee(b"no es una imagen, es un texto"), None);
        assert_eq!(lee(&webp(b"II*\0\xff\xff\xff\xff")), None);
        // Un trozo que dice medir más de lo que hay.
        assert_eq!(lee(b"\x89PNG\r\n\x1a\n\xff\xff\xff\xfftEXtab"), None);
    }

    #[test]
    fn la_nota_solo_lleva_lo_que_se_sabe() {
        let g = Generada { prompt: "un faro".into(), semilla: "7".into(), ..Default::default() };
        assert_eq!(g.nota().lines().count(), 2);
        assert!(g.nota().starts_with("prompt: un faro\n"));
    }
}
