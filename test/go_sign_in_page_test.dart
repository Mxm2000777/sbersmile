import 'package:flutter_test/flutter_test.dart';
import 'package:hti8/pages/go_sign_in_page.dart';
import 'package:hti8/widgets/sber_cat.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Go startup lets users choose before showing the sign-in form', (
    tester,
  ) async {
    await tester.pumpWidget(const GoSignInPage(app: SizedBox.shrink()));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(
      tester.widget<SberCat>(find.byType(SberCat)).pose,
      SberCatPose.signIn,
    );

    await tester.tap(find.text('Войти\nпо номеру карты'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Вход по карте пока недоступен'),
      findsOneWidget,
    );
    await tester.tap(find.text('Закрыть'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Войти\nпо логину'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(2));
    await tester.tap(find.text('Регистрация'));
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(3));

    await tester.tap(find.byTooltip('Назад'));
    await tester.pumpAndSettle();
    expect(find.text('Войти\nпо логину'), findsOneWidget);
  });
}
