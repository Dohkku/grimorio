//! `grim mcp` — la biblioteca para un asistente (Claude, Codex…), por MCP.
//!
//! Model Context Protocol: JSON-RPC 2.0, un mensaje por línea, por la entrada
//! y la salida estándar. El asistente lanza este proceso y le pide cosas: buscar,
//! ver una imagen, etiquetar. Los nombres y las descripciones van en inglés
//! porque quien los lee es el modelo.
//!
//! Tres reglas:
//!   * Nada se borra ni se tira desde aquí. Lo peor que puede hacer un
//!     asistente despistado es etiquetar mal.
//!   * Con la aplicación abierta los cambios los hace **ella**: se le mandan
//!     por la puerta (app/src/puerta.h), se ven al momento y Ctrl+Z los
//!     deshace. Con ella cerrada se escriben aquí.
//!   * Lo marcado como +18 no sale, salvo que se arranque con `--con-adultos`:
//!     lo que se enseña a un asistente suele acabar en el servidor de alguien.

use crate::{nativo, open_lib, resolver_id, Cli};
use grimorio_core::{filtro, library, Item, Library, Parche, Query};
use serde_json::{json, Value};
use std::io::{BufRead, Write};

type Res<T> = Result<T, Box<dyn std::error::Error>>;

const PROTOCOLOS: [&str; 3] = ["2025-06-18", "2025-03-26", "2024-11-05"];

pub fn correr(cli: &Cli, adultos: bool) -> Res<()> {
    // Que falle al arrancar y no en la primera pregunta, si no hay biblioteca.
    open_lib(cli)?;
    let mut salida = std::io::stdout().lock();
    for linea in std::io::stdin().lock().lines() {
        let linea = linea?;
        if linea.trim().is_empty() {
            continue;
        }
        let respuesta = match serde_json::from_str::<Value>(&linea) {
            Ok(p) => atender(cli, adultos, &p),
            Err(e) => Some(fallo(Value::Null, -32700, &format!("parse error: {e}"))),
        };
        if let Some(r) = respuesta {
            writeln!(salida, "{r}")?;
            salida.flush()?;
        }
    }
    Ok(())
}

fn fallo(id: Value, codigo: i32, mensaje: &str) -> Value {
    json!({ "jsonrpc": "2.0", "id": id, "error": { "code": codigo, "message": mensaje } })
}

/// `None` si es una notificación, que no se contesta.
fn atender(cli: &Cli, adultos: bool, p: &Value) -> Option<Value> {
    let id = p.get("id")?.clone();
    let resultado = match p["method"].as_str().unwrap_or("") {
        "initialize" => {
            let pedido = p["params"]["protocolVersion"].as_str().unwrap_or("");
            let version = PROTOCOLOS.iter().find(|v| **v == pedido).unwrap_or(&PROTOCOLOS[0]);
            json!({
                "protocolVersion": version,
                "capabilities": { "tools": {} },
                "serverInfo": { "name": "grimorio", "version": env!("CARGO_PKG_VERSION") },
                "instructions": "Grimorio is the user's local visual reference library. \
                    Search first, then look at images with view_image before describing or \
                    tagging them. Reuse existing tags (list_tags) instead of inventing variants."
            })
        }
        "ping" => json!({}),
        "tools/list" => json!({ "tools": herramientas() }),
        "tools/call" => {
            let nombre = p["params"]["name"].as_str().unwrap_or("");
            match llamar(cli, adultos, nombre, &p["params"]["arguments"]) {
                Ok(contenido) => json!({ "content": contenido }),
                // Un fallo de la herramienta va como resultado, para que el
                // modelo lo lea y corrija; no como error del protocolo.
                Err(e) => json!({ "content": texto(e.to_string()), "isError": true }),
            }
        }
        otro => return Some(fallo(id, -32601, &format!("method not found: {otro}"))),
    };
    Some(json!({ "jsonrpc": "2.0", "id": id, "result": resultado }))
}

