import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_localizations.dart';

import 'package:airdown/core/downloader/media_info.dart';
import 'package:airdown/core/downloader/preset_engine.dart';
import 'package:airdown/ui/widgets/media_preview_card.dart';

void main() {
  testWidgets(
    'MediaPreviewCard renders media info and toggles advanced options panel',
    (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const media = MediaInfo(
        id: 'test_vid',
        title: 'Flutter Desktop Tutorial',
        uploader: 'Flutter Dev',
        durationSeconds: 300,
        url: 'https://youtube.com/watch?v=test_vid',
        extractor: 'youtube',
      );

      Preset? downloadedPreset;
      bool? receivedSubtitles;
      bool? receivedSplitChapters;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: MediaPreviewCard(
                mediaInfo: media,
                onDownloadSingle:
                    (
                      preset, {
                      embedSubtitles = false,
                      burnSubtitles = false,
                      subtitleLanguages,
                      sponsorblockRemove = false,
                      downloadSection,
                      concurrentFragments = 4,
                      splitChapters = false,
                      customFormatSelector,
                      audioMultiStreams = false,
                      selectedAudioLanguage,
                      playlistItems,
                      matchFilters,
                    }) {
                      downloadedPreset = preset;
                      receivedSubtitles = embedSubtitles;
                      receivedSplitChapters = splitChapters;
                    },
                onOpenPlaylist: () {},
                onClose: () {},
              ),
            ),
          ),
        ),
      );

      expect(find.text('Flutter Desktop Tutorial'), findsOneWidget);
      expect(find.text('Flutter Dev'), findsOneWidget);

      // Advanced options should initially be collapsed
      expect(
        find.text('Opciones Avanzadas (Multiaudio, Filtros, Subtítulos)'),
        findsOneWidget,
      );
      expect(find.text('Descargar e Incrustar Subtítulos'), findsNothing);

      // Tap to expand advanced options
      await tester.tap(
        find.text('Opciones Avanzadas (Multiaudio, Filtros, Subtítulos)'),
      );
      await tester.pumpAndSettle();

      expect(find.text('Descargar e Incrustar Subtítulos'), findsOneWidget);
      expect(
        find.text('Omitir Patrocinadores e Intros (SponsorBlock)'),
        findsOneWidget,
      );
      expect(
        find.text('Dividir automáticamente por Capítulos (--split-chapters)'),
        findsOneWidget,
      );
      expect(find.text('Recortar fragmento de tiempo'), findsOneWidget);

      // Toggle subtitles and split chapters
      await tester.tap(find.text('Descargar e Incrustar Subtítulos'));
      await tester.tap(
        find.text('Dividir automáticamente por Capítulos (--split-chapters)'),
      );
      await tester.pumpAndSettle();

      // Tap download
      final downloadBtn = find.text('Descargar Ahora');
      await tester.ensureVisible(downloadBtn);
      await tester.tap(downloadBtn);
      await tester.pumpAndSettle();

      expect(downloadedPreset, equals(Preset.videoCompatibility1080p));
      expect(receivedSubtitles, isTrue);
      expect(receivedSplitChapters, isTrue);
    },
  );

  testWidgets('resets advanced options when a different medium is loaded', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(() => tester.view.resetPhysicalSize());

    const first = MediaInfo(
      id: 'first',
      title: 'First video',
      durationSeconds: 120,
      url: 'https://example.com/first',
      extractor: 'test',
    );
    const second = MediaInfo(
      id: 'second',
      title: 'Second video',
      durationSeconds: 180,
      url: 'https://example.com/second',
      extractor: 'test',
    );
    bool? receivedSplit;

    Widget app(MediaInfo media) => MaterialApp(
      locale: const Locale('es'),
      localizationsDelegates: testLocalizationsDelegates,
      supportedLocales: testSupportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: MediaPreviewCard(
            mediaInfo: media,
            onDownloadSingle:
                (
                  preset, {
                  embedSubtitles = false,
                  burnSubtitles = false,
                  subtitleLanguages,
                  sponsorblockRemove = false,
                  downloadSection,
                  concurrentFragments = 4,
                  splitChapters = false,
                  customFormatSelector,
                  audioMultiStreams = false,
                  selectedAudioLanguage,
                  playlistItems,
                  matchFilters,
                }) {
                  receivedSplit = splitChapters;
                },
            onOpenPlaylist: () {},
            onClose: () {},
          ),
        ),
      ),
    );

    await tester.pumpWidget(app(first));
    await tester.tap(
      find.text('Opciones Avanzadas (Multiaudio, Filtros, Subtítulos)'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.text('Dividir automáticamente por Capítulos (--split-chapters)'),
    );

    await tester.pumpWidget(app(second));
    await tester.pumpAndSettle();
    expect(find.text('Second video'), findsOneWidget);
    expect(
      find.text('Dividir automáticamente por Capítulos (--split-chapters)'),
      findsNothing,
    );

    await tester.tap(
      find.text('Opciones Avanzadas (Multiaudio, Filtros, Subtítulos)'),
    );
    await tester.pumpAndSettle();
    final download = find.text('Descargar Ahora');
    await tester.ensureVisible(download);
    await tester.tap(download);
    expect(receivedSplit, isFalse);
  });
}
