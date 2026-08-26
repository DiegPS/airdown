import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:airdown/ui/widgets/url_input_bar.dart';

import '../test_localizations.dart';

void main() {
  group('UrlInputBar Widget Tests', () {
    testWidgets('renders input bar and triggers onSubmitted on button click', (
      tester,
    ) async {
      String? submittedUrl;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(
            body: UrlInputBar(
              onSubmitted: (url) {
                submittedUrl = url;
              },
              isLoading: false,
            ),
          ),
        ),
      );

      expect(find.byType(TextField), findsOneWidget);
      expect(
        find.text('Pega un enlace de video o playlist aquí...'),
        findsOneWidget,
      );
      final emptyUrlField = tester.widget<TextField>(find.byType(TextField));
      expect(
        emptyUrlField.decoration?.hintText,
        'Pega un enlace de video o playlist aquí...',
      );
      expect(emptyUrlField.decoration?.isDense, isTrue);
      expect(
        emptyUrlField.decoration?.contentPadding,
        const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      );

      await tester.enterText(
        find.byType(TextField),
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      await tester.tap(find.text('Inspeccionar'));
      await tester.pump();

      expect(
        submittedUrl,
        equals('https://www.youtube.com/watch?v=dQw4w9WgXcQ'),
      );
    });

    testWidgets(
      'shows smart "Solo este video" button when combo Video+Playlist URL is pasted',
      (tester) async {
        String? submittedUrl;

        await tester.pumpWidget(
          MaterialApp(
            locale: const Locale('es'),
            localizationsDelegates: testLocalizationsDelegates,
            supportedLocales: testSupportedLocales,
            home: Scaffold(
              body: UrlInputBar(
                onSubmitted: (url) {
                  submittedUrl = url;
                },
                isLoading: false,
              ),
            ),
          ),
        );

        const comboUrl =
            'https://www.youtube.com/watch?v=73yspAztJbg&list=RDPEmqx4PVRk8&index=4';
        await tester.enterText(find.byType(TextField), comboUrl);
        await tester.pumpAndSettle();

        final urlField = tester.widget<TextField>(find.byType(TextField));
        expect(urlField.decoration?.suffixIcon, isNull);
        expect(find.byIcon(Icons.close_rounded), findsOneWidget);

        // Should show both options
        expect(find.text('Solo este video'), findsOneWidget);
        expect(find.text('Playlist'), findsOneWidget);
        expect(
          find.textContaining('Se detectó un video dentro de una playlist'),
          findsOneWidget,
        );
        final singleVideoButton = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Solo este video'),
        );
        expect(
          singleVideoButton.style?.foregroundColor?.resolve({}),
          Colors.white,
        );

        // Tap "Solo este video"
        await tester.tap(find.text('Solo este video'));
        await tester.pumpAndSettle();

        // Should submit only the cleaned single video URL
        expect(
          submittedUrl,
          equals('https://www.youtube.com/watch?v=73yspAztJbg'),
        );
      },
    );

    testWidgets('shows loading spinner when isLoading is true', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: testLocalizationsDelegates,
          supportedLocales: testSupportedLocales,
          home: Scaffold(
            body: UrlInputBar(onSubmitted: (_) {}, isLoading: true),
          ),
        ),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });
  });
}
