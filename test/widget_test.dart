import 'package:dsa_learning_app/widgets/offline_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('OfflineBanner displays default and custom messages', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: OfflineBanner(),
        ),
      ),
    );

    expect(find.text('Offline mode: showing bundled curriculum.'), findsOneWidget);
    expect(find.byIcon(Icons.cloud_off_rounded), findsOneWidget);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: OfflineBanner(message: 'Network unavailable'),
        ),
      ),
    );

    expect(find.text('Network unavailable'), findsOneWidget);
  });
}