fn herramientas() -> Value {
    let ids = json!({ "type": "array", "items": { "type": "string" }, "minItems": 1,
                      "description": "Item ids, as returned by search_library" });
    let lista = |d: &str| json!({ "type": "array", "items": { "type": "string" }, "description": d });
    let una = |nombre: &str, que: &str, props: Value, hacen_falta: &[&str], lee: bool| {
        json!({
            "name": nombre,
            "description": que,
            "inputSchema": { "type": "object", "properties": props, "required": hacen_falta },
            "annotations": { "readOnlyHint": lee, "destructiveHint": false, "openWorldHint": false }
        })
    };
    json!([
        una("search_library",
            "Search the library. Plain words match name, tags, note and source. Filters: #tag, \
             #a|b (either), -#tag (exclude), (#a type:video | stars:5) (either side, can nest), type:image|video|audio|document|font|model|raw|web, \
             stars:>=4, ext:png, color:#1f6b72, date:7d, date:2026-10, tagged:no. \
             An empty query lists the most recent items.",
            json!({
                "query": { "type": "string" },
                "folder": { "type": "string", "description": "Folder id, to search only inside it and its subfolders" },
                "limit": { "type": "integer", "minimum": 1, "maximum": 100, "default": 30 },
                "offset": { "type": "integer", "minimum": 0, "default": 0 }
            }), &[], true),
        una("get_item", "Everything known about one item: tags, note, source, palette, folders and file path.",
            json!({ "id": { "type": "string" } }), &["id"], true),
        una("view_image", "Look at an item: returns its preview (up to 1024 px). For video, PDF or 3D it is the cover image.",
            json!({ "id": { "type": "string" } }), &["id"], true),
        una("list_folders", "The folder tree, with ids.", json!({}), &[], true),
        una("list_tags", "Tags in use, most used first, with how many items have each.",
            json!({ "prefix": { "type": "string" } }), &[], true),
        una("tag_items", "Add and/or remove tags on items.",
            json!({ "ids": ids, "add": lista("Tags to add"), "remove": lista("Tags to remove") }), &["ids"], false),
        una("rate_items", "Set the star rating (0 removes it).",
            json!({ "ids": ids, "stars": { "type": "integer", "minimum": 0, "maximum": 5 } }), &["ids", "stars"], false),
        una("set_note", "Replace the note of an item. Read the current one with get_item first: it may be the user's own writing.",
            json!({ "id": { "type": "string" }, "text": { "type": "string" } }), &["id", "text"], false),
        una("create_folder", "Create a folder. Returns its id.",
            json!({ "name": { "type": "string" }, "parent": { "type": "string", "description": "Parent folder id" } }), &["name"], false),
        una("organize_items", "Put items in folders and/or take them out. An item can be in several folders.",
            json!({ "ids": ids, "add": lista("Folder ids to add them to"), "remove": lista("Folder ids to take them out of") }),
            &["ids"], false)
    ])
}

fn texto(s: String) -> Value {
    json!([{ "type": "text", "text": s }])
}

fn cadena<'a>(a: &'a Value, clave: &str) -> Res<&'a str> {
    a[clave].as_str().ok_or_else(|| format!("missing «{clave}»").into())
}

fn cadenas(a: &Value, clave: &str) -> Vec<String> {
    a[clave]
        .as_array()
        .map(|v| v.iter().filter_map(|x| x.as_str()).map(|s| s.trim().to_string()).filter(|s| !s.is_empty()).collect())
        .unwrap_or_default()
}

/// El elemento, si se puede enseñar.
fn elemento(lib: &Library, id: &str, adultos: bool) -> Res<Item> {
    let it = lib.load_item(&resolver_id(lib, id)?)?;
    if it.adult && !adultos {
        return Err("this item is marked as adult content and is not shared".into());
    }
    Ok(it)
}

fn varios(lib: &Library, a: &Value, adultos: bool) -> Res<Vec<String>> {
    let ids = cadenas(a, "ids");
    if ids.is_empty() {
        return Err("missing «ids»".into());
    }
    ids.iter().map(|i| elemento(lib, i, adultos).map(|it| it.id)).collect()
}

fn carpetas_que_existen(lib: &Library, ids: &[String]) -> Res<()> {
    match ids.iter().find(|c| !lib.folders().existe(c)) {
        Some(c) => Err(format!("no folder with id «{c}» (see list_folders)").into()),
        None => Ok(()),
    }
}

