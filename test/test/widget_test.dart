import 'package:flutter_test/flutter_test.dart';
import 'package:toko_elektronik/main.dart';

void main() {
  testWidgets('Splash berpindah ke Login', (WidgetTester tester) async {
    await tester.pumpWidget(const TokoElektronikApp());
    expect(find.text('TOKO ELEKTRONIK'), findsOneWidget);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Selamat Datang'), findsOneWidget);
  });
}
