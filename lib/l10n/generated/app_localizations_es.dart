// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appTitle => 'AirDown';

  @override
  String get navigation => 'NAVEGACIÓN';

  @override
  String get downloads => 'Descargas';

  @override
  String get queue => 'Cola';

  @override
  String get tools => 'Herramientas';

  @override
  String get components => 'Componentes';

  @override
  String get enginesReady => 'Motores listos';

  @override
  String get acceleratedDownloadsActive => 'Descargas aceleradas activas';

  @override
  String get enginesLoading => 'Comprobando motores';

  @override
  String get enginesMissing => 'Configuración pendiente';

  @override
  String get gpuAvailable => 'GPU disponible para conversiones';

  @override
  String get cpuProcessingAvailable => 'Procesamiento por CPU disponible';

  @override
  String get installRequiredEngines => 'Instala los motores requeridos';

  @override
  String get activeDownloadsTitle => 'Hay descargas activas';

  @override
  String get oneActiveDownloadMessage =>
      'Hay 1 descarga activa. Puedes pausarla para continuarla la próxima vez.';

  @override
  String manyActiveDownloadsMessage(int count) {
    return 'Hay $count descargas activas. Puedes pausarlas para continuarlas la próxima vez.';
  }

  @override
  String get activeOperationsTitle => 'Hay operaciones activas';

  @override
  String get activeToolOperationMessage =>
      'Hay una herramienta multimedia procesando un archivo. Debe detenerse antes de cerrar AirDown.';

  @override
  String activeCloseOperationsMessage(String operations) {
    return 'AirDown tiene operaciones en curso: $operations. Se guardará el estado y se detendrán de forma segura antes de cerrar.';
  }

  @override
  String get closeOperationDownloads => 'descargas';

  @override
  String get closeOperationMediaTool => 'herramienta multimedia';

  @override
  String get closeOperationInspection => 'inspección de enlace';

  @override
  String get closeOperationComponents =>
      'instalación o actualización de componentes';

  @override
  String activeDownloadsAndToolMessage(int count) {
    return 'Hay $count descargas activas y una herramienta multimedia procesando. Las descargas pueden pausarse; la herramienta se detendrá.';
  }

  @override
  String get cancel => 'Cancelar';

  @override
  String get exitAnyway => 'Salir de todos modos';

  @override
  String get pauseAndExit => 'Pausar y salir';

  @override
  String closeError(String error) {
    return 'No se pudo cerrar AirDown: $error';
  }

  @override
  String get settingsTitle => 'Configuración y Herramientas Avanzadas';

  @override
  String get settingsDescription =>
      'Gestiona los motores de descarga autónomos, integración de navegador, aceleración y preferencias.';

  @override
  String get appearanceAndLanguage => 'Apariencia e idioma';

  @override
  String get appearanceAndLanguageDescription =>
      'Personaliza AirDown y prepara la interfaz para más idiomas.';

  @override
  String get appLanguage => 'Idioma de la aplicación';

  @override
  String get appearanceLanguageRowDescription =>
      'Elige el idioma utilizado en menús, botones y mensajes.';

  @override
  String get spanish => 'Español';

  @override
  String get english => 'Inglés';

  @override
  String get theme => 'Tema';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeSystemDescription =>
      'Sigue automáticamente el tema claro u oscuro de Windows.';

  @override
  String get themeDarkDescription =>
      'Usa siempre el tema oscuro original de AirDown.';

  @override
  String get themeLightDescription =>
      'Usa siempre el nuevo tema claro de AirDown.';

  @override
  String get capabilityPackages => 'Paquetes de Capacidades de AirDown';

  @override
  String get atomicInstallDescription =>
      'Instalación atómica en %LOCALAPPDATA% con verificación SHA-256.';

  @override
  String get checkUpdates => 'Comprobar actualizaciones';

  @override
  String get hardwareAcceleration => 'Aceleración por Hardware (GPU)';

  @override
  String get gpuAutomaticUsage =>
      'Uso automático en recorte exacto y conversión 9:16.';

  @override
  String activeEncoders(String encoders) {
    return 'Encoders activos: $encoders • Uso automático en recorte exacto y conversión 9:16.';
  }

  @override
  String get gpuCpuFallback =>
      'No se detectó GPU compatible para codificación por hardware. Se utilizará CPU multinúcleo.';

  @override
  String get powerTools => 'Herramientas de Potencia (yt-dlp)';

  @override
  String get browserSessionTitle => 'Importar sesión y cookies del navegador';

  @override
  String get browserSessionDescription =>
      'Permite descargar videos privados o con restricción de edad usando la sesión de tu navegador.';

  @override
  String get sponsorBlockTitle =>
      'Omitir patrocinadores automáticamente (SponsorBlock)';

  @override
  String get sponsorBlockDescription =>
      'Corta automáticamente segmentos de publicidad, intros y promociones.';

  @override
  String get embedSubtitlesTitle => 'Incrustar subtítulos automáticamente';

  @override
  String get embedSubtitlesDescription =>
      'Descarga e incrusta pistas de subtítulos en el contenedor de video.';

  @override
  String get rateLimitTitle => 'Límite de velocidad de descarga (-r)';

  @override
  String get rateLimitDescription =>
      'Restringe el ancho de banda para no saturar tu conexión a Internet.';

  @override
  String get noLimit => 'Sin límite (Máxima)';

  @override
  String get downloadArchiveDescription =>
      'Guarda un registro local para omitir automáticamente videos ya descargados en playlists recurrentes.';

  @override
  String get avoidDuplicateDownloads =>
      'Evitar descargas duplicadas (--download-archive)';

  @override
  String get generalDownloadPreferences => 'Preferencias generales de descarga';

  @override
  String get defaultDestinationFolder => 'Carpeta de destino predeterminada';

  @override
  String get change => 'Cambiar';

  @override
  String get maxConcurrentDownloads => 'Descargas simultáneas máximas en cola';

  @override
  String get maxConcurrentDownloadsDescription =>
      'Número de descargas concurrentes en la cola activa.';

  @override
  String get ultraFastDownloads => 'Descargas ultrarrápidas';

  @override
  String get pasteAnyMediaLink =>
      'Pega cualquier enlace multimedia de YouTube, TikTok, Instagram, X o más de 1,000 sitios web.';

  @override
  String downloadsInProgress(int count) {
    return '$count en curso';
  }

  @override
  String get quickRecipes => 'Recetas y Presets Rápidos';

  @override
  String get optimizedConfigurations => 'Configuraciones optimizadas';

  @override
  String get metadata => 'Metadatos';

  @override
  String get artwork => 'Carátula';

  @override
  String get decoupledCapabilities =>
      'Arquitectura de capacidades desacopladas';

  @override
  String get decoupledCapabilitiesDescription =>
      'AirDown mantiene un instalador ligero para Windows. Descarga y actualiza de forma transparente motores como yt-dlp, FFmpeg y Deno únicamente cuando los necesitas.';

  @override
  String get downloadQueue => 'Cola de Descargas';

  @override
  String queueStats(int active, int completed, int total) {
    return '$active activas • $completed completadas • $total totales';
  }

  @override
  String get clearCompleted => 'Limpiar completadas';

  @override
  String get filterAll => 'Todos';

  @override
  String get filterActive => 'En curso';

  @override
  String get filterCompleted => 'Completados';

  @override
  String get filterFailed => 'Con error';

  @override
  String get emptyQueue => 'No hay descargas en la cola';

  @override
  String get emptyFilter => 'No hay descargas en este filtro';

  @override
  String get emptyQueueHint =>
      'Pega un enlace en la pestaña «Descargas» para comenzar.';

  @override
  String playlistAvailableVideos(String uploader, int count) {
    return '$uploader • $count videos disponibles';
  }

  @override
  String get selectAll => 'Seleccionar todo';

  @override
  String get deselectAll => 'Deseleccionar todo';

  @override
  String get concatPlaylistDescription =>
      'Unir todos los videos de la lista en un único archivo de video final (--concat-playlist)';

  @override
  String selectedVideosCount(int selected, int total) {
    return '$selected de $total videos seleccionados';
  }

  @override
  String joinAndDownloadVideos(int count) {
    return 'Unir y descargar $count videos';
  }

  @override
  String downloadVideos(int count) {
    return 'Descargar $count videos';
  }

  @override
  String get downloadEngine => 'Motor de descargas (yt-dlp)';

  @override
  String get downloadEngineDescription =>
      'Descarga videos, formatos y listas de reproducción desde cientos de sitios web.';

  @override
  String get mediaToolsEngine => 'Herramientas multimedia (FFmpeg)';

  @override
  String get mediaToolsEngineDescription =>
      'Combina video y audio en alta definición, convierte formatos, extrae audio e inspecciona streams.';

  @override
  String get webCompatibilityEngine =>
      'Motor de compatibilidad web (Deno ≥ 2.3.0)';

  @override
  String get webCompatibilityEngineDescription =>
      'Ejecuta JavaScript para resolver desafíos y firmas complejas de sitios web.';

  @override
  String get additionalCapabilitiesRequired =>
      'Capacidades adicionales requeridas';

  @override
  String capabilitiesRequiredDescription(String components) {
    return 'Para procesar esta calidad o formato se requiere instalar: $components. Se descarga una sola vez.';
  }

  @override
  String installingCapabilities(String progress) {
    return 'Instalando paquetes de capacidad... $progress%';
  }

  @override
  String get installAndContinue => 'Instalar y continuar';

  @override
  String get setupAirDownTitle => 'Prepara AirDown';

  @override
  String get setupAirDownDescription =>
      'AirDown instalará los motores locales que necesita para descargar, combinar y procesar contenido. No tendrás que configurar nada manualmente.';

  @override
  String get installRecommendedEngines => 'Instalar motores recomendados';

  @override
  String get installingRecommendedEngines => 'Preparando motores…';

  @override
  String get chooseComponents => 'Elegir componentes';

  @override
  String get notNow => 'Ahora no';

  @override
  String get installing => 'Instalando';

  @override
  String installingComponentProgress(String component, int progress) {
    return 'Instalando $component… $progress%';
  }

  @override
  String get goToDownloads => 'Ir a Descargas';

  @override
  String get openComponents => 'Abrir Componentes';

  @override
  String get emptyFilterHint => 'Cambia el filtro para ver otras descargas.';

  @override
  String get updateRequired => 'Actualización requerida';

  @override
  String get installed => 'Instalado';

  @override
  String get notInstalled => 'No instalado';

  @override
  String versionLabel(String version) {
    return 'Versión: $version';
  }

  @override
  String officialVersion(String version) {
    return 'Oficial: $version';
  }

  @override
  String channelLabel(String channel) {
    return 'Canal: $channel';
  }

  @override
  String releaseLabel(String release) {
    return 'Publicación: $release';
  }

  @override
  String sizeLabel(int size) {
    return 'Tamaño: ~$size MB';
  }

  @override
  String downloadingComponent(String progress) {
    return 'Descargando y verificando componente... $progress%';
  }

  @override
  String get restorePrevious => 'Restaurar anterior';

  @override
  String get updateEngine => 'Actualizar motor';

  @override
  String updateToVersion(String version) {
    return 'Actualizar a $version';
  }

  @override
  String get reinstall => 'Reinstalar';

  @override
  String get installComponent => 'Instalar Componente';

  @override
  String get statusQueued => 'En cola';

  @override
  String get statusFetchingMetadata => 'Obteniendo información';

  @override
  String get statusDownloading => 'Descargando';

  @override
  String get statusProcessing => 'Procesando multimedia';

  @override
  String get statusVerifying => 'Verificando archivo';

  @override
  String get statusCompleted => 'Completado';

  @override
  String get statusSkipped => 'Omitido: ya descargado';

  @override
  String get statusFailed => 'Error';

  @override
  String get statusPaused => 'Pausado';

  @override
  String get statusCanceled => 'Cancelado';

  @override
  String get pauseDownload => 'Pausar descarga';

  @override
  String get resume => 'Reanudar';

  @override
  String get retry => 'Reintentar';

  @override
  String get delete => 'Eliminar';

  @override
  String get openInTools =>
      'Abrir en Herramientas (Remux, recorte, audio, GIF...)';

  @override
  String get openFolder => 'Abrir en carpeta';

  @override
  String get removeFromList => 'Eliminar de la lista';

  @override
  String errorLabel(String error) {
    return 'Error: $error';
  }

  @override
  String get webLink => 'Enlace web';

  @override
  String get pasteClipboard => 'Pegar desde el portapapeles';

  @override
  String get paste => 'Pegar';

  @override
  String get urlHint => 'Pega un enlace de video o playlist aquí...';

  @override
  String get singleVideoTooltip =>
      'Descarga instantáneamente sólo este video sin procesar toda la playlist';

  @override
  String get onlyThisVideo => 'Solo este video';

  @override
  String get playlistTooltip => 'Inspeccionar todos los videos de la playlist';

  @override
  String get playlist => 'Playlist';

  @override
  String get inspect => 'Inspeccionar';

  @override
  String get mixedPlaylistDetected =>
      'Se detectó un video dentro de una playlist. Puedes procesar «Sólo este video» inmediatamente o inspeccionar la playlist completa.';

  @override
  String playlistUrlDescription(int count) {
    return 'Esta URL es una playlist ($count elementos). Puedes descargar el video actual o procesar la lista completa.';
  }

  @override
  String get viewList => 'Ver lista';

  @override
  String get combinedVideoAudio => 'Video y audio combinado';

  @override
  String get audioOnly => 'Sólo audio';

  @override
  String get advancedOptions =>
      'Opciones Avanzadas (Multiaudio, Filtros, Subtítulos)';

  @override
  String get allAudioTracks =>
      'Descargar todas las pistas de audio disponibles (MKV multiaudio maestro)';

  @override
  String get preferredAudioLanguage => 'Idioma de audio preferido:';

  @override
  String get defaultMain => 'Predeterminado / Principal';

  @override
  String get downloadEmbedSubtitles => 'Descargar e Incrustar Subtítulos';

  @override
  String get spanishEnglish => 'Español + Inglés';

  @override
  String get spanishOnly => 'Sólo español';

  @override
  String get englishOnly => 'Sólo inglés';

  @override
  String get allLanguages => 'Todos los idiomas';

  @override
  String get softSubtitles => 'Incrustados (subtítulos opcionales)';

  @override
  String get hardSubtitles => 'Quemados en el video';

  @override
  String get skipSponsors => 'Omitir Patrocinadores e Intros (SponsorBlock)';

  @override
  String get splitChapters =>
      'Dividir automáticamente por Capítulos (--split-chapters)';

  @override
  String get trimTimeRange => 'Recortar fragmento de tiempo';

  @override
  String get to => 'a';

  @override
  String get videoRange => 'Rango de videos (-I):';

  @override
  String get excludeLive => 'Excluir directos';

  @override
  String get turboAcceleration => 'Aceleración turbo (hilos de descarga):';

  @override
  String get customTracks =>
      'Personalizar pistas específicas de audio y video (-f)';

  @override
  String get downloadThisVideo => 'Descargar este video';

  @override
  String get downloadNow => 'Descargar Ahora';

  @override
  String get multimedia => 'Multimedia';

  @override
  String get instantRemux => 'Remux Instantáneo';

  @override
  String get instantRemuxDescription =>
      'Cambia el contenedor sin recodificar ni perder calidad.';

  @override
  String get trimVideoAudio => 'Recortar video / audio';

  @override
  String get trimVideoAudioDescription =>
      'Corta por marcas de tiempo en modo rápido o frame-perfect.';

  @override
  String get verticalConverter => 'Convertidor 9:16 para Shorts / Reels';

  @override
  String get verticalConverterDescription =>
      'Adapta videos horizontales a formato vertical con fondo desenfocado o recorte.';

  @override
  String get extractAudioTrack => 'Extraer Pista de Audio';

  @override
  String get extractAudioDescription =>
      'Extrae el audio y guárdalo en MP3 320 kbps, AAC o mediante copia directa.';

  @override
  String get normalizeAudio => 'Normalizar Audio (EBU R128)';

  @override
  String get normalizeAudioDescription =>
      'Nivela la sonoridad al estándar broadcast para evitar picos y volumen bajo.';

  @override
  String get silenceDetector => 'Detector y eliminador de silencios';

  @override
  String get silenceDetectorDescription =>
      'Analiza y elimina pausas en grabaciones y podcasts.';

  @override
  String get createOptimizedGif => 'Crear GIF Optimizado';

  @override
  String get createGifDescription =>
      'Genera una animación fluida mediante una paleta de color optimizada.';

  @override
  String get verifyFileIntegrity => 'Verificar integridad del archivo';

  @override
  String get verifyFileIntegrityDescription =>
      'Decodifica el archivo para detectar corrupción o fotogramas dañados.';

  @override
  String get contactSheet => 'Hoja de miniaturas (Storyboard)';

  @override
  String get contactSheetDescription =>
      'Genera una cuadrícula de fotogramas para resumir el contenido.';

  @override
  String get multimediaTool => 'Herramienta multimedia';

  @override
  String get multimediaToolDescription =>
      'Procesa y optimiza archivos multimedia localmente con FFmpeg.';

  @override
  String operationCompleted(String file) {
    return 'Operación completada correctamente: $file';
  }

  @override
  String get processingWithFfmpeg =>
      'Procesando archivo localmente con FFmpeg...';

  @override
  String get dragMediaFile =>
      'Arrastra un archivo multimedia aquí o pega su ruta';

  @override
  String get supportedMediaFormats =>
      'Compatible con MP4, MKV, WebM, MOV, AVI, MP3, M4A, FLAC, WAV, GIF y más.';

  @override
  String get analyzeFile => 'Analizar Archivo';

  @override
  String get remux => 'Remux';

  @override
  String get trim => 'Recortar';

  @override
  String get extractAudio => 'Extraer audio';

  @override
  String get normalize => 'Normalizar';

  @override
  String get silences => 'Silencios';

  @override
  String get createGif => 'Crear GIF';

  @override
  String get verify => 'Verificar';

  @override
  String get quickAccess => 'Acceso rápido';

  @override
  String get clickToolHint =>
      'Haz clic en cualquier herramienta para iniciar o ver detalles';

  @override
  String get categoryAll => 'Todos';

  @override
  String get categoryVideo => 'Video';

  @override
  String get categoryAudio => 'Audio';

  @override
  String get categoryMetadata => 'Metadatos';

  @override
  String get availableTools => 'Todas las herramientas';

  @override
  String get duration => 'Duración';

  @override
  String get resolution => 'Resolución';

  @override
  String get videoCodec => 'Códec de video';

  @override
  String get audioCodec => 'Códec de audio';

  @override
  String get subtitles => 'Subtítulos';

  @override
  String get targetFormat => 'Formato de destino:';

  @override
  String get trimFile => 'Recortar archivo';

  @override
  String get preciseMode => 'Modo preciso (frame-perfect)';

  @override
  String get fastMode => 'Rápido (-c copy, por keyframes)';

  @override
  String get adaptationStyle => 'Estilo de adaptación:';

  @override
  String get verifyIntegrity => 'Verificar integridad';

  @override
  String get integrityExplanation =>
      'FFmpeg realizará una decodificación completa para comprobar que no existan fotogramas dañados ni corrupción del bitstream.';

  @override
  String get originalNotModified => 'El archivo original no se modificará.';

  @override
  String get gridLayout => 'Disposición de cuadrícula:';

  @override
  String get generateImage => 'Generar imagen';

  @override
  String get durationSeconds => 'Duración (seg):';

  @override
  String get generateGif => 'Generar GIF';

  @override
  String get normalizeExplanation =>
      'Aplica el filtro loudnorm estándar para equilibrar la sonoridad sin distorsión.';

  @override
  String get videoStreamPreserved =>
      'El stream de video se mantendrá intacto (-c:v copy).';

  @override
  String get startNormalization => 'Iniciar normalización';

  @override
  String get audioFormat => 'Formato de audio:';

  @override
  String get originalWithoutReencoding => 'Original directo sin recodificar';

  @override
  String get nonDestructiveAnalysis => 'Paso 1: análisis no destructivo';

  @override
  String get silenceAnalysisDescription =>
      'Analiza el archivo con silencedetect para calcular cuánto silencio se puede eliminar.';

  @override
  String get analysisCompleted => 'Análisis completado';

  @override
  String get removeSilences => 'Eliminar silencios';

  @override
  String get container => 'Contenedor';

  @override
  String get audioTracks => 'Pistas de audio';

  @override
  String trackCount(int count) {
    return '$count pistas';
  }

  @override
  String get fileRecommendations => 'Recomendaciones para este archivo';

  @override
  String get recommendRemuxTitle => 'Convertir a MP4 sin recodificar';

  @override
  String get recommendRemuxDescription =>
      'Los códecs detectados son compatibles con MP4; cambia el contenedor sin recodificar ni perder calidad.';

  @override
  String get recommendRemuxBadge => 'Compatible · Sin pérdida';

  @override
  String get recommendRemuxAction => 'Remux a MP4';

  @override
  String get recommendMultipleAudioTitle =>
      'Múltiples pistas de audio detectadas';

  @override
  String recommendMultipleAudioDescription(int count) {
    return 'Se detectaron $count pistas. Puedes extraer una pista de audio independiente.';
  }

  @override
  String recommendMultipleAudioBadge(int count) {
    return '$count Pistas de Audio';
  }

  @override
  String get recommendExtractAudioTitle => 'Extraer pista de audio';

  @override
  String get recommendExtractAudioDescription =>
      'Guarda el audio en MP3 320 kbps o AAC de alta fidelidad sin procesar video.';

  @override
  String get recommendExtractAudioBadge => 'Audio Puro';

  @override
  String get recommendExtractAudioAction => 'Extraer Audio';

  @override
  String get recommendNormalizeTitle => 'Nivelar volumen del audio';

  @override
  String get recommendNormalizeDescription =>
      'Ajusta la sonoridad del audio con loudnorm preservando el video original.';

  @override
  String get recommendNormalizeAudioOnlyTitle => 'Normalizar volumen del audio';

  @override
  String get recommendNormalizeAudioOnlyDescription =>
      'Normaliza a -14 LUFS para reproducción consistente en plataformas online y limita los picos a -1.5 dBTP.';

  @override
  String get recommendNormalizeBadge => 'Loudnorm · -14 LUFS';

  @override
  String get recommendNormalizeAction => 'Normalizar';

  @override
  String get recommendGifTitle => 'Crear GIF / WebP animado';

  @override
  String get recommendGifDescription =>
      'Convierte un fragmento en GIF de alta fidelidad con paleta optimizada.';

  @override
  String get recommendGifBadge => 'Palettegen';

  @override
  String get recommendGifAction => 'Crear GIF';

  @override
  String get recommendVerticalTitle => 'Adaptar a formato vertical (9:16)';

  @override
  String get recommendVerticalDescription =>
      'Convierte este video horizontal a 9:16 para TikTok, Reels o Shorts con fondo borroso.';

  @override
  String get recommendVerticalBadge => 'Shorts y TikTok';

  @override
  String get recommendVerticalAction => 'Convertir a 9:16';

  @override
  String get recommendTrimTitle => 'Recortar fragmento específico';

  @override
  String get recommendTrimDescription =>
      'Corta por marcas de tiempo con modo rápido sin pérdida o frame-perfect.';

  @override
  String get recommendTrimBadge => 'Recorte';

  @override
  String get recommendTrimAction => 'Recortar';

  @override
  String get preset4kBest => '4K máxima calidad';

  @override
  String get preset1440pBest => '2K (1440p) máxima calidad';

  @override
  String get preset1080p => '1080p Full HD (MP4)';

  @override
  String get preset720p => '720p HD (MP4)';

  @override
  String get preset480p => '480p ligero (MP4)';

  @override
  String get presetMp3 => 'Audio MP3 (320 kbps)';

  @override
  String get presetM4a => 'Audio M4A (AAC alta calidad)';

  @override
  String get presetOpus => 'Audio Opus (voz / calidad pura)';

  @override
  String get presetOriginalAudio => 'Audio original sin conversión';

  @override
  String get recipeStandardVideo => 'Video estándar (1080p MP4)';

  @override
  String get recipeMp3Artwork => 'Música MP3 con carátula';

  @override
  String get recipeMaximumQuality => 'Máxima calidad (4K)';

  @override
  String get selectMediaFile =>
      'Selecciona un archivo multimedia para usar esta herramienta';

  @override
  String get localFilePath => 'Ruta del archivo local:';

  @override
  String get localFilePathExample => 'C:\\Videos\\archivo.mp4...';

  @override
  String get loadAndOpen => 'Cargar y abrir';

  @override
  String get localProcessingPrivacy =>
      'Procesa y optimiza tus archivos localmente. Nada se sube a Internet.';

  @override
  String get changeFile => 'Cambiar Archivo';

  @override
  String get pastePath => 'Pegar ruta desde el portapapeles';

  @override
  String get browse => 'Examinar';

  @override
  String get remuxDialogDescription =>
      'Cambia el contenedor del archivo sin recodificar ni perder calidad.';

  @override
  String get startRemux => 'Iniciar Remux';

  @override
  String get trimIntervalDescription =>
      'Establece el intervalo de tiempo para extraer sólo la parte deseada.';

  @override
  String get startTime => 'Tiempo de inicio:';

  @override
  String get endTime => 'Tiempo final:';

  @override
  String get highQualityH264 => 'Recodifica con H.264 de alta calidad';

  @override
  String get startTrim => 'Iniciar recorte';

  @override
  String get verticalDialogDescription =>
      'Reencuadra el video horizontal a formato vertical 1080x1920 para redes sociales.';

  @override
  String get blurBackground => 'Fondo ampliado y desenfocado (Recomendado)';

  @override
  String get centerCrop => 'Recorte central 9:16';

  @override
  String get blackBars => 'Ajustar con bandas negras';

  @override
  String get convertVertical => 'Convertir a 9:16';

  @override
  String get scanFile => 'Escanear archivo';

  @override
  String frameGrid(int columns, int rows, int frames) {
    return '$columns × $rows ($frames fotogramas)';
  }

  @override
  String get gifDialogDescription =>
      'Genera un GIF animado en dos pasadas con una paleta de color optimizada.';

  @override
  String get silenceDialogDescription =>
      'Detecta pausas en grabaciones de voz para condensar el contenido y ahorrar tiempo.';

  @override
  String get scanSilences => 'Escanear silencios';

  @override
  String detectedPauses(int count) {
    return 'Pausas detectadas: $count';
  }

  @override
  String removableTime(String time) {
    return 'Tiempo total eliminable: $time';
  }

  @override
  String get disabled => 'Desactivado';

  @override
  String get close => 'Cerrar';

  @override
  String get minimize => 'Minimizar';

  @override
  String get maximize => 'Maximizar';

  @override
  String get restore => 'Restaurar';

  @override
  String get resultReady => 'Archivo listo';

  @override
  String get openFile => 'Abrir archivo';

  @override
  String get operationRemux => 'Cambiando el contenedor sin perder calidad...';

  @override
  String get operationGif => 'Generando GIF optimizado...';

  @override
  String get operationNormalizeAudio => 'Normalizando volumen a -14 LUFS...';

  @override
  String get operationExtractAudio => 'Extrayendo la pista de audio...';

  @override
  String get operationFastTrim => 'Recortando rápidamente sin recodificar...';

  @override
  String get operationExactTrim =>
      'Recortando con precisión fotograma a fotograma...';

  @override
  String get operationVertical => 'Convirtiendo a formato vertical 9:16...';

  @override
  String get operationVerify => 'Verificando la integridad del archivo...';

  @override
  String get operationContactSheet => 'Generando la hoja de contactos...';

  @override
  String get operationDetectSilences => 'Analizando intervalos de silencio...';

  @override
  String get operationRemoveSilences => 'Eliminando silencios del archivo...';

  @override
  String get settingsSaveError =>
      'No se pudo guardar la configuración. Revisa los permisos de la carpeta de datos e inténtalo de nuevo.';

  @override
  String get historySaveError =>
      'No se pudo guardar el historial de descargas. La cola actual sigue funcionando, pero podría no recuperarse al reiniciar.';

  @override
  String get localPathHint =>
      'Pega la ruta de un archivo local (ej. C:\\\\Videos\\\\stream.mkv)...';

  @override
  String producedFileCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count archivos generados',
      one: '1 archivo generado',
    );
    return '$_temp0';
  }

  @override
  String get errorOutdatedExtractor =>
      'El motor de compatibilidad necesita actualizarse. AirDown lo intentará automáticamente.';

  @override
  String get errorPrivateVideo =>
      'Este video es privado o requiere permisos especiales.';

  @override
  String get errorUnavailableVideo => 'El contenido ya no está disponible.';

  @override
  String get errorGeoBlocked => 'Este contenido está bloqueado en tu región.';

  @override
  String get errorLoginRequired =>
      'El contenido requiere iniciar sesión o verificar la edad.';

  @override
  String get errorNetwork => 'Ocurrió un problema de conexión a internet.';

  @override
  String get errorUnsupportedUrl =>
      'El enlace no es compatible o no es válido.';

  @override
  String get errorUnknownDownload => 'La descarga no pudo completarse.';

  @override
  String get errorDownloadInterrupted =>
      'La comunicación con el motor de descargas terminó inesperadamente. Puedes reintentar la descarga.';

  @override
  String get errorOutputMissing =>
      'El motor terminó sin producir el archivo esperado.';

  @override
  String get errorSubtitleBurnFailed =>
      'No se pudieron integrar los subtítulos en el video.';

  @override
  String get errorVerificationFailed =>
      'El archivo producido no superó la verificación de integridad.';

  @override
  String get errorExtractorRepairFailed =>
      'No se pudo actualizar el motor de descargas.';

  @override
  String get repairingExtractor =>
      'Actualizando el motor y reintentando automáticamente...';

  @override
  String get invalidTimestamp =>
      'Usa un tiempo válido, por ejemplo 00:30 o 01:02:15.';

  @override
  String get endMustFollowStart =>
      'El tiempo final debe ser posterior al tiempo inicial.';

  @override
  String get invalidPositiveDuration =>
      'La duración debe ser un número mayor que cero.';

  @override
  String get invalidPlaylistRange => 'Usa un rango válido, por ejemplo 1:20.';

  @override
  String get filePathRequired => 'Selecciona o pega la ruta de un archivo.';

  @override
  String get fileDoesNotExist => 'El archivo seleccionado ya no existe.';

  @override
  String get cancelAnalysis => 'Cancelar análisis';

  @override
  String get analysisCancelled => 'Análisis cancelado.';

  @override
  String get toolErrorAnalyze => 'No se pudo analizar el archivo.';

  @override
  String get toolErrorProcess => 'La operación multimedia no pudo completarse.';

  @override
  String get componentInstallError => 'No se pudo instalar el componente.';

  @override
  String get componentUpdateError =>
      'No se pudieron consultar algunas actualizaciones.';

  @override
  String get componentRollbackError =>
      'No se pudo restaurar la versión anterior.';

  @override
  String get inspectionFailed => 'No se pudo inspeccionar el enlace.';

  @override
  String get inspectionEngineInstallFailed =>
      'No se pudo instalar el motor necesario para inspeccionar el enlace.';

  @override
  String get openFileFailed =>
      'No se pudo abrir el archivo. Es posible que haya sido movido o eliminado.';

  @override
  String get openFolderFailed => 'No se pudo abrir la carpeta de destino.';

  @override
  String get recipesRequireInspection =>
      'Inspecciona primero un enlace para usar esta receta.';

  @override
  String get errorDetailsAvailableInLog =>
      'Los detalles técnicos se guardaron en el registro de diagnóstico.';
}
