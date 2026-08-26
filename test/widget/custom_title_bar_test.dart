import 'package:airdown/ui/widgets/custom_title_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../test_localizations.dart';

void main() {
  testWidgets('uses a white download cloud in the window logo', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: testLocalizationsDelegates,
        supportedLocales: testSupportedLocales,
        home: Scaffold(body: CustomTitleBar()),
      ),
    );

    final icon = tester.widget<Icon>(find.byIcon(Icons.cloud_download_rounded));
    expect(icon.color, Colors.white);
  });
}