fn llamar(cli: &Cli, adultos: bool, nombre: &str, a: &Value) -> Res<Value> {
    // Se abre en cada llamada: con la aplicación abierta, las carpetas y los
    // elementos cambian entre una pregunta y la siguiente.
    let mut lib = open_lib(cli)?;
    match nombre {
        "search_library" => {
            let tope = a["limit"].as_u64().unwrap_or(30).clamp(1, 100) as usize;
            let carpeta = a["folder"].as_str().filter(|s| !s.is_empty()).map(String::from);
            carpetas_que_existen(&lib, carpeta.as_slice())?;
            let base = Query { folder: carpeta, limit: 0, ..Default::default() };
            let (mut q, avisos) = filtro::parsear(a["query"].as_str().unwrap_or(""), base);
            q.limit = tope;
            q.offset = a["offset"].as_u64().unwrap_or(0) as usize;
            if !adultos {
                q.adulto = Some(false);
            }
            let total = lib.index().contar(&q)?;
            let items: Vec<Value> = lib
                .index()
                .search(&q)?
                .iter()
                .map(|h| {
                    let it = lib.load_item(&h.id).ok();
                    json!({
                        "id": h.id, "name": h.name, "type": h.kind.as_str(), "ext": h.ext,
                        "width": h.width, "height": h.height, "stars": h.stars,
                        "tags": it.as_ref().map(|i| i.tags.clone()).unwrap_or_default(),
                        "note": it.and_then(|i| i.note),
                    })
                })
                .collect();
            let mut r = json!({ "total": total, "items": items });
            if !avisos.is_empty() {
                r["warnings"] = json!(avisos);
            }
            Ok(texto(r.to_string()))
        }
        "get_item" => {
            let it = elemento(&lib, cadena(a, "id")?, adultos)?;
            let mut v = serde_json::to_value(&it)?;
            v["path"] = json!(lib.original_path(&it));
            Ok(texto(v.to_string()))
        }
        "view_image" => {
            let it = elemento(&lib, cadena(a, "id")?, adultos)?;
            let bytes = std::fs::read(lib.preview_path(&it.id))
                .map_err(|_| format!("«{}» has no preview", it.name))?;
            Ok(json!([
                { "type": "image", "data": base64(&bytes),
                  "mimeType": if bytes.starts_with(b"\x89PNG") { "image/png" } else { "image/jpeg" } },
                { "type": "text", "text": it.name }
            ]))
        }
        "list_folders" => {
            let cuantos = lib.index().folder_counts()?;
            let v: Vec<Value> = lib.folders().folders.iter().map(|f| {
                json!({ "id": f.id, "name": f.name, "parent": f.parent, "items": cuantos.get(&f.id).copied().unwrap_or(0) })
            }).collect();
            Ok(texto(json!(v).to_string()))
        }
        "list_tags" => {
            let v: Vec<Value> = lib
                .index()
                .tags_con_prefijo(a["prefix"].as_str().unwrap_or(""), 500)?
                .into_iter()
                .map(|(t, n)| json!({ "tag": t, "items": n }))
                .collect();
            Ok(texto(json!(v).to_string()))
        }
        "tag_items" => {
            let ids = varios(&lib, a, adultos)?;
            let (mas, menos) = (cadenas(a, "add"), cadenas(a, "remove"));
            if mas.is_empty() && menos.is_empty() {
                return Err("nothing to do: give «add» or «remove»".into());
            }
            cambiar(&mut lib, json!({ "cmd": "etiquetar", "ids": ids, "anadir": mas, "quitar": menos }))
        }
        "rate_items" => {
            let ids = varios(&lib, a, adultos)?;
            let n = a["stars"].as_u64().filter(|n| *n <= 5).ok_or("«stars» must be 0 to 5")?;
            cambiar(&mut lib, json!({ "cmd": "estrellas", "ids": ids, "valor": n }))
        }
        "set_note" => {
            let it = elemento(&lib, cadena(a, "id")?, adultos)?;
            cambiar(&mut lib, json!({ "cmd": "nota", "id": it.id, "texto": cadena(a, "text")? }))
        }
        "create_folder" => {
            let padre = a["parent"].as_str().filter(|s| !s.is_empty()).map(String::from);
            carpetas_que_existen(&lib, padre.as_slice())?;
            cambiar(&mut lib, json!({ "cmd": "crear_carpeta", "nombre": cadena(a, "name")?, "padre": padre }))
        }
        "organize_items" => {
            let ids = varios(&lib, a, adultos)?;
            let (mas, menos) = (cadenas(a, "add"), cadenas(a, "remove"));
            carpetas_que_existen(&lib, &mas)?;
            carpetas_que_existen(&lib, &menos)?;
            if mas.is_empty() && menos.is_empty() {
                return Err("nothing to do: give «add» or «remove»".into());
            }
            cambiar(&mut lib, json!({ "cmd": "carpetas_de_elementos", "ids": ids, "anadir": mas, "quitar": menos }))
        }
        otro => Err(format!("unknown tool: {otro}").into()),
    }
}

