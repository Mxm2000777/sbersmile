import 'package:flutter_test/flutter_test.dart';

import 'package:hti8/main.dart';
import 'package:hti8/pages/home_page.dart';
import 'package:hti8/pages/splash_page.dart';

void main() {
  testWidgets('App starts on home without a splash', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SberSmileApp());
    await tester.pumpAndSettle();
    expect(find.byType(SberSmileApp), findsOneWidget);
    expect(find.byType(HomePage), findsOneWidget);
    expect(find.byType(SplashPage), findsNothing);
  });
}
