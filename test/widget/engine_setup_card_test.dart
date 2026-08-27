import 'package:airdown/core/components/component_models.dart';
import 'package:airdown/l10n/generated/app_localizations.dart';
import 'package:airdown/ui/theme.dart';
import 'package:airdown/ui/widgets/engine_setup_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Map<ComponentType, ComponentInfo> components({
    ComponentStatus status = ComponentStatus.notInstalled,
  }) => {
    for (final type in ComponentType.values)
      type: ComponentInfo(
        type: type,
        displayName: type.name,
        description: type.name,
        status: status,
        sizeEstimateMb: 1,
      ),
  };

  testWidgets('explains every required engine and exposes setup actions', (
    tester,
  ) async {
    var dismissed = false;
    var choseComponents = false;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('es'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AirDownTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: EngineSetupCard(
              components: components(),
              installingType: null,
              installProgress: 0,
              onInstallRecommended: () {},
              onChooseComponents: () => choseComponents = true,
              onDismiss: () => dismissed = true,
            ),
          ),
        ),
      ),
    );

    expect(find.text('Prepara AirDown'), findsOneWidget);
    expect(find.text('Motor de descargas (yt-dlp)'), findsOneWidget);
    expect(find.text('Herramientas multimedia (FFmpeg)'), findsOneWidget);
    expect(find.textContaining('Deno'), findsOneWidget);
    expect(find.text('Instalar motores recomendados'), findsOneWidget);

    await tester.tap(find.text('Elegir componentes'));
    await tester.tap(find.text('Ahora no'));
    expect(choseComponents, isTrue);
    expect(dismissed, isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('remains overflow-free at minimum desktop width in English', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(720, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.25;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    });

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AirDownTheme.darkTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: EngineSetupCard(
              components: components(),
              installingType: ComponentType.ytDlp,
              installProgress: .42,
              onInstallRecommended: null,
              onChooseComponents: () {},
              onDismiss: () {},
            ),
          ),
        ),
      ),
    );

    expect(find.text('Set up AirDown'), findsOneWidget);
    expect(find.text('Preparing engines…'), findsOneWidget);
    expect(find.textContaining('42%'), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });
}
