// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:khulna_emergency_response/main.dart';

void main() {
  testWidgets('App shows splash screen text', (WidgetTester tester) async {
    await tester.pumpWidget(const KhulnaEmergencyResponseApp());

    expect(find.text('Khulna Emergency'), findsOneWidget);
    expect(find.text('Response System'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
