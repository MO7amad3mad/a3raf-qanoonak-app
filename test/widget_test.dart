// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:a3raf_qanoonak/main.dart';
import 'package:a3raf_qanoonak/providers/law_provider.dart';

void main() {
  testWidgets('App renders splash slogan', (WidgetTester tester) async {
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => LawProvider()),
        ],
        child: const A3rafQanoonakApp(),
      ),
    );

    expect(find.text('اعرف قانونك.. اعرف حقك'), findsOneWidget);
  });
}
