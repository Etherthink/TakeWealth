import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/aplikasi.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('masukan yang gagal bisa dikirim ulang', (tester) async {
    var online = false;
    final client = MockClient(
      (_) async => online
          ? http.Response('{"id":101,"title":"Ide","body":"Grafik"}', 201)
          : http.Response('', 503),
    );
    await bukaAplikasi(tester, client: client);
    await bukaTab(tester, 'Pengaturan');
    await tekan(tester, find.text('Kirim masukan'));
    final kirim = find.byIcon(Icons.send_outlined);
    await tekan(tester, kirim);
    expect(find.text('Judul wajib diisi.'), findsOneWidget);

    await isi(tester, 'masukan_judul', 'Ide');
    await isi(tester, 'masukan_isi', 'Grafik');
    await tekan(tester, kirim);
    expect(find.textContaining('503'), findsOneWidget);

    online = true;
    await tekan(tester, kirim);
    expect(find.text('Masukan terkirim'), findsOneWidget);
    expect(find.textContaining('nomor 101'), findsOneWidget);
  });
}
