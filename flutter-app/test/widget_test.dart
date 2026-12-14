//import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:neurahome/main.dart';

void main() {
  testWidgets('NeuraHome bottom navigation works correctly',
      (WidgetTester tester) async {
    // Launch the app
    await tester.pumpWidget(const NeuraHomeApp());
    await tester.pumpAndSettle();

    // Check if all bottom navigation items exist
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Camera'), findsOneWidget);
    expect(find.text('Security Logs'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);

    // Tap Camera
    await tester.tap(find.text('Camera'));
    await tester.pumpAndSettle();
    expect(find.text('Live Camera Feed'),
        findsOneWidget); // Title in CameraFeedPage

    // Tap Security Logs
    await tester.tap(find.text('Security Logs'));
    await tester.pumpAndSettle();
    expect(find.text('Security Logs'), findsWidgets); // AppBar title

    // Tap Settings
    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Settings'), findsWidgets); // AppBar title

    // Tap Dashboard
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();
    expect(find.text('NeuraHome Dashboard'), findsOneWidget); // AppBar title
  });
}
