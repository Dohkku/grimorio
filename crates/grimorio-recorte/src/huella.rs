//! La huella de una imagen: trescientos y pico números que se parecen cuando
//! las imágenes se parecen.
//!
//! El modelo es DINOv2 pequeño (Meta, Apache-2.0). Aprendió mirando fotos sin
//! etiquetas, así que no sabe palabras: lo que compara es forma, composición,
//! textura y de qué va la escena. Por eso sirve para «parecidas a esta» y no
//! para buscar escribiendo.

use image::DynamicImage;
use std::path::Path;
use tract_onnx::prelude::*;

pub const LADO: usize = 224;
const MEDIA: [f32; 3] = [0.485, 0.456, 0.406];
const DESVIACION: [f32; 3] = [0.229, 0.224, 0.225];

pub struct Huellas {
    plan: std::sync::Arc<TypedRunnableModel>,
}

impl Huellas {
    pub fn cargar(modelo: &Path) -> TractResult<Huellas> {
        // La mitad de los núcleos: recorre la biblioteca entera por detrás,
        // mientras alguien la está usando.
        let hilos = std::thread::available_parallelism().map_or(2, |n| (n.get() / 2).max(1));
        tract_linalg::multithread::set_default_executor(tract_linalg::multithread::Executor::multithread(hilos));
        let plan = tract_onnx::onnx()
            .model_for_path(modelo)?
            .with_input_fact(0, f32::fact([1, 3, LADO, LADO]).into())?
            .into_optimized()?
            .into_runnable()?;
        Ok(Huellas { plan })
    }

    /// La huella, a un byte por número. Cada una va estirada a su máximo: al
    /// comparar solo cuenta hacia dónde apunta, no cuánto mide.
    pub fn de(&self, img: &DynamicImage) -> TractResult<Vec<i8>> {
        // Entera, aunque se deforme: recortar el centro, que es lo que se hacía
        // al entrenar, tira los lados de un cartel o de un panorama.
        // Lo transparente, sobre blanco: si no, contaría el fondo escondido.
        let plana;
        let img = if img.color().has_alpha() {
            let mut p = img.to_rgba8();
            for q in p.pixels_mut() {
                for i in 0..3 {
                    q[i] = ((q[i] as u32 * q[3] as u32 + 255 * (255 - q[3] as u32)) / 255) as u8;
                }
            }
            plana = DynamicImage::ImageRgba8(p);
            &plana
        } else {
            img
        };
        let rgb = img
            .resize_exact(LADO as u32, LADO as u32, image::imageops::FilterType::Triangle)
            .to_rgb8();
        let entrada: Tensor = tract_ndarray::Array4::from_shape_fn((1, 3, LADO, LADO), |(_, c, y, x)| {
            (rgb.get_pixel(x as u32, y as u32)[c] as f32 / 255.0 - MEDIA[c]) / DESVIACION[c]
        })
        .into();
        let salida = self.plan.run(tvec!(entrada.into()))?;
        let todo = salida[0].to_plain_array_view::<f32>()?;
        // [1, trozos, números]: el primer trozo resume la imagen.
        let n = todo.shape()[2];
        let v: Vec<f32> = (0..n).map(|i| todo[[0, 0, i]]).collect();
        let tope = v.iter().fold(1e-6f32, |a, x| a.max(x.abs()));
        Ok(v.iter().map(|x| (x / tope * 127.0).round() as i8).collect())
    }
}
