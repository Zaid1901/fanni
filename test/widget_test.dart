import 'package:fanni/data/app_state.dart';
import 'package:fanni/data/mock_data.dart';
import 'package:fanni/data/sample_source.dart';
import 'package:fanni/screens/home_shell.dart';
import 'package:fanni/screens/login_screen.dart';
import 'package:fanni/screens/post_problem_screen.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

Widget app(Widget home) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  home: home,
);

void main() {
  setUp(() => AppState.instance = AppState(SampleSource()));

  Future<void> phone(WidgetTester tester, Widget home) async {
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(home));
    await tester.pumpAndSettle();
  }

  testWidgets('TF-07 login fits a 360 px phone and is right-to-left', (
    tester,
  ) async {
    await phone(tester, const LoginScreen());
    expect(tester.takeException(), isNull);
    expect(
      Directionality.of(tester.element(find.byType(TextFormField).first)),
      TextDirection.rtl,
    );
  });

  testWidgets('TF-08 every tab opens for a customer on a 360 px phone', (
    tester,
  ) async {
    await AppState.instance.signIn(demoCustomer.email, demoCustomer.password);
    await phone(tester, const HomeShell());
    for (final tab in ['البحث', 'طلباتي', 'حسابي', 'الرئيسية']) {
      await tester.tap(
        find.descendant(
          of: find.byType(NavigationBar),
          matching: find.text(tab),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('TF-09 a technician sees the jobs inbox, not posted problems', (
    tester,
  ) async {
    await AppState.instance.signIn(demoTech.email, demoTech.password);
    await phone(tester, const HomeShell());
    await tester.tap(find.byIcon(Icons.assignment_outlined));
    await tester.pumpAndSettle();
    expect(find.textContaining('شغل حالي'), findsOneWidget);
    expect(find.text('مشاكلي المنشورة'), findsNothing);
  });

  testWidgets('TF-10 an empty problem form shows what is missing', (
    tester,
  ) async {
    await AppState.instance.signIn(demoCustomer.email, demoCustomer.password);
    await phone(tester, const PostProblemScreen());
    await tester.ensureVisible(find.text('انشر المشكلة'));
    await tester.tap(find.text('انشر المشكلة'));
    await tester.pumpAndSettle();
    expect(find.text('اكتب شو المشكلة'), findsOneWidget);
    expect(find.text('اختار الصنعة'), findsOneWidget);
    expect(find.text('اختار منطقتك'), findsOneWidget);
  });
}
