import 'package:airdown/l10n/generated/app_localizations.dart';
import 'package:airdown/ui/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(() {});

  testWidgets('renders English strings with the light palette', (tester) async {
    Brightness? renderedBrightness;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: AirDownTheme.lightTheme,
        darkTheme: AirDownTheme.darkTheme,
        themeMode: ThemeMode.light,
        home: Builder(
          builder: (context) {
            renderedBrightness = Theme.of(context).brightness;
            final l10n = AppLocalizations.of(context);
            return Scaffold(
              body: Column(
                children: [
                  Text(l10n.downloads),
                  Text(l10n.queue),
                  Text(l10n.components),
                ],
              ),
            );
          },
        ),
      ),
    );

    expect(renderedBrightness, Brightness.light);
    expect(find.text('Downloads'), findsOneWidget);
    expect(find.text('Queue'), findsOneWidget);
    expect(find.text('Components'), findsOneWidget);
  });

  test('light slider keeps inactive marks visible on white cards', () {
    final slider = AirDownTheme.lightTheme.sliderTheme;

    expect(
      slider.inactiveTrackColor,
      AirDownTheme.lightPalette.cardDarkElevated,
    );
    expect(
      slider.inactiveTickMarkColor,
      AirDownTheme.lightPalette.borderHighlight,
    );
    expect(slider.activeTickMarkColor, Colors.white);
    expect(slider.thumbColor, AirDownTheme.lightPalette.accentTeal);
  });
}
