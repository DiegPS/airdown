import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In es, this message translates to:
  /// **'AirDown'**
  String get appTitle;

  /// No description provided for @navigation.
  ///
  /// In es, this message translates to:
  /// **'NAVEGACIÓN'**
  String get navigation;

  /// No description provided for @downloads.
  ///
  /// In es, this message translates to:
  /// **'Descargas'**
  String get downloads;

  /// No description provided for @queue.
  ///
  /// In es, this message translates to:
  /// **'Cola'**
  String get queue;

  /// No description provided for @tools.
  ///
  /// In es, this message translates to:
  /// **'Herramientas'**
  String get tools;

  /// No description provided for @components.
  ///
  /// In es, this message translates to:
  /// **'Componentes'**
  String get components;

  /// No description provided for @enginesReady.
  ///
  /// In es, this message translates to:
  /// **'Motores listos'**
  String get enginesReady;

  /// No description provided for @acceleratedDownloadsActive.
  ///
  /// In es, this message translates to:
  /// **'Descargas aceleradas activas'**
  String get acceleratedDownloadsActive;

  /// No description provided for @enginesLoading.
  ///
  /// In es, this message translates to:
  /// **'Comprobando motores'**
  String get enginesLoading;

  /// No description provided for @enginesMissing.
  ///
  /// In es, this message translates to:
  /// **'Configuración pendiente'**
  String get enginesMissing;

  /// No description provided for @gpuAvailable.
  ///
  /// In es, this message translates to:
  /// **'GPU disponible para conversiones'**
  String get gpuAvailable;

  /// No description provided for @cpuProcessingAvailable.
  ///
  /// In es, this message translates to:
  /// **'Procesamiento por CPU disponible'**
  String get cpuProcessingAvailable;

  /// No description provided for @installRequiredEngines.
  ///
  /// In es, this message translates to:
  /// **'Instala los motores requeridos'**
  String get installRequiredEngines;

  /// No description provided for @activeDownloadsTitle.
  ///
  /// In es, this message translates to:
  /// **'Hay descargas activas'**
  String get activeDownloadsTitle;

  /// No description provided for @oneActiveDownloadMessage.
  ///
  /// In es, this message translates to:
  /// **'Hay 1 descarga activa. Puedes pausarla para continuarla la próxima vez.'**
  String get oneActiveDownloadMessage;

  /// No description provided for @manyActiveDownloadsMessage.
  ///
  /// In es, this message translates to:
  /// **'Hay {count} descargas activas. Puedes pausarlas para continuarlas la próxima vez.'**
  String manyActiveDownloadsMessage(int count);

  /// No description provided for @activeOperationsTitle.
  ///
  /// In es, this message translates to:
  /// **'Hay operaciones activas'**
  String get activeOperationsTitle;

  /// No description provided for @activeToolOperationMessage.
  ///
  /// In es, this message translates to:
  /// **'Hay una herramienta multimedia procesando un archivo. Debe detenerse antes de cerrar AirDown.'**
  String get activeToolOperationMessage;

  /// No description provided for @activeCloseOperationsMessage.
  ///
  /// In es, this message translates to:
  /// **'AirDown tiene operaciones en curso: {operations}. Se guardará el estado y se detendrán de forma segura antes de cerrar.'**
  String activeCloseOperationsMessage(String operations);

  /// No description provided for @closeOperationDownloads.
  ///
  /// In es, this message translates to:
  /// **'descargas'**
  String get closeOperationDownloads;

  /// No description provided for @closeOperationMediaTool.
  ///
  /// In es, this message translates to:
  /// **'herramienta multimedia'**
  String get closeOperationMediaTool;

  /// No description provided for @closeOperationInspection.
  ///
  /// In es, this message translates to:
  /// **'inspección de enlace'**
  String get closeOperationInspection;

  /// No description provided for @closeOperationComponents.
  ///
  /// In es, this message translates to:
  /// **'instalación o actualización de componentes'**
  String get closeOperationComponents;

  /// No description provided for @activeDownloadsAndToolMessage.
  ///
  /// In es, this message translates to:
  /// **'Hay {count} descargas activas y una herramienta multimedia procesando. Las descargas pueden pausarse; la herramienta se detendrá.'**
  String activeDownloadsAndToolMessage(int count);

  /// No description provided for @cancel.
  ///
  /// In es, this message translates to:
  /// **'Cancelar'**
  String get cancel;

  /// No description provided for @exitAnyway.
  ///
  /// In es, this message translates to:
  /// **'Salir de todos modos'**
  String get exitAnyway;

  /// No description provided for @pauseAndExit.
  ///
  /// In es, this message translates to:
  /// **'Pausar y salir'**
  String get pauseAndExit;

  /// No description provided for @closeError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo cerrar AirDown: {error}'**
  String closeError(String error);

  /// No description provided for @settingsTitle.
  ///
  /// In es, this message translates to:
  /// **'Configuración y Herramientas Avanzadas'**
  String get settingsTitle;

  /// No description provided for @settingsDescription.
  ///
  /// In es, this message translates to:
  /// **'Gestiona los motores de descarga autónomos, integración de navegador, aceleración y preferencias.'**
  String get settingsDescription;

  /// No description provided for @appearanceAndLanguage.
  ///
  /// In es, this message translates to:
  /// **'Apariencia e idioma'**
  String get appearanceAndLanguage;

  /// No description provided for @appearanceAndLanguageDescription.
  ///
  /// In es, this message translates to:
  /// **'Personaliza AirDown y prepara la interfaz para más idiomas.'**
  String get appearanceAndLanguageDescription;

  /// No description provided for @appLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma de la aplicación'**
  String get appLanguage;

  /// No description provided for @appearanceLanguageRowDescription.
  ///
  /// In es, this message translates to:
  /// **'Elige el idioma utilizado en menús, botones y mensajes.'**
  String get appearanceLanguageRowDescription;

  /// No description provided for @spanish.
  ///
  /// In es, this message translates to:
  /// **'Español'**
  String get spanish;

  /// No description provided for @english.
  ///
  /// In es, this message translates to:
  /// **'Inglés'**
  String get english;

  /// No description provided for @theme.
  ///
  /// In es, this message translates to:
  /// **'Tema'**
  String get theme;

  /// No description provided for @themeSystem.
  ///
  /// In es, this message translates to:
  /// **'Sistema'**
  String get themeSystem;

  /// No description provided for @themeDark.
  ///
  /// In es, this message translates to:
  /// **'Oscuro'**
  String get themeDark;

  /// No description provided for @themeLight.
  ///
  /// In es, this message translates to:
  /// **'Claro'**
  String get themeLight;

  /// No description provided for @themeSystemDescription.
  ///
  /// In es, this message translates to:
  /// **'Sigue automáticamente el tema claro u oscuro de Windows.'**
  String get themeSystemDescription;

  /// No description provided for @themeDarkDescription.
  ///
  /// In es, this message translates to:
  /// **'Usa siempre el tema oscuro original de AirDown.'**
  String get themeDarkDescription;

  /// No description provided for @themeLightDescription.
  ///
  /// In es, this message translates to:
  /// **'Usa siempre el nuevo tema claro de AirDown.'**
  String get themeLightDescription;

  /// No description provided for @capabilityPackages.
  ///
  /// In es, this message translates to:
  /// **'Paquetes de Capacidades de AirDown'**
  String get capabilityPackages;

  /// No description provided for @atomicInstallDescription.
  ///
  /// In es, this message translates to:
  /// **'Instalación atómica en %LOCALAPPDATA% con verificación SHA-256.'**
  String get atomicInstallDescription;

  /// No description provided for @checkUpdates.
  ///
  /// In es, this message translates to:
  /// **'Comprobar actualizaciones'**
  String get checkUpdates;

  /// No description provided for @hardwareAcceleration.
  ///
  /// In es, this message translates to:
  /// **'Aceleración por Hardware (GPU)'**
  String get hardwareAcceleration;

  /// No description provided for @gpuAutomaticUsage.
  ///
  /// In es, this message translates to:
  /// **'Uso automático en recorte exacto y conversión 9:16.'**
  String get gpuAutomaticUsage;

  /// No description provided for @activeEncoders.
  ///
  /// In es, this message translates to:
  /// **'Encoders activos: {encoders} • Uso automático en recorte exacto y conversión 9:16.'**
  String activeEncoders(String encoders);

  /// No description provided for @gpuCpuFallback.
  ///
  /// In es, this message translates to:
  /// **'No se detectó GPU compatible para codificación por hardware. Se utilizará CPU multinúcleo.'**
  String get gpuCpuFallback;

  /// No description provided for @powerTools.
  ///
  /// In es, this message translates to:
  /// **'Herramientas de Potencia (yt-dlp)'**
  String get powerTools;

  /// No description provided for @browserSessionTitle.
  ///
  /// In es, this message translates to:
  /// **'Importar sesión y cookies del navegador'**
  String get browserSessionTitle;

  /// No description provided for @browserSessionDescription.
  ///
  /// In es, this message translates to:
  /// **'Permite descargar videos privados o con restricción de edad usando la sesión de tu navegador.'**
  String get browserSessionDescription;

  /// No description provided for @sponsorBlockTitle.
  ///
  /// In es, this message translates to:
  /// **'Omitir patrocinadores automáticamente (SponsorBlock)'**
  String get sponsorBlockTitle;

  /// No description provided for @sponsorBlockDescription.
  ///
  /// In es, this message translates to:
  /// **'Corta automáticamente segmentos de publicidad, intros y promociones.'**
  String get sponsorBlockDescription;

  /// No description provided for @embedSubtitlesTitle.
  ///
  /// In es, this message translates to:
  /// **'Incrustar subtítulos automáticamente'**
  String get embedSubtitlesTitle;

  /// No description provided for @embedSubtitlesDescription.
  ///
  /// In es, this message translates to:
  /// **'Descarga e incrusta pistas de subtítulos en el contenedor de video.'**
  String get embedSubtitlesDescription;

  /// No description provided for @rateLimitTitle.
  ///
  /// In es, this message translates to:
  /// **'Límite de velocidad de descarga (-r)'**
  String get rateLimitTitle;

  /// No description provided for @rateLimitDescription.
  ///
  /// In es, this message translates to:
  /// **'Restringe el ancho de banda para no saturar tu conexión a Internet.'**
  String get rateLimitDescription;

  /// No description provided for @noLimit.
  ///
  /// In es, this message translates to:
  /// **'Sin límite (Máxima)'**
  String get noLimit;

  /// No description provided for @downloadArchiveDescription.
  ///
  /// In es, this message translates to:
  /// **'Guarda un registro local para omitir automáticamente videos ya descargados en playlists recurrentes.'**
  String get downloadArchiveDescription;

  /// No description provided for @avoidDuplicateDownloads.
  ///
  /// In es, this message translates to:
  /// **'Evitar descargas duplicadas (--download-archive)'**
  String get avoidDuplicateDownloads;

  /// No description provided for @generalDownloadPreferences.
  ///
  /// In es, this message translates to:
  /// **'Preferencias generales de descarga'**
  String get generalDownloadPreferences;

  /// No description provided for @defaultDestinationFolder.
  ///
  /// In es, this message translates to:
  /// **'Carpeta de destino predeterminada'**
  String get defaultDestinationFolder;

  /// No description provided for @change.
  ///
  /// In es, this message translates to:
  /// **'Cambiar'**
  String get change;

  /// No description provided for @maxConcurrentDownloads.
  ///
  /// In es, this message translates to:
  /// **'Descargas simultáneas máximas en cola'**
  String get maxConcurrentDownloads;

  /// No description provided for @maxConcurrentDownloadsDescription.
  ///
  /// In es, this message translates to:
  /// **'Número de descargas concurrentes en la cola activa.'**
  String get maxConcurrentDownloadsDescription;

  /// No description provided for @ultraFastDownloads.
  ///
  /// In es, this message translates to:
  /// **'Descargas ultrarrápidas'**
  String get ultraFastDownloads;

  /// No description provided for @pasteAnyMediaLink.
  ///
  /// In es, this message translates to:
  /// **'Pega cualquier enlace multimedia de YouTube, TikTok, Instagram, X o más de 1,000 sitios web.'**
  String get pasteAnyMediaLink;

  /// No description provided for @downloadsInProgress.
  ///
  /// In es, this message translates to:
  /// **'{count} en curso'**
  String downloadsInProgress(int count);

  /// No description provided for @quickRecipes.
  ///
  /// In es, this message translates to:
  /// **'Recetas y Presets Rápidos'**
  String get quickRecipes;

  /// No description provided for @optimizedConfigurations.
  ///
  /// In es, this message translates to:
  /// **'Configuraciones optimizadas'**
  String get optimizedConfigurations;

  /// No description provided for @metadata.
  ///
  /// In es, this message translates to:
  /// **'Metadatos'**
  String get metadata;

  /// No description provided for @artwork.
  ///
  /// In es, this message translates to:
  /// **'Carátula'**
  String get artwork;

  /// No description provided for @decoupledCapabilities.
  ///
  /// In es, this message translates to:
  /// **'Arquitectura de capacidades desacopladas'**
  String get decoupledCapabilities;

  /// No description provided for @decoupledCapabilitiesDescription.
  ///
  /// In es, this message translates to:
  /// **'AirDown mantiene un instalador ligero para Windows. Descarga y actualiza de forma transparente motores como yt-dlp, FFmpeg y Deno únicamente cuando los necesitas.'**
  String get decoupledCapabilitiesDescription;

  /// No description provided for @downloadQueue.
  ///
  /// In es, this message translates to:
  /// **'Cola de Descargas'**
  String get downloadQueue;

  /// No description provided for @queueStats.
  ///
  /// In es, this message translates to:
  /// **'{active} activas • {completed} completadas • {total} totales'**
  String queueStats(int active, int completed, int total);

  /// No description provided for @clearCompleted.
  ///
  /// In es, this message translates to:
  /// **'Limpiar completadas'**
  String get clearCompleted;

  /// No description provided for @filterAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get filterAll;

  /// No description provided for @filterActive.
  ///
  /// In es, this message translates to:
  /// **'En curso'**
  String get filterActive;

  /// No description provided for @filterCompleted.
  ///
  /// In es, this message translates to:
  /// **'Completados'**
  String get filterCompleted;

  /// No description provided for @filterFailed.
  ///
  /// In es, this message translates to:
  /// **'Con error'**
  String get filterFailed;

  /// No description provided for @emptyQueue.
  ///
  /// In es, this message translates to:
  /// **'No hay descargas en la cola'**
  String get emptyQueue;

  /// No description provided for @emptyFilter.
  ///
  /// In es, this message translates to:
  /// **'No hay descargas en este filtro'**
  String get emptyFilter;

  /// No description provided for @emptyQueueHint.
  ///
  /// In es, this message translates to:
  /// **'Pega un enlace en la pestaña «Descargas» para comenzar.'**
  String get emptyQueueHint;

  /// No description provided for @playlistAvailableVideos.
  ///
  /// In es, this message translates to:
  /// **'{uploader} • {count} videos disponibles'**
  String playlistAvailableVideos(String uploader, int count);

  /// No description provided for @selectAll.
  ///
  /// In es, this message translates to:
  /// **'Seleccionar todo'**
  String get selectAll;

  /// No description provided for @deselectAll.
  ///
  /// In es, this message translates to:
  /// **'Deseleccionar todo'**
  String get deselectAll;

  /// No description provided for @concatPlaylistDescription.
  ///
  /// In es, this message translates to:
  /// **'Unir todos los videos de la lista en un único archivo de video final (--concat-playlist)'**
  String get concatPlaylistDescription;

  /// No description provided for @selectedVideosCount.
  ///
  /// In es, this message translates to:
  /// **'{selected} de {total} videos seleccionados'**
  String selectedVideosCount(int selected, int total);

  /// No description provided for @joinAndDownloadVideos.
  ///
  /// In es, this message translates to:
  /// **'Unir y descargar {count} videos'**
  String joinAndDownloadVideos(int count);

  /// No description provided for @downloadVideos.
  ///
  /// In es, this message translates to:
  /// **'Descargar {count} videos'**
  String downloadVideos(int count);

  /// No description provided for @downloadEngine.
  ///
  /// In es, this message translates to:
  /// **'Motor de descargas (yt-dlp)'**
  String get downloadEngine;

  /// No description provided for @downloadEngineDescription.
  ///
  /// In es, this message translates to:
  /// **'Descarga videos, formatos y listas de reproducción desde cientos de sitios web.'**
  String get downloadEngineDescription;

  /// No description provided for @mediaToolsEngine.
  ///
  /// In es, this message translates to:
  /// **'Herramientas multimedia (FFmpeg)'**
  String get mediaToolsEngine;

  /// No description provided for @mediaToolsEngineDescription.
  ///
  /// In es, this message translates to:
  /// **'Combina video y audio en alta definición, convierte formatos, extrae audio e inspecciona streams.'**
  String get mediaToolsEngineDescription;

  /// No description provided for @webCompatibilityEngine.
  ///
  /// In es, this message translates to:
  /// **'Motor de compatibilidad web (Deno ≥ 2.3.0)'**
  String get webCompatibilityEngine;

  /// No description provided for @webCompatibilityEngineDescription.
  ///
  /// In es, this message translates to:
  /// **'Ejecuta JavaScript para resolver desafíos y firmas complejas de sitios web.'**
  String get webCompatibilityEngineDescription;

  /// No description provided for @additionalCapabilitiesRequired.
  ///
  /// In es, this message translates to:
  /// **'Capacidades adicionales requeridas'**
  String get additionalCapabilitiesRequired;

  /// No description provided for @capabilitiesRequiredDescription.
  ///
  /// In es, this message translates to:
  /// **'Para procesar esta calidad o formato se requiere instalar: {components}. Se descarga una sola vez.'**
  String capabilitiesRequiredDescription(String components);

  /// No description provided for @installingCapabilities.
  ///
  /// In es, this message translates to:
  /// **'Instalando paquetes de capacidad... {progress}%'**
  String installingCapabilities(String progress);

  /// No description provided for @installAndContinue.
  ///
  /// In es, this message translates to:
  /// **'Instalar y continuar'**
  String get installAndContinue;

  /// No description provided for @setupAirDownTitle.
  ///
  /// In es, this message translates to:
  /// **'Prepara AirDown'**
  String get setupAirDownTitle;

  /// No description provided for @setupAirDownDescription.
  ///
  /// In es, this message translates to:
  /// **'AirDown instalará los motores locales que necesita para descargar, combinar y procesar contenido. No tendrás que configurar nada manualmente.'**
  String get setupAirDownDescription;

  /// No description provided for @installRecommendedEngines.
  ///
  /// In es, this message translates to:
  /// **'Instalar motores recomendados'**
  String get installRecommendedEngines;

  /// No description provided for @installingRecommendedEngines.
  ///
  /// In es, this message translates to:
  /// **'Preparando motores…'**
  String get installingRecommendedEngines;

  /// No description provided for @chooseComponents.
  ///
  /// In es, this message translates to:
  /// **'Elegir componentes'**
  String get chooseComponents;

  /// No description provided for @notNow.
  ///
  /// In es, this message translates to:
  /// **'Ahora no'**
  String get notNow;

  /// No description provided for @installing.
  ///
  /// In es, this message translates to:
  /// **'Instalando'**
  String get installing;

  /// No description provided for @installingComponentProgress.
  ///
  /// In es, this message translates to:
  /// **'Instalando {component}… {progress}%'**
  String installingComponentProgress(String component, int progress);

  /// No description provided for @goToDownloads.
  ///
  /// In es, this message translates to:
  /// **'Ir a Descargas'**
  String get goToDownloads;

  /// No description provided for @openComponents.
  ///
  /// In es, this message translates to:
  /// **'Abrir Componentes'**
  String get openComponents;

  /// No description provided for @emptyFilterHint.
  ///
  /// In es, this message translates to:
  /// **'Cambia el filtro para ver otras descargas.'**
  String get emptyFilterHint;

  /// No description provided for @updateRequired.
  ///
  /// In es, this message translates to:
  /// **'Actualización requerida'**
  String get updateRequired;

  /// No description provided for @installed.
  ///
  /// In es, this message translates to:
  /// **'Instalado'**
  String get installed;

  /// No description provided for @notInstalled.
  ///
  /// In es, this message translates to:
  /// **'No instalado'**
  String get notInstalled;

  /// No description provided for @versionLabel.
  ///
  /// In es, this message translates to:
  /// **'Versión: {version}'**
  String versionLabel(String version);

  /// No description provided for @officialVersion.
  ///
  /// In es, this message translates to:
  /// **'Oficial: {version}'**
  String officialVersion(String version);

  /// No description provided for @channelLabel.
  ///
  /// In es, this message translates to:
  /// **'Canal: {channel}'**
  String channelLabel(String channel);

  /// No description provided for @releaseLabel.
  ///
  /// In es, this message translates to:
  /// **'Publicación: {release}'**
  String releaseLabel(String release);

  /// No description provided for @sizeLabel.
  ///
  /// In es, this message translates to:
  /// **'Tamaño: ~{size} MB'**
  String sizeLabel(int size);

  /// No description provided for @downloadingComponent.
  ///
  /// In es, this message translates to:
  /// **'Descargando y verificando componente... {progress}%'**
  String downloadingComponent(String progress);

  /// No description provided for @restorePrevious.
  ///
  /// In es, this message translates to:
  /// **'Restaurar anterior'**
  String get restorePrevious;

  /// No description provided for @updateEngine.
  ///
  /// In es, this message translates to:
  /// **'Actualizar motor'**
  String get updateEngine;

  /// No description provided for @updateToVersion.
  ///
  /// In es, this message translates to:
  /// **'Actualizar a {version}'**
  String updateToVersion(String version);

  /// No description provided for @reinstall.
  ///
  /// In es, this message translates to:
  /// **'Reinstalar'**
  String get reinstall;

  /// No description provided for @installComponent.
  ///
  /// In es, this message translates to:
  /// **'Instalar Componente'**
  String get installComponent;

  /// No description provided for @statusQueued.
  ///
  /// In es, this message translates to:
  /// **'En cola'**
  String get statusQueued;

  /// No description provided for @statusFetchingMetadata.
  ///
  /// In es, this message translates to:
  /// **'Obteniendo información'**
  String get statusFetchingMetadata;

  /// No description provided for @statusDownloading.
  ///
  /// In es, this message translates to:
  /// **'Descargando'**
  String get statusDownloading;

  /// No description provided for @statusProcessing.
  ///
  /// In es, this message translates to:
  /// **'Procesando multimedia'**
  String get statusProcessing;

  /// No description provided for @statusVerifying.
  ///
  /// In es, this message translates to:
  /// **'Verificando archivo'**
  String get statusVerifying;

  /// No description provided for @statusCompleted.
  ///
  /// In es, this message translates to:
  /// **'Completado'**
  String get statusCompleted;

  /// No description provided for @statusSkipped.
  ///
  /// In es, this message translates to:
  /// **'Omitido: ya descargado'**
  String get statusSkipped;

  /// No description provided for @statusFailed.
  ///
  /// In es, this message translates to:
  /// **'Error'**
  String get statusFailed;

  /// No description provided for @statusPaused.
  ///
  /// In es, this message translates to:
  /// **'Pausado'**
  String get statusPaused;

  /// No description provided for @statusCanceled.
  ///
  /// In es, this message translates to:
  /// **'Cancelado'**
  String get statusCanceled;

  /// No description provided for @pauseDownload.
  ///
  /// In es, this message translates to:
  /// **'Pausar descarga'**
  String get pauseDownload;

  /// No description provided for @resume.
  ///
  /// In es, this message translates to:
  /// **'Reanudar'**
  String get resume;

  /// No description provided for @retry.
  ///
  /// In es, this message translates to:
  /// **'Reintentar'**
  String get retry;

  /// No description provided for @delete.
  ///
  /// In es, this message translates to:
  /// **'Eliminar'**
  String get delete;

  /// No description provided for @openInTools.
  ///
  /// In es, this message translates to:
  /// **'Abrir en Herramientas (Remux, recorte, audio, GIF...)'**
  String get openInTools;

  /// No description provided for @openFolder.
  ///
  /// In es, this message translates to:
  /// **'Abrir en carpeta'**
  String get openFolder;

  /// No description provided for @removeFromList.
  ///
  /// In es, this message translates to:
  /// **'Eliminar de la lista'**
  String get removeFromList;

  /// No description provided for @errorLabel.
  ///
  /// In es, this message translates to:
  /// **'Error: {error}'**
  String errorLabel(String error);

  /// No description provided for @webLink.
  ///
  /// In es, this message translates to:
  /// **'Enlace web'**
  String get webLink;

  /// No description provided for @pasteClipboard.
  ///
  /// In es, this message translates to:
  /// **'Pegar desde el portapapeles'**
  String get pasteClipboard;

  /// No description provided for @paste.
  ///
  /// In es, this message translates to:
  /// **'Pegar'**
  String get paste;

  /// No description provided for @urlHint.
  ///
  /// In es, this message translates to:
  /// **'Pega un enlace de video o playlist aquí...'**
  String get urlHint;

  /// No description provided for @singleVideoTooltip.
  ///
  /// In es, this message translates to:
  /// **'Descarga instantáneamente sólo este video sin procesar toda la playlist'**
  String get singleVideoTooltip;

  /// No description provided for @onlyThisVideo.
  ///
  /// In es, this message translates to:
  /// **'Solo este video'**
  String get onlyThisVideo;

  /// No description provided for @playlistTooltip.
  ///
  /// In es, this message translates to:
  /// **'Inspeccionar todos los videos de la playlist'**
  String get playlistTooltip;

  /// No description provided for @playlist.
  ///
  /// In es, this message translates to:
  /// **'Playlist'**
  String get playlist;

  /// No description provided for @inspect.
  ///
  /// In es, this message translates to:
  /// **'Inspeccionar'**
  String get inspect;

  /// No description provided for @mixedPlaylistDetected.
  ///
  /// In es, this message translates to:
  /// **'Se detectó un video dentro de una playlist. Puedes procesar «Sólo este video» inmediatamente o inspeccionar la playlist completa.'**
  String get mixedPlaylistDetected;

  /// No description provided for @playlistUrlDescription.
  ///
  /// In es, this message translates to:
  /// **'Esta URL es una playlist ({count} elementos). Puedes descargar el video actual o procesar la lista completa.'**
  String playlistUrlDescription(int count);

  /// No description provided for @viewList.
  ///
  /// In es, this message translates to:
  /// **'Ver lista'**
  String get viewList;

  /// No description provided for @combinedVideoAudio.
  ///
  /// In es, this message translates to:
  /// **'Video y audio combinado'**
  String get combinedVideoAudio;

  /// No description provided for @audioOnly.
  ///
  /// In es, this message translates to:
  /// **'Sólo audio'**
  String get audioOnly;

  /// No description provided for @advancedOptions.
  ///
  /// In es, this message translates to:
  /// **'Opciones Avanzadas (Multiaudio, Filtros, Subtítulos)'**
  String get advancedOptions;

  /// No description provided for @allAudioTracks.
  ///
  /// In es, this message translates to:
  /// **'Descargar todas las pistas de audio disponibles (MKV multiaudio maestro)'**
  String get allAudioTracks;

  /// No description provided for @preferredAudioLanguage.
  ///
  /// In es, this message translates to:
  /// **'Idioma de audio preferido:'**
  String get preferredAudioLanguage;

  /// No description provided for @defaultMain.
  ///
  /// In es, this message translates to:
  /// **'Predeterminado / Principal'**
  String get defaultMain;

  /// No description provided for @downloadEmbedSubtitles.
  ///
  /// In es, this message translates to:
  /// **'Descargar e Incrustar Subtítulos'**
  String get downloadEmbedSubtitles;

  /// No description provided for @spanishEnglish.
  ///
  /// In es, this message translates to:
  /// **'Español + Inglés'**
  String get spanishEnglish;

  /// No description provided for @spanishOnly.
  ///
  /// In es, this message translates to:
  /// **'Sólo español'**
  String get spanishOnly;

  /// No description provided for @englishOnly.
  ///
  /// In es, this message translates to:
  /// **'Sólo inglés'**
  String get englishOnly;

  /// No description provided for @allLanguages.
  ///
  /// In es, this message translates to:
  /// **'Todos los idiomas'**
  String get allLanguages;

  /// No description provided for @softSubtitles.
  ///
  /// In es, this message translates to:
  /// **'Incrustados (subtítulos opcionales)'**
  String get softSubtitles;

  /// No description provided for @hardSubtitles.
  ///
  /// In es, this message translates to:
  /// **'Quemados en el video'**
  String get hardSubtitles;

  /// No description provided for @skipSponsors.
  ///
  /// In es, this message translates to:
  /// **'Omitir Patrocinadores e Intros (SponsorBlock)'**
  String get skipSponsors;

  /// No description provided for @splitChapters.
  ///
  /// In es, this message translates to:
  /// **'Dividir automáticamente por Capítulos (--split-chapters)'**
  String get splitChapters;

  /// No description provided for @trimTimeRange.
  ///
  /// In es, this message translates to:
  /// **'Recortar fragmento de tiempo'**
  String get trimTimeRange;

  /// No description provided for @to.
  ///
  /// In es, this message translates to:
  /// **'a'**
  String get to;

  /// No description provided for @videoRange.
  ///
  /// In es, this message translates to:
  /// **'Rango de videos (-I):'**
  String get videoRange;

  /// No description provided for @excludeLive.
  ///
  /// In es, this message translates to:
  /// **'Excluir directos'**
  String get excludeLive;

  /// No description provided for @turboAcceleration.
  ///
  /// In es, this message translates to:
  /// **'Aceleración turbo (hilos de descarga):'**
  String get turboAcceleration;

  /// No description provided for @customTracks.
  ///
  /// In es, this message translates to:
  /// **'Personalizar pistas específicas de audio y video (-f)'**
  String get customTracks;

  /// No description provided for @downloadThisVideo.
  ///
  /// In es, this message translates to:
  /// **'Descargar este video'**
  String get downloadThisVideo;

  /// No description provided for @downloadNow.
  ///
  /// In es, this message translates to:
  /// **'Descargar Ahora'**
  String get downloadNow;

  /// No description provided for @multimedia.
  ///
  /// In es, this message translates to:
  /// **'Multimedia'**
  String get multimedia;

  /// No description provided for @instantRemux.
  ///
  /// In es, this message translates to:
  /// **'Remux Instantáneo'**
  String get instantRemux;

  /// No description provided for @instantRemuxDescription.
  ///
  /// In es, this message translates to:
  /// **'Cambia el contenedor sin recodificar ni perder calidad.'**
  String get instantRemuxDescription;

  /// No description provided for @trimVideoAudio.
  ///
  /// In es, this message translates to:
  /// **'Recortar video / audio'**
  String get trimVideoAudio;

  /// No description provided for @trimVideoAudioDescription.
  ///
  /// In es, this message translates to:
  /// **'Corta por marcas de tiempo en modo rápido o frame-perfect.'**
  String get trimVideoAudioDescription;

  /// No description provided for @verticalConverter.
  ///
  /// In es, this message translates to:
  /// **'Convertidor 9:16 para Shorts / Reels'**
  String get verticalConverter;

  /// No description provided for @verticalConverterDescription.
  ///
  /// In es, this message translates to:
  /// **'Adapta videos horizontales a formato vertical con fondo desenfocado o recorte.'**
  String get verticalConverterDescription;

  /// No description provided for @extractAudioTrack.
  ///
  /// In es, this message translates to:
  /// **'Extraer Pista de Audio'**
  String get extractAudioTrack;

  /// No description provided for @extractAudioDescription.
  ///
  /// In es, this message translates to:
  /// **'Extrae el audio y guárdalo en MP3 320 kbps, AAC o mediante copia directa.'**
  String get extractAudioDescription;

  /// No description provided for @normalizeAudio.
  ///
  /// In es, this message translates to:
  /// **'Normalizar Audio (EBU R128)'**
  String get normalizeAudio;

  /// No description provided for @normalizeAudioDescription.
  ///
  /// In es, this message translates to:
  /// **'Nivela la sonoridad al estándar broadcast para evitar picos y volumen bajo.'**
  String get normalizeAudioDescription;

  /// No description provided for @silenceDetector.
  ///
  /// In es, this message translates to:
  /// **'Detector y eliminador de silencios'**
  String get silenceDetector;

  /// No description provided for @silenceDetectorDescription.
  ///
  /// In es, this message translates to:
  /// **'Analiza y elimina pausas en grabaciones y podcasts.'**
  String get silenceDetectorDescription;

  /// No description provided for @createOptimizedGif.
  ///
  /// In es, this message translates to:
  /// **'Crear GIF Optimizado'**
  String get createOptimizedGif;

  /// No description provided for @createGifDescription.
  ///
  /// In es, this message translates to:
  /// **'Genera una animación fluida mediante una paleta de color optimizada.'**
  String get createGifDescription;

  /// No description provided for @verifyFileIntegrity.
  ///
  /// In es, this message translates to:
  /// **'Verificar integridad del archivo'**
  String get verifyFileIntegrity;

  /// No description provided for @verifyFileIntegrityDescription.
  ///
  /// In es, this message translates to:
  /// **'Decodifica el archivo para detectar corrupción o fotogramas dañados.'**
  String get verifyFileIntegrityDescription;

  /// No description provided for @contactSheet.
  ///
  /// In es, this message translates to:
  /// **'Hoja de miniaturas (Storyboard)'**
  String get contactSheet;

  /// No description provided for @contactSheetDescription.
  ///
  /// In es, this message translates to:
  /// **'Genera una cuadrícula de fotogramas para resumir el contenido.'**
  String get contactSheetDescription;

  /// No description provided for @multimediaTool.
  ///
  /// In es, this message translates to:
  /// **'Herramienta multimedia'**
  String get multimediaTool;

  /// No description provided for @multimediaToolDescription.
  ///
  /// In es, this message translates to:
  /// **'Procesa y optimiza archivos multimedia localmente con FFmpeg.'**
  String get multimediaToolDescription;

  /// No description provided for @operationCompleted.
  ///
  /// In es, this message translates to:
  /// **'Operación completada correctamente: {file}'**
  String operationCompleted(String file);

  /// No description provided for @processingWithFfmpeg.
  ///
  /// In es, this message translates to:
  /// **'Procesando archivo localmente con FFmpeg...'**
  String get processingWithFfmpeg;

  /// No description provided for @dragMediaFile.
  ///
  /// In es, this message translates to:
  /// **'Arrastra un archivo multimedia aquí o pega su ruta'**
  String get dragMediaFile;

  /// No description provided for @supportedMediaFormats.
  ///
  /// In es, this message translates to:
  /// **'Compatible con MP4, MKV, WebM, MOV, AVI, MP3, M4A, FLAC, WAV, GIF y más.'**
  String get supportedMediaFormats;

  /// No description provided for @analyzeFile.
  ///
  /// In es, this message translates to:
  /// **'Analizar Archivo'**
  String get analyzeFile;

  /// No description provided for @remux.
  ///
  /// In es, this message translates to:
  /// **'Remux'**
  String get remux;

  /// No description provided for @trim.
  ///
  /// In es, this message translates to:
  /// **'Recortar'**
  String get trim;

  /// No description provided for @extractAudio.
  ///
  /// In es, this message translates to:
  /// **'Extraer audio'**
  String get extractAudio;

  /// No description provided for @normalize.
  ///
  /// In es, this message translates to:
  /// **'Normalizar'**
  String get normalize;

  /// No description provided for @silences.
  ///
  /// In es, this message translates to:
  /// **'Silencios'**
  String get silences;

  /// No description provided for @createGif.
  ///
  /// In es, this message translates to:
  /// **'Crear GIF'**
  String get createGif;

  /// No description provided for @verify.
  ///
  /// In es, this message translates to:
  /// **'Verificar'**
  String get verify;

  /// No description provided for @quickAccess.
  ///
  /// In es, this message translates to:
  /// **'Acceso rápido'**
  String get quickAccess;

  /// No description provided for @clickToolHint.
  ///
  /// In es, this message translates to:
  /// **'Haz clic en cualquier herramienta para iniciar o ver detalles'**
  String get clickToolHint;

  /// No description provided for @categoryAll.
  ///
  /// In es, this message translates to:
  /// **'Todos'**
  String get categoryAll;

  /// No description provided for @categoryVideo.
  ///
  /// In es, this message translates to:
  /// **'Video'**
  String get categoryVideo;

  /// No description provided for @categoryAudio.
  ///
  /// In es, this message translates to:
  /// **'Audio'**
  String get categoryAudio;

  /// No description provided for @categoryMetadata.
  ///
  /// In es, this message translates to:
  /// **'Metadatos'**
  String get categoryMetadata;

  /// No description provided for @availableTools.
  ///
  /// In es, this message translates to:
  /// **'Todas las herramientas'**
  String get availableTools;

  /// No description provided for @duration.
  ///
  /// In es, this message translates to:
  /// **'Duración'**
  String get duration;

  /// No description provided for @resolution.
  ///
  /// In es, this message translates to:
  /// **'Resolución'**
  String get resolution;

  /// No description provided for @videoCodec.
  ///
  /// In es, this message translates to:
  /// **'Códec de video'**
  String get videoCodec;

  /// No description provided for @audioCodec.
  ///
  /// In es, this message translates to:
  /// **'Códec de audio'**
  String get audioCodec;

  /// No description provided for @subtitles.
  ///
  /// In es, this message translates to:
  /// **'Subtítulos'**
  String get subtitles;

  /// No description provided for @targetFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de destino:'**
  String get targetFormat;

  /// No description provided for @trimFile.
  ///
  /// In es, this message translates to:
  /// **'Recortar archivo'**
  String get trimFile;

  /// No description provided for @preciseMode.
  ///
  /// In es, this message translates to:
  /// **'Modo preciso (frame-perfect)'**
  String get preciseMode;

  /// No description provided for @fastMode.
  ///
  /// In es, this message translates to:
  /// **'Rápido (-c copy, por keyframes)'**
  String get fastMode;

  /// No description provided for @adaptationStyle.
  ///
  /// In es, this message translates to:
  /// **'Estilo de adaptación:'**
  String get adaptationStyle;

  /// No description provided for @verifyIntegrity.
  ///
  /// In es, this message translates to:
  /// **'Verificar integridad'**
  String get verifyIntegrity;

  /// No description provided for @integrityExplanation.
  ///
  /// In es, this message translates to:
  /// **'FFmpeg realizará una decodificación completa para comprobar que no existan fotogramas dañados ni corrupción del bitstream.'**
  String get integrityExplanation;

  /// No description provided for @originalNotModified.
  ///
  /// In es, this message translates to:
  /// **'El archivo original no se modificará.'**
  String get originalNotModified;

  /// No description provided for @gridLayout.
  ///
  /// In es, this message translates to:
  /// **'Disposición de cuadrícula:'**
  String get gridLayout;

  /// No description provided for @generateImage.
  ///
  /// In es, this message translates to:
  /// **'Generar imagen'**
  String get generateImage;

  /// No description provided for @durationSeconds.
  ///
  /// In es, this message translates to:
  /// **'Duración (seg):'**
  String get durationSeconds;

  /// No description provided for @generateGif.
  ///
  /// In es, this message translates to:
  /// **'Generar GIF'**
  String get generateGif;

  /// No description provided for @normalizeExplanation.
  ///
  /// In es, this message translates to:
  /// **'Aplica el filtro loudnorm estándar para equilibrar la sonoridad sin distorsión.'**
  String get normalizeExplanation;

  /// No description provided for @videoStreamPreserved.
  ///
  /// In es, this message translates to:
  /// **'El stream de video se mantendrá intacto (-c:v copy).'**
  String get videoStreamPreserved;

  /// No description provided for @startNormalization.
  ///
  /// In es, this message translates to:
  /// **'Iniciar normalización'**
  String get startNormalization;

  /// No description provided for @audioFormat.
  ///
  /// In es, this message translates to:
  /// **'Formato de audio:'**
  String get audioFormat;

  /// No description provided for @originalWithoutReencoding.
  ///
  /// In es, this message translates to:
  /// **'Original directo sin recodificar'**
  String get originalWithoutReencoding;

  /// No description provided for @nonDestructiveAnalysis.
  ///
  /// In es, this message translates to:
  /// **'Paso 1: análisis no destructivo'**
  String get nonDestructiveAnalysis;

  /// No description provided for @silenceAnalysisDescription.
  ///
  /// In es, this message translates to:
  /// **'Analiza el archivo con silencedetect para calcular cuánto silencio se puede eliminar.'**
  String get silenceAnalysisDescription;

  /// No description provided for @analysisCompleted.
  ///
  /// In es, this message translates to:
  /// **'Análisis completado'**
  String get analysisCompleted;

  /// No description provided for @removeSilences.
  ///
  /// In es, this message translates to:
  /// **'Eliminar silencios'**
  String get removeSilences;

  /// No description provided for @container.
  ///
  /// In es, this message translates to:
  /// **'Contenedor'**
  String get container;

  /// No description provided for @audioTracks.
  ///
  /// In es, this message translates to:
  /// **'Pistas de audio'**
  String get audioTracks;

  /// No description provided for @trackCount.
  ///
  /// In es, this message translates to:
  /// **'{count} pistas'**
  String trackCount(int count);

  /// No description provided for @fileRecommendations.
  ///
  /// In es, this message translates to:
  /// **'Recomendaciones para este archivo'**
  String get fileRecommendations;

  /// No description provided for @recommendRemuxTitle.
  ///
  /// In es, this message translates to:
  /// **'Convertir a MP4 sin recodificar'**
  String get recommendRemuxTitle;

  /// No description provided for @recommendRemuxDescription.
  ///
  /// In es, this message translates to:
  /// **'Los códecs detectados son compatibles con MP4; cambia el contenedor sin recodificar ni perder calidad.'**
  String get recommendRemuxDescription;

  /// No description provided for @recommendRemuxBadge.
  ///
  /// In es, this message translates to:
  /// **'Compatible · Sin pérdida'**
  String get recommendRemuxBadge;

  /// No description provided for @recommendRemuxAction.
  ///
  /// In es, this message translates to:
  /// **'Remux a MP4'**
  String get recommendRemuxAction;

  /// No description provided for @recommendMultipleAudioTitle.
  ///
  /// In es, this message translates to:
  /// **'Múltiples pistas de audio detectadas'**
  String get recommendMultipleAudioTitle;

  /// No description provided for @recommendMultipleAudioDescription.
  ///
  /// In es, this message translates to:
  /// **'Se detectaron {count} pistas. Puedes extraer una pista de audio independiente.'**
  String recommendMultipleAudioDescription(int count);

  /// No description provided for @recommendMultipleAudioBadge.
  ///
  /// In es, this message translates to:
  /// **'{count} Pistas de Audio'**
  String recommendMultipleAudioBadge(int count);

  /// No description provided for @recommendExtractAudioTitle.
  ///
  /// In es, this message translates to:
  /// **'Extraer pista de audio'**
  String get recommendExtractAudioTitle;

  /// No description provided for @recommendExtractAudioDescription.
  ///
  /// In es, this message translates to:
  /// **'Guarda el audio en MP3 320 kbps o AAC de alta fidelidad sin procesar video.'**
  String get recommendExtractAudioDescription;

  /// No description provided for @recommendExtractAudioBadge.
  ///
  /// In es, this message translates to:
  /// **'Audio Puro'**
  String get recommendExtractAudioBadge;

  /// No description provided for @recommendExtractAudioAction.
  ///
  /// In es, this message translates to:
  /// **'Extraer Audio'**
  String get recommendExtractAudioAction;

  /// No description provided for @recommendNormalizeTitle.
  ///
  /// In es, this message translates to:
  /// **'Nivelar volumen del audio'**
  String get recommendNormalizeTitle;

  /// No description provided for @recommendNormalizeDescription.
  ///
  /// In es, this message translates to:
  /// **'Ajusta la sonoridad del audio con loudnorm preservando el video original.'**
  String get recommendNormalizeDescription;

  /// No description provided for @recommendNormalizeAudioOnlyTitle.
  ///
  /// In es, this message translates to:
  /// **'Normalizar volumen del audio'**
  String get recommendNormalizeAudioOnlyTitle;

  /// No description provided for @recommendNormalizeAudioOnlyDescription.
  ///
  /// In es, this message translates to:
  /// **'Normaliza a -14 LUFS para reproducción consistente en plataformas online y limita los picos a -1.5 dBTP.'**
  String get recommendNormalizeAudioOnlyDescription;

  /// No description provided for @recommendNormalizeBadge.
  ///
  /// In es, this message translates to:
  /// **'Loudnorm · -14 LUFS'**
  String get recommendNormalizeBadge;

  /// No description provided for @recommendNormalizeAction.
  ///
  /// In es, this message translates to:
  /// **'Normalizar'**
  String get recommendNormalizeAction;

  /// No description provided for @recommendGifTitle.
  ///
  /// In es, this message translates to:
  /// **'Crear GIF / WebP animado'**
  String get recommendGifTitle;

  /// No description provided for @recommendGifDescription.
  ///
  /// In es, this message translates to:
  /// **'Convierte un fragmento en GIF de alta fidelidad con paleta optimizada.'**
  String get recommendGifDescription;

  /// No description provided for @recommendGifBadge.
  ///
  /// In es, this message translates to:
  /// **'Palettegen'**
  String get recommendGifBadge;

  /// No description provided for @recommendGifAction.
  ///
  /// In es, this message translates to:
  /// **'Crear GIF'**
  String get recommendGifAction;

  /// No description provided for @recommendVerticalTitle.
  ///
  /// In es, this message translates to:
  /// **'Adaptar a formato vertical (9:16)'**
  String get recommendVerticalTitle;

  /// No description provided for @recommendVerticalDescription.
  ///
  /// In es, this message translates to:
  /// **'Convierte este video horizontal a 9:16 para TikTok, Reels o Shorts con fondo borroso.'**
  String get recommendVerticalDescription;

  /// No description provided for @recommendVerticalBadge.
  ///
  /// In es, this message translates to:
  /// **'Shorts y TikTok'**
  String get recommendVerticalBadge;

  /// No description provided for @recommendVerticalAction.
  ///
  /// In es, this message translates to:
  /// **'Convertir a 9:16'**
  String get recommendVerticalAction;

  /// No description provided for @recommendTrimTitle.
  ///
  /// In es, this message translates to:
  /// **'Recortar fragmento específico'**
  String get recommendTrimTitle;

  /// No description provided for @recommendTrimDescription.
  ///
  /// In es, this message translates to:
  /// **'Corta por marcas de tiempo con modo rápido sin pérdida o frame-perfect.'**
  String get recommendTrimDescription;

  /// No description provided for @recommendTrimBadge.
  ///
  /// In es, this message translates to:
  /// **'Recorte'**
  String get recommendTrimBadge;

  /// No description provided for @recommendTrimAction.
  ///
  /// In es, this message translates to:
  /// **'Recortar'**
  String get recommendTrimAction;

  /// No description provided for @preset4kBest.
  ///
  /// In es, this message translates to:
  /// **'4K máxima calidad'**
  String get preset4kBest;

  /// No description provided for @preset1440pBest.
  ///
  /// In es, this message translates to:
  /// **'2K (1440p) máxima calidad'**
  String get preset1440pBest;

  /// No description provided for @preset1080p.
  ///
  /// In es, this message translates to:
  /// **'1080p Full HD (MP4)'**
  String get preset1080p;

  /// No description provided for @preset720p.
  ///
  /// In es, this message translates to:
  /// **'720p HD (MP4)'**
  String get preset720p;

  /// No description provided for @preset480p.
  ///
  /// In es, this message translates to:
  /// **'480p ligero (MP4)'**
  String get preset480p;

  /// No description provided for @presetMp3.
  ///
  /// In es, this message translates to:
  /// **'Audio MP3 (320 kbps)'**
  String get presetMp3;

  /// No description provided for @presetM4a.
  ///
  /// In es, this message translates to:
  /// **'Audio M4A (AAC alta calidad)'**
  String get presetM4a;

  /// No description provided for @presetOpus.
  ///
  /// In es, this message translates to:
  /// **'Audio Opus (voz / calidad pura)'**
  String get presetOpus;

  /// No description provided for @presetOriginalAudio.
  ///
  /// In es, this message translates to:
  /// **'Audio original sin conversión'**
  String get presetOriginalAudio;

  /// No description provided for @recipeStandardVideo.
  ///
  /// In es, this message translates to:
  /// **'Video estándar (1080p MP4)'**
  String get recipeStandardVideo;

  /// No description provided for @recipeMp3Artwork.
  ///
  /// In es, this message translates to:
  /// **'Música MP3 con carátula'**
  String get recipeMp3Artwork;

  /// No description provided for @recipeMaximumQuality.
  ///
  /// In es, this message translates to:
  /// **'Máxima calidad (4K)'**
  String get recipeMaximumQuality;

  /// No description provided for @selectMediaFile.
  ///
  /// In es, this message translates to:
  /// **'Selecciona un archivo multimedia para usar esta herramienta'**
  String get selectMediaFile;

  /// No description provided for @localFilePath.
  ///
  /// In es, this message translates to:
  /// **'Ruta del archivo local:'**
  String get localFilePath;

  /// No description provided for @localFilePathExample.
  ///
  /// In es, this message translates to:
  /// **'C:\\Videos\\archivo.mp4...'**
  String get localFilePathExample;

  /// No description provided for @loadAndOpen.
  ///
  /// In es, this message translates to:
  /// **'Cargar y abrir'**
  String get loadAndOpen;

  /// No description provided for @localProcessingPrivacy.
  ///
  /// In es, this message translates to:
  /// **'Procesa y optimiza tus archivos localmente. Nada se sube a Internet.'**
  String get localProcessingPrivacy;

  /// No description provided for @changeFile.
  ///
  /// In es, this message translates to:
  /// **'Cambiar Archivo'**
  String get changeFile;

  /// No description provided for @pastePath.
  ///
  /// In es, this message translates to:
  /// **'Pegar ruta desde el portapapeles'**
  String get pastePath;

  /// No description provided for @browse.
  ///
  /// In es, this message translates to:
  /// **'Examinar'**
  String get browse;

  /// No description provided for @remuxDialogDescription.
  ///
  /// In es, this message translates to:
  /// **'Cambia el contenedor del archivo sin recodificar ni perder calidad.'**
  String get remuxDialogDescription;

  /// No description provided for @startRemux.
  ///
  /// In es, this message translates to:
  /// **'Iniciar Remux'**
  String get startRemux;

  /// No description provided for @trimIntervalDescription.
  ///
  /// In es, this message translates to:
  /// **'Establece el intervalo de tiempo para extraer sólo la parte deseada.'**
  String get trimIntervalDescription;

  /// No description provided for @startTime.
  ///
  /// In es, this message translates to:
  /// **'Tiempo de inicio:'**
  String get startTime;

  /// No description provided for @endTime.
  ///
  /// In es, this message translates to:
  /// **'Tiempo final:'**
  String get endTime;

  /// No description provided for @highQualityH264.
  ///
  /// In es, this message translates to:
  /// **'Recodifica con H.264 de alta calidad'**
  String get highQualityH264;

  /// No description provided for @startTrim.
  ///
  /// In es, this message translates to:
  /// **'Iniciar recorte'**
  String get startTrim;

  /// No description provided for @verticalDialogDescription.
  ///
  /// In es, this message translates to:
  /// **'Reencuadra el video horizontal a formato vertical 1080x1920 para redes sociales.'**
  String get verticalDialogDescription;

  /// No description provided for @blurBackground.
  ///
  /// In es, this message translates to:
  /// **'Fondo ampliado y desenfocado (Recomendado)'**
  String get blurBackground;

  /// No description provided for @centerCrop.
  ///
  /// In es, this message translates to:
  /// **'Recorte central 9:16'**
  String get centerCrop;

  /// No description provided for @blackBars.
  ///
  /// In es, this message translates to:
  /// **'Ajustar con bandas negras'**
  String get blackBars;

  /// No description provided for @convertVertical.
  ///
  /// In es, this message translates to:
  /// **'Convertir a 9:16'**
  String get convertVertical;

  /// No description provided for @scanFile.
  ///
  /// In es, this message translates to:
  /// **'Escanear archivo'**
  String get scanFile;

  /// No description provided for @frameGrid.
  ///
  /// In es, this message translates to:
  /// **'{columns} × {rows} ({frames} fotogramas)'**
  String frameGrid(int columns, int rows, int frames);

  /// No description provided for @gifDialogDescription.
  ///
  /// In es, this message translates to:
  /// **'Genera un GIF animado en dos pasadas con una paleta de color optimizada.'**
  String get gifDialogDescription;

  /// No description provided for @silenceDialogDescription.
  ///
  /// In es, this message translates to:
  /// **'Detecta pausas en grabaciones de voz para condensar el contenido y ahorrar tiempo.'**
  String get silenceDialogDescription;

  /// No description provided for @scanSilences.
  ///
  /// In es, this message translates to:
  /// **'Escanear silencios'**
  String get scanSilences;

  /// No description provided for @detectedPauses.
  ///
  /// In es, this message translates to:
  /// **'Pausas detectadas: {count}'**
  String detectedPauses(int count);

  /// No description provided for @removableTime.
  ///
  /// In es, this message translates to:
  /// **'Tiempo total eliminable: {time}'**
  String removableTime(String time);

  /// No description provided for @disabled.
  ///
  /// In es, this message translates to:
  /// **'Desactivado'**
  String get disabled;

  /// No description provided for @close.
  ///
  /// In es, this message translates to:
  /// **'Cerrar'**
  String get close;

  /// No description provided for @minimize.
  ///
  /// In es, this message translates to:
  /// **'Minimizar'**
  String get minimize;

  /// No description provided for @maximize.
  ///
  /// In es, this message translates to:
  /// **'Maximizar'**
  String get maximize;

  /// No description provided for @restore.
  ///
  /// In es, this message translates to:
  /// **'Restaurar'**
  String get restore;

  /// No description provided for @resultReady.
  ///
  /// In es, this message translates to:
  /// **'Archivo listo'**
  String get resultReady;

  /// No description provided for @openFile.
  ///
  /// In es, this message translates to:
  /// **'Abrir archivo'**
  String get openFile;

  /// No description provided for @operationRemux.
  ///
  /// In es, this message translates to:
  /// **'Cambiando el contenedor sin perder calidad...'**
  String get operationRemux;

  /// No description provided for @operationGif.
  ///
  /// In es, this message translates to:
  /// **'Generando GIF optimizado...'**
  String get operationGif;

  /// No description provided for @operationNormalizeAudio.
  ///
  /// In es, this message translates to:
  /// **'Normalizando volumen a -14 LUFS...'**
  String get operationNormalizeAudio;

  /// No description provided for @operationExtractAudio.
  ///
  /// In es, this message translates to:
  /// **'Extrayendo la pista de audio...'**
  String get operationExtractAudio;

  /// No description provided for @operationFastTrim.
  ///
  /// In es, this message translates to:
  /// **'Recortando rápidamente sin recodificar...'**
  String get operationFastTrim;

  /// No description provided for @operationExactTrim.
  ///
  /// In es, this message translates to:
  /// **'Recortando con precisión fotograma a fotograma...'**
  String get operationExactTrim;

  /// No description provided for @operationVertical.
  ///
  /// In es, this message translates to:
  /// **'Convirtiendo a formato vertical 9:16...'**
  String get operationVertical;

  /// No description provided for @operationVerify.
  ///
  /// In es, this message translates to:
  /// **'Verificando la integridad del archivo...'**
  String get operationVerify;

  /// No description provided for @operationContactSheet.
  ///
  /// In es, this message translates to:
  /// **'Generando la hoja de contactos...'**
  String get operationContactSheet;

  /// No description provided for @operationDetectSilences.
  ///
  /// In es, this message translates to:
  /// **'Analizando intervalos de silencio...'**
  String get operationDetectSilences;

  /// No description provided for @operationRemoveSilences.
  ///
  /// In es, this message translates to:
  /// **'Eliminando silencios del archivo...'**
  String get operationRemoveSilences;

  /// No description provided for @settingsSaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar la configuración. Revisa los permisos de la carpeta de datos e inténtalo de nuevo.'**
  String get settingsSaveError;

  /// No description provided for @historySaveError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo guardar el historial de descargas. La cola actual sigue funcionando, pero podría no recuperarse al reiniciar.'**
  String get historySaveError;

  /// No description provided for @localPathHint.
  ///
  /// In es, this message translates to:
  /// **'Pega la ruta de un archivo local (ej. C:\\\\Videos\\\\stream.mkv)...'**
  String get localPathHint;

  /// No description provided for @producedFileCount.
  ///
  /// In es, this message translates to:
  /// **'{count, plural, one {1 archivo generado} other {{count} archivos generados}}'**
  String producedFileCount(int count);

  /// No description provided for @errorOutdatedExtractor.
  ///
  /// In es, this message translates to:
  /// **'El motor de compatibilidad necesita actualizarse. AirDown lo intentará automáticamente.'**
  String get errorOutdatedExtractor;

  /// No description provided for @errorPrivateVideo.
  ///
  /// In es, this message translates to:
  /// **'Este video es privado o requiere permisos especiales.'**
  String get errorPrivateVideo;

  /// No description provided for @errorUnavailableVideo.
  ///
  /// In es, this message translates to:
  /// **'El contenido ya no está disponible.'**
  String get errorUnavailableVideo;

  /// No description provided for @errorGeoBlocked.
  ///
  /// In es, this message translates to:
  /// **'Este contenido está bloqueado en tu región.'**
  String get errorGeoBlocked;

  /// No description provided for @errorLoginRequired.
  ///
  /// In es, this message translates to:
  /// **'El contenido requiere iniciar sesión o verificar la edad.'**
  String get errorLoginRequired;

  /// No description provided for @errorNetwork.
  ///
  /// In es, this message translates to:
  /// **'Ocurrió un problema de conexión a internet.'**
  String get errorNetwork;

  /// No description provided for @errorUnsupportedUrl.
  ///
  /// In es, this message translates to:
  /// **'El enlace no es compatible o no es válido.'**
  String get errorUnsupportedUrl;

  /// No description provided for @errorUnknownDownload.
  ///
  /// In es, this message translates to:
  /// **'La descarga no pudo completarse.'**
  String get errorUnknownDownload;

  /// No description provided for @errorDownloadInterrupted.
  ///
  /// In es, this message translates to:
  /// **'La comunicación con el motor de descargas terminó inesperadamente. Puedes reintentar la descarga.'**
  String get errorDownloadInterrupted;

  /// No description provided for @errorOutputMissing.
  ///
  /// In es, this message translates to:
  /// **'El motor terminó sin producir el archivo esperado.'**
  String get errorOutputMissing;

  /// No description provided for @errorSubtitleBurnFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron integrar los subtítulos en el video.'**
  String get errorSubtitleBurnFailed;

  /// No description provided for @errorVerificationFailed.
  ///
  /// In es, this message translates to:
  /// **'El archivo producido no superó la verificación de integridad.'**
  String get errorVerificationFailed;

  /// No description provided for @errorExtractorRepairFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo actualizar el motor de descargas.'**
  String get errorExtractorRepairFailed;

  /// No description provided for @repairingExtractor.
  ///
  /// In es, this message translates to:
  /// **'Actualizando el motor y reintentando automáticamente...'**
  String get repairingExtractor;

  /// No description provided for @invalidTimestamp.
  ///
  /// In es, this message translates to:
  /// **'Usa un tiempo válido, por ejemplo 00:30 o 01:02:15.'**
  String get invalidTimestamp;

  /// No description provided for @endMustFollowStart.
  ///
  /// In es, this message translates to:
  /// **'El tiempo final debe ser posterior al tiempo inicial.'**
  String get endMustFollowStart;

  /// No description provided for @invalidPositiveDuration.
  ///
  /// In es, this message translates to:
  /// **'La duración debe ser un número mayor que cero.'**
  String get invalidPositiveDuration;

  /// No description provided for @invalidPlaylistRange.
  ///
  /// In es, this message translates to:
  /// **'Usa un rango válido, por ejemplo 1:20.'**
  String get invalidPlaylistRange;

  /// No description provided for @filePathRequired.
  ///
  /// In es, this message translates to:
  /// **'Selecciona o pega la ruta de un archivo.'**
  String get filePathRequired;

  /// No description provided for @fileDoesNotExist.
  ///
  /// In es, this message translates to:
  /// **'El archivo seleccionado ya no existe.'**
  String get fileDoesNotExist;

  /// No description provided for @cancelAnalysis.
  ///
  /// In es, this message translates to:
  /// **'Cancelar análisis'**
  String get cancelAnalysis;

  /// No description provided for @analysisCancelled.
  ///
  /// In es, this message translates to:
  /// **'Análisis cancelado.'**
  String get analysisCancelled;

  /// No description provided for @toolErrorAnalyze.
  ///
  /// In es, this message translates to:
  /// **'No se pudo analizar el archivo.'**
  String get toolErrorAnalyze;

  /// No description provided for @toolErrorProcess.
  ///
  /// In es, this message translates to:
  /// **'La operación multimedia no pudo completarse.'**
  String get toolErrorProcess;

  /// No description provided for @componentInstallError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo instalar el componente.'**
  String get componentInstallError;

  /// No description provided for @componentUpdateError.
  ///
  /// In es, this message translates to:
  /// **'No se pudieron consultar algunas actualizaciones.'**
  String get componentUpdateError;

  /// No description provided for @componentRollbackError.
  ///
  /// In es, this message translates to:
  /// **'No se pudo restaurar la versión anterior.'**
  String get componentRollbackError;

  /// No description provided for @inspectionFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo inspeccionar el enlace.'**
  String get inspectionFailed;

  /// No description provided for @inspectionEngineInstallFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo instalar el motor necesario para inspeccionar el enlace.'**
  String get inspectionEngineInstallFailed;

  /// No description provided for @openFileFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir el archivo. Es posible que haya sido movido o eliminado.'**
  String get openFileFailed;

  /// No description provided for @openFolderFailed.
  ///
  /// In es, this message translates to:
  /// **'No se pudo abrir la carpeta de destino.'**
  String get openFolderFailed;

  /// No description provided for @recipesRequireInspection.
  ///
  /// In es, this message translates to:
  /// **'Inspecciona primero un enlace para usar esta receta.'**
  String get recipesRequireInspection;

  /// No description provided for @errorDetailsAvailableInLog.
  ///
  /// In es, this message translates to:
  /// **'Los detalles técnicos se guardaron en el registro de diagnóstico.'**
  String get errorDetailsAvailableInLog;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