/// Hace un cambio, dicho como el comando que entiende la aplicación
/// (app/puente/src/comandos.rs): en ella si está abierta, o aquí si no.
fn cambiar(lib: &mut Library, comando: Value) -> Res<Value> {
    let id = if library::abierta_por_la_app(lib.root()).is_some() {
        let raiz = sin_prefijo(&std::fs::canonicalize(lib.root())?.to_string_lossy());
        let peticion = json!({ "accion": "comando", "biblioteca": raiz, "comando": comando });
        let r = nativo::preguntar(&peticion.to_string())
            .map_err(|e| format!("Grimorio has this library open but did not answer: {e}"))?;
        if r["ok"] != true {
            return Err(r["error"].as_str().unwrap_or("Grimorio refused the change").into());
        }
        r["id"].as_str().map(String::from)
    } else {
        aplicar(lib, &comando)?
    };
    let mut r = json!({ "ok": true });
    if let Some(id) = id.filter(|s| !s.is_empty()) {
        r["id"] = json!(id);
    }
    Ok(texto(r.to_string()))
}

/// En Windows, `canonicalize` devuelve `\\?\C:\…` (o `\\?\UNC\servidor\…`), y
/// la aplicación compara con `C:\…`: sin quitarlo, ninguna biblioteca era la
/// suya.
fn sin_prefijo(ruta: &str) -> String {
    if let Some(red) = ruta.strip_prefix(r"\\?\UNC\") {
        return format!(r"\\{red}");
    }
    ruta.strip_prefix(r"\\?\").unwrap_or(ruta).to_string()
}

/// El mismo comando, sin aplicación de por medio. Devuelve el id de lo creado.
fn aplicar(lib: &mut Library, c: &Value) -> Res<Option<String>> {
    let ids = cadenas(c, "ids");
    let (mas, menos) = (cadenas(c, "anadir"), cadenas(c, "quitar"));
    let nada = |_: usize, _: usize| {};
    match c["cmd"].as_str().unwrap_or("") {
        "etiquetar" => {
            lib.editar(&ids, "etiquetar", |it| {
                let mut v = it.tags.clone();
                for t in &mas {
                    if !v.contains(t) {
                        v.push(t.clone());
                    }
                }
                v.retain(|t| !menos.contains(t));
                Parche::etiquetas(v)
            }, &nada)?;
        }
        "estrellas" => {
            let n = c["valor"].as_u64().unwrap_or(0) as u8;
            lib.editar(&ids, "estrellas", |_| Parche::estrellas(n), &nada)?;
        }
        "nota" => {
            let id = cadena(c, "id")?.to_string();
            let t = cadena(c, "texto")?;
            lib.editar(&[id], "nota", |_| Parche::nota(t), &nada)?;
        }
        "crear_carpeta" => return Ok(Some(lib.create_folder(cadena(c, "nombre")?, c["padre"].as_str())?)),
        "carpetas_de_elementos" => {
            lib.update_item_folders(&ids, &mas, &menos, &nada)?;
        }
        otro => return Err(format!("unknown change: {otro}").into()),
    }
    Ok(None)
}

fn base64(datos: &[u8]) -> String {
    const L: &[u8; 64] = b"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/";
    let mut s = String::with_capacity(datos.len().div_ceil(3) * 4);
    for c in datos.chunks(3) {
        let n = (c[0] as u32) << 16 | (*c.get(1).unwrap_or(&0) as u32) << 8 | *c.get(2).unwrap_or(&0) as u32;
        for i in 0..4 {
            s.push(if i <= c.len() { L[(n >> (18 - 6 * i)) as usize & 63] as char } else { '=' });
        }
    }
    s
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn base64_como_todo_el_mundo() {
        for (a, b) in [("", ""), ("f", "Zg=="), ("fo", "Zm8="), ("foo", "Zm9v"), ("foobar", "Zm9vYmFy")] {
            assert_eq!(base64(a.as_bytes()), b);
        }
    }

    #[test]
    fn la_ruta_como_la_dice_la_aplicacion() {
        assert_eq!(sin_prefijo(r"\\?\C:\Mis cosas\b.grimorio"), r"C:\Mis cosas\b.grimorio");
        assert_eq!(sin_prefijo(r"\\?\UNC\nas\fotos"), r"\\nas\fotos");
        assert_eq!(sin_prefijo("/home/x/b.grimorio"), "/home/x/b.grimorio");
    }

    #[test]
    fn cada_herramienta_tiene_su_esquema() {
        for h in herramientas().as_array().unwrap() {
            let props = h["inputSchema"]["properties"].as_object().unwrap();
            for r in h["inputSchema"]["required"].as_array().unwrap() {
                assert!(props.contains_key(r.as_str().unwrap()), "{}: {r}", h["name"]);
            }
        }
    }
}
