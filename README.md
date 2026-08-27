# 🚀 AirDown — Desktop Media Suite

<div align="center">

![AirDown Banner](https://img.shields.io/badge/AirDown-Desktop%20Media%20Suite-00D2B4?style=for-the-badge&logo=flutter&logoColor=white)
![Flutter](https://img.shields.io/badge/Flutter-3.x%20Desktop%20(Windows)-02569B?style=for-the-badge&logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.x-0175C2?style=for-the-badge&logo=dart&logoColor=white)
![Platform](https://img.shields.io/badge/Platform-Windows%2010%20%2F%2011%20(x64)-0078D6?style=for-the-badge&logo=windows&logoColor=white)
![Tests](https://img.shields.io/badge/Automated%20Tests-150%20Passing-2EA043?style=for-the-badge&logo=checkmarx&logoColor=white)
![Architecture](https://img.shields.io/badge/Architecture-BLoC%20%2F%20Cubit%20Layered-FF6F00?style=for-the-badge&logo=bloc&logoColor=white)

**La suite de escritorio nativa definitiva, modular y de ultra-alto rendimiento para descargar, inspeccionar, transcodificar y procesar contenido multimedia local.**

[Filosofía](#-filosofía-del-proyecto) •
[Características](#-características-y-capacidades-completas) •
[Caja de Herramientas](#-caja-de-herramientas-multimedia-local-tools-suite) •
[Aceleración GPU](#-aceleración-por-hardware-gpu) •
[Gestor Atómico](#-gestor-de-componentes-atómico) •
[Arquitectura](#-arquitectura-técnica-y-patrones-de-diseño) •
[Instalación](#-instalación-y-guía-de-desarrollo)

</div>

---

## 🌟 Filosofía del Proyecto

> *"AirDown pesa poco. Las capacidades pesan lo que tengan que pesar."*

La mayoría de descargadores y frontends multimedia tradicionales son pesados, instalan binarios estáticos que quedan obsoletos a los pocos días o dependen de configuraciones complejas en el PATH del sistema operativo. **AirDown replantea esta experiencia desde cero**:

1. ⚡ **Núcleo Ultra-Ligero:** El paquete base de Windows ocupa aproximadamente **31 MB** antes de instalar motores multimedia opcionales.
2. 📦 **Modularidad Progresiva:** AirDown no te obliga a descargar gigabytes por adelantado. Incorpora motores de descarga (`yt-dlp`), procesamiento (`FFmpeg` + `FFprobe`) o motores de ejecución JavaScript (`Deno ≥ 2.3.0`) bajo demanda conforme los necesitas.
3. 🔒 **Aislamiento Total del PATH:** Todos los componentes se ejecutan en un espacio aislado (`%LOCALAPPDATA%\AirDown\components\`), garantizando que tu sistema operativo permanezca limpio.
4. 🛡️ **Auto-Reparación y Actualizaciones Atómicas:** Resuelve firmas dinámicas `nsig` y cambios en plataformas de video sin obligar a reinstalar la aplicación.

---

## ⚡ Características y Capacidades Completas

```mermaid
graph TD
    A[Entrada: URL Web / Archivo Local] --> B{Módulo de Ingesta}
    B -->|URL Externa| C[Inspector JSON Profundo -J]
    B -->|Archivo Local| D[FFprobe Sonda & Analizador de Streams]
    C --> E[Recetas Rápidas / Presets / Opciones Avanzadas]
    D --> F[Recomendaciones Inteligentes & Caja de Herramientas]
    E --> G[Cola Concurrente de Descargas FIFO]
    F --> H[Pipeline FFmpeg Local con Aceleración GPU]
    G --> I[NVIDIA NVENC / Intel QSV / AMD AMF / CPU Multi-Core]
    H --> I
    I --> J[Resultado Final Verificado con Metadatos e Integridad]
```

### 1. 🔍 Descargas e Inspección Avanzada de Medios
- **Inspección Profunda JSON (`-J`):** Analiza transmisiones en vivo, contenedores DASH/HLS, pistas de video, canales de audio y subtítulos antes de transferir un solo byte.
- **Recetas Rápidas (1-Click Presets):**
  - 🎬 *Video Estándar (1080p MP4)*: Compatibilidad universal inmediata.
  - 🌟 *Máxima Calidad (hasta 4K MKV)*: El mejor stream disponible hasta 2160p, conservando AV1, VP9 u Opus cuando estén disponibles.
  - 🎵 *Audio MP3 (320 kbps)*: Extracción directa de audio con bitrate CBR máximo.
  - 🎼 *Audio original*: Conserva el códec y la extensión entregados por la fuente, sin conversión.
  - 📱 *Video Ligero (720p MP4)*: Optimizado para bajo consumo de almacenamiento y mensajería.
  - 📦 *Archivo Maestro (MKV Multiaudio + Subtítulos)*: Preservación completa de todos los idiomas y pistas.
- **Descargas Turbo Multi-Hilos (`-N 1..16`):** Descarga paralela de fragmentos para saturar conexiones de fibra óptica de alta velocidad.
- **Importación de Cookies de Navegador:** Conéctate con **Google Chrome, Microsoft Edge, Mozilla Firefox, Brave y Opera** para descargar tus videos privados, compras o contenido con restricción de edad.
- **SponsorBlock Quirúrgico:** Detecta y corta automáticamente segmentos de patrocinadores, autopromoción, intros molestas y agradecimientos.
- **División por Capítulos (`--split-chapters`):** Separa videos largos o conferencias en archivos individuales etiquetados con el título del capítulo.
- **Recorte por Marcas de Tiempo:** Descarga solo el fragmento necesario (`--download-sections "*01:30-03:45"`) ahorrando tiempo y ancho de banda.
- **Selector Manual de Formatos (`-f`):** Control para desarrolladores y usuarios avanzados que deseen combinar stream IDs específicos (ej. `401+251`).

---

### 2. 🌐 Multiaudio y Master MKV Multilenguaje
- **Selector de Pista de Doblaje:** Selecciona qué idioma de audio descargar de forma preferente (Español, Inglés, Japonés, etc.).
- **Streams Múltiples Simultáneos (`--audio-multistreams`):** Combina el mejor video con todas las pistas de audio disponibles de diferentes idiomas en un único contenedor MKV.

---

### 3. 💬 Suite Completa de Subtítulos
- **Subtítulos Seleccionables (Soft-Subs):** Incrustados directamente en el contenedor (MP4, MKV, WebM) sin recodificar el video; puedes activarlos o desactivarlos en tu reproductor.
- **Subtítulos Impresos (Hard-Subs / Burn-in):** Quema los subtítulos sobre los fotogramas usando el motor `libass` para compatibilidad en cualquier televisor o dispositivo antiguo.
- **Filtro Avanzado de Idiomas:** Soporte de expresiones regulares y selectores rápidos (`Español + Inglés`, `Solo Español`, `Todos los idiomas`).

---

### 4. 📑 Motor de Playlists, Sincronización y Descarga Incremental
- **Rangos Específicos (`-I <inicio>:<fin>`):** Descarga segmentos precisos de una lista (ej. videos del 1 al 25).
- **Filtros Booleanos de Metadatos (`--match-filters`):** Filtra por duración mínima/máxima, fecha de publicación, número de vistas o palabras clave.
- **Sincronización Incremental (`--download-archive`):** Recuerda de forma permanente los videos ya descargados y procesa únicamente los nuevos lanzamientos del canal.

---

### 5. 🎮 Aceleración por Hardware (GPU)
Detección en tiempo real de capacidades de hardware mediante micro-pruebas de silicio ASIC:
- 🟢 **NVIDIA NVENC:** detección de H.264, HEVC y AV1; AirDown utiliza `h264_nvenc` para recodificación compatible.
- 🔵 **Intel QuickSync (QSV):** codificación acelerada mediante `h264_qsv`.
- 🔴 **AMD Advanced Media Framework (AMF):** codificación acelerada mediante `h264_amf`.
- ⚙️ **Uso automático:** el recorte exacto y la conversión vertical 9:16 seleccionan el encoder compatible con la GPU principal.
- 🛟 **Fallback seguro:** si el encoder o el controlador falla, la operación se repite automáticamente con CPU (`libx264`). Remux, audio y descargas no fuerzan GPU porque no obtendrían una mejora útil.

---

### 6. 📊 Cola de Descargas y Telemetría en Tiempo Real
- **Métricas en Vivo:** Velocidad de descarga en MB/s o KB/s, tiempo transcurrido, ETA estimado, porcentaje y progreso por bytes.
- **Gestión de Estados:** Estados *En Cola*, *Descargando*, *Pausado*, *Completado*, *Cancelado* y *Error*.
- **Pausa Inteligente:** Cierra los procesos limpiamente conservando los archivos temporales `.part` para reanudar sin perder progreso.
- **Control Concurrente:** Límite de descargas simultáneas configurable (1 a 6) con promoción automática de cola.
- **Acciones Rápidas:** Abrir la carpeta contenedora en el explorador de Windows, reintentar descargas fallidas y limpiar completados.

---

## 🛠️ Caja de Herramientas Multimedia Local (Tools Suite)

AirDown incluye un asistente multimedia integrado con **2 estados de trabajo**:

### 🎯 Estado 1: Espacio de Trabajo & Arrastrar Archivo
- Área interactiva Drag & Drop para soltar cualquier archivo multimedia desde el explorador.
- Chips de acceso rápido con efectos hover y tooltips descriptivos.
- Al hacer clic en cualquier herramienta sin un archivo cargado, se abre un diálogo interactivo guiado para seleccionarlo.

### 🔬 Estado 2: Inspector y Acciones Contextuales
Al cargar un archivo, AirDown analiza sus flujos mediante FFprobe y muestra:
- **Metadatos Técnicos:** Nombre, tamaño exacto (MB/GB), duración, resolución, tasa de cuadros (FPS), bitrate de video, bitrate de audio, contenedor y número de canales de audio.
- **Recomendaciones Inteligentes:** Detecta si el archivo es apto para remux instantáneo sin pérdida, si contiene múltiples pistas de audio o si requiere normalización.

| Herramienta | Descripción | Modo de Operación |
| :--- | :--- | :--- |
| ⚡ **Remux Instantáneo** | Cambia de contenedor (`.mp4`, `.mkv`, `.mov`) en segundos. | `-c copy` (Streamcopy sin pérdida de calidad) |
| ✂️ **Recortar Fragmento** | Corta por marcas de tiempo exactas. | Modo Rápido (Keyframes) o Frame-Perfect |
| 📱 **Adaptador Vertical 9:16** | Convierte videos horizontales a formato vertical para **TikTok, Reels y Shorts**. | 1) Fondo ampliado desenfocado (`boxblur`)<br>2) Recorte central 9:16<br>3) Bandas negras (Pad) |
| 🎞️ **Creador de GIFs** | Genera GIFs animados de alta calidad y peso reducido. | Pipeline de 2 pasos con paleta óptima (`palettegen` + `paletteuse`) |
| 📸 **Storyboard / Miniaturas** | Genera cuadrículas de resumen fotográfico (`3x3`, `4x4`, `5x5`). | Filtros nativos `fps` + `tile` |
| 🎵 **Extractor de Audio** | Extrae pistas en **MP3 320 kbps CBR**, AAC nativo o copia directa original. | Extracción con metadatos preservados |
| 🔊 **Normalización de Audio** | Ajusta la sonoridad a **-14 LUFS**, orientada a plataformas online. | Filtro `loudnorm` en una pasada |
| 🔇 **Detector y Eliminador de Silencios** | Elimina pausas muertas y silencios en podcasts, entrevistas y tutoriales. | Filtros `silencedetect` y `silenceremove` |
| 🛡️ **Verificador de Integridad** | Escanea el archivo completo para detectar corrupción de fotogramas o streams truncados. | Decodificación nula a nivel de flujo sin alterar el archivo |

---

## 📦 Gestor de Componentes Atómico

AirDown administra de manera autónoma el ciclo de vida de sus binarios internos:

```text
%LOCALAPPDATA%\AirDown\components\
├── yt-dlp\
│   ├── current\ (yt-dlp.exe)
│   └── previous\
├── ffmpeg\
│   ├── current\ (ffmpeg.exe, ffprobe.exe)
│   └── previous\
└── deno\
    ├── current\ (deno.exe >= 2.3.0)
    └── previous\
```

- **Actualizaciones Atómicas:** Los archivos nuevos se descargan en un directorio temporal, se valida su suma de verificación **SHA-256**, se prueban sus flags de ejecución y se realiza la conmutación atómica.
- **Rollback Automático:** Si una actualización resulta defectuosa o incompatible, AirDown restaura instantáneamente la versión previa sin interrumpir al usuario.
- **Soporte Deno EJS:** Ejecución de scripts JavaScript modernos para resolver los desafíos de firma `nsig` de YouTube.

---

## 🎨 Diseño e Interfaz Obsidian

- **Paleta Obsidian Pura:** Tonos oscuros profundos (`#0C0E12`, `#12151B`, `#171B23`, `#1E232E`) con acentos en *Electric Teal* (`#00D2B4`).
- **Cero Desplazamientos de Diseño (Zero Layout-Shift):** Todos los botones, chips, selectores y tarjetas usan bordes fijos transparentes (`1.5px`) que evitan cualquier salto visual al pasar el cursor o hacer clic.
- **Iconografía Vectorial Material Rounded:** Iconos limpios y profesionales (`Icons.bolt_rounded`, `Icons.tune_rounded`, `Icons.content_cut_rounded`, etc.) sin emojis en interfaces críticas.
- **Selects y Dropdowns Compactos:** Tipografía afinada en **Plus Jakarta Sans** (11px-12px) con menús flotantes redondeados y densidad optimizada.
- **Tipografías Offline:** Plus Jakarta Sans y JetBrains Mono están empaquetadas como fuentes nativas de Flutter, sin descargas HTTP ni cambios de métricas durante el primer render.

---

## 🏗️ Arquitectura Técnica y Patrones de Diseño

El código sigue una estricta separación de responsabilidades basada en **BLoC / Cubit**:

```text
lib/
├── core/
│   ├── components/       # ComponentManager, ComponentDownloader, HardwareCapabilityDetector, ProcessRunner
│   ├── downloader/       # YtDlpProvider, PresetEngine, DownloadJob, cola e historial
│   ├── diagnostics/      # Registro JSONL rotativo para diagnóstico local
│   ├── settings/         # Persistencia de configuración
│   └── tools/            # MediaToolsService y análisis FFprobe
├── state/                # DownloadCubit, ComponentCubit, ToolsCubit, SettingsCubit
├── ui/
│   ├── views/            # HomeView, QueueView, ToolsView, SettingsView, PlaylistDialog
│   ├── widgets/          # MediaPreviewCard, ComponentCard, JobTile, UrlInputBar, _QuickAccessChip
│   ├── app.dart          # Shell principal y navegación lateral
│   └── theme.dart        # Sistema de temas Obsidian y tipografías
└── main.dart             # Punto de entrada y configuración de providers
```

---

## 🧪 Cobertura de Pruebas Automatizadas

El proyecto incluye 150 pruebas automatizadas sin red, una prueba real de red optativa y un flujo de CI para Windows:

```bash
flutter test --coverage
```

```text
00:12 +150 ~1: All tests passed!
```

- **Unit Tests:** `PresetEngine`, `MediaToolsService`, `HardwareCapabilityDetector`, `ComponentManager`, `QueueService`.
- **Widget Tests:** `MediaPreviewCard`, `ComponentCard`, `ToolsView`, `UrlInputBar`, `QueueView`.
- **Integration E2E Flow:** Verifica interfaz y cola usando un extractor simulado; no demuestra conectividad con sitios externos.
- **Descarga real (manual):** El workflow `AirDown real download (manual)` instala yt-dlp y FFmpeg desde sus fuentes oficiales en un directorio temporal, inspecciona y descarga un MP4 público de ejemplo de Flutter mediante la cola real y verifica el resultado con FFprobe. Se ejecuta desde GitHub Actions con **Run workflow**, no en cada push/PR. Conserva el log durante 7 días; un fallo de red o del proveedor hace fallar esta comprobación.
- **Cobertura actual:** 59.97% (5,307 de 8,849 líneas instrumentadas), medida con `flutter test --coverage`; las áreas críticas se refuerzan incrementalmente con cada corrección.

---

## 🚀 Instalación y Guía de Desarrollo

Para ejecutar la comprobación de red en Windows (requiere Internet y descarga los motores, incluido el ZIP de FFmpeg):

```powershell
$env:AIRDOWN_NETWORK_TESTS = '1'
try {
  flutter test test/network/real_download_test.dart --reporter expanded
} finally {
  Remove-Item Env:AIRDOWN_NETWORK_TESTS
}
```

La prueba descarga el formato original del MP4 directo; no certifica todos los sitios, playlists ni presets. Usa y elimina exclusivamente su carpeta temporal; no modifica los motores ni el historial del usuario. El `~1` de la suite normal corresponde a esta prueba omitida por defecto.

### Dependencias y CI

- `flutter_bloc` actualizado a 9.1.1 y `bloc` a 9.2.1; dependencias transitivas actualizadas hasta lo permitido por el SDK, sin `dependency_overrides`.
- `pubspec.lock` conserva las versiones resueltas. `flutter pub outdated` permite comprobar novedades; `material_color_utilities` y `test_api` siguen las versiones fijadas por Flutter.
- La CI normal ejecuta formato, análisis, pruebas y compilación Release en Windows. Usa Flutter 3.47.1 para coincidir con el SDK validado localmente. Al actualizar Flutter, revisar ambas configuraciones de `.github/workflows/` y repetir las verificaciones.

### Requisitos Previos
- **Flutter SDK:** 3.47.1 (versión validada, con Dart 3.13.1)
- **Dart SDK:** $\ge$ 3.13.0 y $<$ 4.0.0
- **Sistema Operativo:** Windows 10 / 11 (64-bit)
- **Visual Studio:** Con carga de trabajo "Desarrollo para el escritorio con C++"

### Pasos de Instalación
1. **Clonar el repositorio:**
   ```bash
   git clone https://github.com/DiegPS/airdown.git
   cd airdown
   ```

2. **Obtener dependencias:**
   ```bash
   flutter pub get
   ```

3. **Ejecutar en modo desarrollo:**
   ```bash
   flutter run -d windows
   ```

4. **Compilar versión de producción (Release):**
   ```bash
   flutter build windows --release
   ```

---

<div align="center">
Desarrollado con ❤️ para la comunidad multimedia y creadores de contenido.
</div>
