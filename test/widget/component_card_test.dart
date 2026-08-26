import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/ui/widgets/component_card.dart';

import '../test_localizations.dart';

void main() {
  group('ComponentCard Widget Tests', () {
    testWidgets(
      'displays installed status, version, and update button when installed',
      (tester) async {
        const comp = ComponentInfo(
          type: ComponentType.ytDlp,
          displayName: 'Motor de descargas (yt-dlp)',
          description: 'Descarga videos y formatos.',
          version: '2026.08.26',
          status: ComponentStatus.installed,
          sizeEstimateMb: 18,
        );

        bool installOrUpdateTriggered = false;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(
              body: ComponentCard(
                component: comp,
                onInstallOrUpdate: () {
                  installOrUpdateTriggered = true;
                },
              ),
            ),
          ),
        );

        expect(find.text('Motor de descargas (yt-dlp)'), findsOneWidget);
        expect(find.textContaining('2026.08.26'), findsWidgets);
        expect(find.text('Reinstalar'), findsOneWidget);

        await tester.tap(find.text('Reinstalar'));
        expect(installOrUpdateTriggered, isTrue);
      },
    );

    testWidgets(
      'displays Not installed status and install button when not installed',
      (tester) async {
        const comp = ComponentInfo(
          type: ComponentType.ffmpeg,
          displayName: 'Herramientas multimedia (FFmpeg)',
          description: 'Combina video y audio.',
          status: ComponentStatus.notInstalled,
          sizeEstimateMb: 85,
        );

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(
              body: ComponentCard(component: comp, onInstallOrUpdate: () {}),
            ),
          ),
        );

        expect(find.text('Herramientas multimedia (FFmpeg)'), findsOneWidget);
        expect(find.text('No instalado'), findsOneWidget);
        expect(find.text('Instalar Componente'), findsOneWidget);
      },
    );
  });
}
