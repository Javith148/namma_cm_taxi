import 'package:flutter_test/flutter_test.dart';
import 'package:namma_driver/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const NammaDriverApp());
    expect(find.byType(NammaDriverApp), findsOneWidget);
  });
}
