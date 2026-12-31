import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/state/pengingat_state.dart';

import '../helpers/notifikasi_sementara.dart';

void main() {
  late NotifikasiSementara layanan;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    layanan = NotifikasiSementara();
  });

  Future<PengingatState> buat() async {
    final state = PengingatState(
      await SharedPreferences.getInstance(),
      layanan,
      'uji',
    );
    addTearDown(state.dispose);
    await pumpEventQueue();
    return state;
  }

  test('pilihan tersimpan dan token didaftarkan ulang', () async {
    final awal = await buat();
    expect(awal.aktif, isFalse);
    expect(layanan.terdaftar, isEmpty);

    expect(await awal.atur(true), isNull);
    expect(awal.aktif, isTrue);
    expect(layanan.terdaftar, {'uji'});

    // Aplikasi dibuka lagi, lalu FCM mengganti token.
    final berikutnya = await buat();
    expect(berikutnya.aktif, isTrue);
    final sebelum = layanan.jumlahDaftar;
    layanan.tokenBaru.add(null);
    await pumpEventQueue();
    expect(layanan.jumlahDaftar, greaterThan(sebelum));

    expect(await berikutnya.atur(false), isNull);
    expect(berikutnya.aktif, isFalse);
    expect(layanan.terdaftar, isEmpty);
  });

  test('sakelar tetap mati jika izin ditolak atau sedang offline', () async {
    final state = await buat();
    layanan.izin = false;
    expect(await state.atur(true), contains('Izin notifikasi ditolak'));
    expect(state.aktif, isFalse);

    layanan
      ..izin = true
      ..offline = true;
    expect(await state.atur(true), contains('internet'));
    expect(state.aktif, isFalse);
    expect(state.proses, isFalse);
  });
}
