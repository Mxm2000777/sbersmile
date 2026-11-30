import 'package:flutter_test/flutter_test.dart';

import 'package:hti8/main.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(const SberSmileApp());
    await tester.pump();
    expect(find.byType(SberSmileApp), findsOneWidget);
  });
}
