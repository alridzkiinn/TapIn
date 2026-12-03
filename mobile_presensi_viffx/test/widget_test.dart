import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_presensi_viffx/main.dart';

void main() {
  testWidgets('Smoke test halaman Login Presensi VIFFX', (WidgetTester tester) async {
    await tester.pumpWidget(const PresensiViffxApp());
    expect(find.text('PRESENSI MOBILE'), findsOneWidget);
  });
}