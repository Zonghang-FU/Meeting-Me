<div align="center">

<img src="docs/images/icon.png" width="128" alt="Meeting Me">

# Meeting Me

**Tu copiloto IA gratuito y local para reuniones en Mac — ¡dile adiós a las suscripciones carísimas!** ✨

Transcripción en vivo en tu GPU · Subtítulos bilingües · Preguntas con contexto real · Audio a texto al instante — 100 % nativo en tu Mac 🚀

**💸 $0 Suscripción · 🕵️ Modo oculto gratis · ⚡ Minutos locales ilimitados · 🔐 Claves en el Llavero de macOS · 🌍 Interfaz y respuestas en 4 idiomas**

![macOS](docs/images/badges/macos.svg)
![Swift](docs/images/badges/swift.svg)
![MLX](docs/images/badges/mlx.svg)
![Free](docs/images/badges/free.svg)
![Keychain](docs/images/badges/keychain.svg)
[![Download](docs/images/badges/download.svg)](https://github.com/Zonghang-FU/Meeting-Me/releases/latest)

[English](README.md) · [简体中文](README.zh-CN.md) · [Français](README.fr.md) · Español · [🚀 Inicio rápido](#inicio-rápido) · [📖 Guía](GUIDE.es.md)

<img src="docs/images/panel.png" width="550" alt="Panel flotante de Meeting Me mostrando transcripción, traducción y una respuesta con código">

</div>

Sigue una reunión de dos horas en otro idioma con subtítulos súper fluidos, retrocede si te perdiste una frase y pulsa un atajo cuando te toque hablar: Meeting Me entiende toda la conversación y te prepara una respuesta natural apoyada en tus propios apuntes 💬 Al colgar, el audio por pistas, la transcripción con marcas de tiempo y el resumen se quedan guardados en tu Mac.

**¡Todo puede funcionar 100 % en local sin gastar un céntimo!** Combina Apple Speech o MLX con la traducción sin conexión de Apple y Ollama en local: cero facturas de API y cero límites mensuales. Incluye interfaz completa en **español, inglés, francés y chino simplificado**: al cambiar el idioma, todos los prompts predeterminados y las respuestas de la IA cambian automáticamente al mismo idioma.

---

## 🔥 ¿Por qué Meeting Me en lugar del carísimo Cluely?

[Cluely](https://cluely.com/pricing) es muy caro — especialmente su modo oculto (**Pro + Undetectability**), ¡que cuesta nada menos que **$249.99**! 💸

Meeting Me incluye gratis protección de ventana, transcripción local en GPU Apple Silicon, subtítulos bilingües, prompts totalmente editables y asistente IA con contexto completo en una app nativa rapidísima por **$0**.

| Lo que te importa | Meeting Me ✨ | [Planes de Cluely](https://cluely.com/pricing) |
| --- | --- | --- |
| 🕵️ Modo oculto y protección | **¡Gratis e integrado!** Protección al compartir pantalla, ocultación rápida, paso de clic, icono del Dock y atajos propios | Muy caro — el modo oculto (**Pro + Undetectability**) cuesta **$249.99** |
| ⏱️ Reuniones largas y preguntas sin parar | **Gratis, sin cuotas locales ni límites de minutos** | El plan Starter limita respuestas IA y notas; usarlo sin límites sale muy caro |
| 🧠 Libertad total de modelos | **Tú mandas:** 100 % local gratis o con tus propias claves API | Atado a suscripciones mensuales de pago |
| ✍️ Prompts y documentos | **Edita cada botón y prompt** y adjunta tantos PDF, docs, código o notas como quieras | Starter limita instrucciones personalizadas y archivos |
| 🌍 Interfaz y respuestas multilingües | **ES / EN / FR / ZH integrados** — prompts y respuestas IA sincronizados | Valores alojados por defecto |
| 🔐 Claves y privacidad | **Todas las claves API y cuentas de servicio de Google se leen y guardan mediante el Llavero de macOS (Keychain)**; archivos locales y cero bots en la llamada | Procesamiento en la nube |

> 💡 La protección de ventana depende de macOS y de tu app de videollamadas, por lo que no puede garantizar invisibilidad total en todas las grabaciones o al compartir pantalla completa. Compruébalo siempre desde el lado receptor.

---

## ⚡ Rendimiento nativo en Mac que vuela

Hecho en **Swift, SwiftUI y Core Audio**, ocupa apenas **~14 MB** (modelos aparte bajo demanda). Nada de apps pesadas: si solo usas Apple Speech, ¡ni siquiera necesitas instalar Python ni MLX!

| Cómo quieres usarlo | Motor ideal |
| --- | --- |
| 🏃 Empezar en segundos | **Apple Speech** — descarga un paquete sin conexión y listo |
| 🚀 Exprimir la GPU Apple Silicon | **MLX** — Nemotron 3.5 o Qwen3-ASR 0.6B y 1.7B |
| 🧩 Aceleración gestionada por macOS | **Core ML** — Nemotron 3.5 en tu hardware Apple |
| ☁️ Conectar tus servicios | **Deepgram (Streaming), OpenAI Whisper, ElevenLabs, Azure Speech, IBM Watson, NVIDIA Riva, Google Cloud, Groq, Soniox** o **whisper.cpp** |

📊 **Prueba real en M1 Max:** un clip en inglés de 6,02 s con Nemotron ya cargado tardó una mediana de **0,24 s en MLX** y **1,42 s en Core ML**. ¡Instantáneo!

🛡️ **Respaldo automático:** si un servicio en la nube falla, Meeting Me cambia automáticamente a tu modelo local de respaldo y luego a Apple Speech, sin falsos cambios durante los silencios.

---

## 🎯 Un panel compacto, cuatro formas geniales de usarlo

### 01 · 🎙️ Doble pista de audio, WebRTC AEC3 y traducción en vivo
Graba por separado el audio del sistema y tu micrófono en videollamadas, o solo el micrófono en reuniones presenciales. Activa la **cancelación de eco WebRTC AEC3** integrada al usar altavoces (sin bajar el volumen ni interferir con Zoom/Teams). Incluye **cierre automático configurable por inactividad** (silencioso en modo oculto) y compatibilidad con **Apple sin conexión, Google, DeepL, Ollama** y **Google Live Translate**.

### 02 · 🎬 ¿Clases, charlas o vídeos en otro idioma? ¡Modo Subtítulos!

<p align="center"><img src="docs/images/subtitles.png" width="760" alt="Ventana independiente de subtítulos bilingües"></p>

Captura solo el audio del sistema en una barra flotante súper limpia, con su **tamaño de fuente independiente**, líneas, opacidad, tema oscuro/claro y una opción **sin guardado** en Traducción en vivo.

### 03 · 🤖 Una IA que de verdad sigue toda la charla
Arrastra la agenda, tu CV o documentos antes de empezar. Cada consulta incluye turnos con marcas de tiempo y correcciones:

- **Pregunta:** Detecta exactamente la última pregunta pendiente con todas sus condiciones.
- **Respuesta:** Redacta una respuesta lista para decir en voz alta basada en tus propios apuntes.
- **Resumen y Seguir:** ¿Te despistaste un momento? Ponte al día en un segundo y consigue 3 repreguntas inteligentes.
- **Captura de pantalla o área:** Captura toda la pantalla o recorta una zona — muestra Markdown limpio, bloques de código proporcionales y copia en un clic.
- **Búsqueda web por reunión (`🌐 Web`):** Activa temporalmente la búsqueda web para la reunión actual con **DeepSeek, Gemini, OpenAI, Anthropic** u **OpenRouter** (cambia automáticamente de modelo y se reinicia al terminar).

Personaliza cada prompt en **Ajustes → Prompts** con un **idioma de respuesta independiente (`{targetlanguage}`)**, reordena modelos arrastrando y soltando y elige entre 12 proveedores: **OpenAI, Anthropic, Gemini, DeepSeek, OpenRouter, Groq, NVIDIA NIM, LiteLLM, Sidrune, 9Router, AgentRouter** y cualquier servidor **compatible con OpenAI (incluido Ollama local)**.

### 04 · 📂 Reproducción sincronizada tipo letras, borrado por lotes y carpetas separadas
Importa audio o vídeo o revisa reuniones en el **Historial**: **reproducción sincronizada tipo letras** (un clic para saltar, doble clic para reproducir, desplazamiento inteligente), onda alineada con la barra de progreso, **eliminación por lotes** y carpetas `Settings/` y `Meetings/` separadas. Los resúmenes opcionales usan solo la transcripción original.

---

## 🚀 Inicio rápido

Requiere un Mac **Apple Silicon** con **macOS 15.0+ (Sequoia)**. *(Apple Speech `SpeechAnalyzer` y la traducción sin conexión de Apple requieren macOS 26.0+, con estrategia de baja latencia en macOS 26.4+; macOS 15 admite por completo Nemotron Core ML, MLX, Whisper, ASR en la nube, Google / DeepL / Ollama / Google Live Translate, WebRTC AEC3 y el modo oculto.)*

### Opción 1 · Descargar app precompilada (sin Xcode)

1. Descarga `Meeting-Me-v1.7-macOS-arm64.dmg` (o `.zip`) desde [**GitHub Releases**](https://github.com/Zonghang-FU/Meeting-Me/releases/latest).
2. Abre el archivo DMG y arrastra `Meeting Me.app` a `Applications`.
3. Esta compilación gratuita usa firma ad-hoc (sin notarización de pago de Apple). Si macOS bloquea el primer inicio, ejecuta una vez en Terminal:

```sh
xattr -dr com.apple.quarantine "/Applications/Meeting Me.app"
```

### Opción 2 · Compilar desde el código fuente

Requiere un Xcode compatible. Dos comandos y listo:

```sh
./scripts/build.sh
open "dist/Meeting Me.app"
```

### Configuración inicial

1. 🌍 Cambia el idioma cuando quieras en **Ajustes → General** (Español, English, Français, 简体中文 o Sistema).
2. 🎧 Elige el modo y tus dispositivos en **Audio**, y pulsa **Probar audio** para verificar niveles.
3. 🗣️ Descarga un paquete de Apple Speech o instala un modelo MLX en **Voz**.
4. ▶️ ¡Pulsa **Iniciar**! Los subtítulos funcionan genial incluso sin configurar ningún LLM.

Consulta [📖 GUIDE.es.md](GUIDE.es.md) para compilación Core ML, instalación de modelos, atajos y resolución de problemas.

---

## 🔐 Privacidad y seguridad ante todo

- **Protección con el Llavero de macOS (Keychain):** todas las claves API (Gemini, Groq, DeepSeek, Compatible OpenAI, Google Cloud, Soniox, DeepL) y los **archivos JSON de cuentas de servicio de Google Cloud** se leen y guardan exclusivamente a través del **Llavero de macOS (Keychain)**, nunca en texto plano en archivos de configuración.
- **Tus archivos son tuyos:** grabaciones, transcripciones y resúmenes se guardan en `~/Documents/Meeting Me`. Obtén el consentimiento de los participantes y respeta las normas de tu reunión, examen o entrevista. Para un uso 100 % sin conexión, revisa los motores principal/respaldo, el resumen automático y la sincronización de iCloud.

---

<div align="center">

**Zonghang FU** · Made with love in Paris ❤️

</div>
