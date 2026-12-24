import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:take_wealth/state/tampilan_state.dart';

void main() {
  test('pilihan tetap sama saat aplikasi dibuka lagi', () async {
    SharedPreferences.setMockInitialValues({});
    final preferensi = await SharedPreferences.getInstance();
    final pertama = TampilanState(preferensi);
    expect(pertama.modeGelap, isFalse);
    expect(pertama.sembunyikanSaldo, isFalse);

    pertama
      ..aturModeGelap(true)
      ..aturSembunyikanSaldo(true);
    await pumpEventQueue();

    // reload membuang salinan di memori dan membaca ulang dari penyimpanan.
    await preferensi.reload();
    final kedua = TampilanState(preferensi);
    expect(kedua.modeGelap, isTrue);
    expect(kedua.sembunyikanSaldo, isTrue);
  });
}
