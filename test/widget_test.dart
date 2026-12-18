import 'package:flutter_test/flutter_test.dart';
import 'package:monsi_dosen/main.dart';
import 'package:monsi_dosen/services/api_service.dart';

void main() {
  testWidgets('Menampilkan halaman login MonSI Dosen saat belum masuk', (WidgetTester tester) async {
    final api = ApiService();
    await tester.pumpWidget(MonsiDosenApp(api: api));

    expect(find.text('MonSI Dosen'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });
}
