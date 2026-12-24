import 'package:take_wealth/models/kurs.dart';
import 'package:take_wealth/storage/cache_kurs.dart';

class CacheKursSementara implements CacheKurs {
  Kurs? _isi;

  @override
  Future<Kurs?> muat() async => _isi;

  @override
  Future<void> simpan(Kurs kurs) async => _isi = Kurs(
    rupiahPerUnit: kurs.rupiahPerUnit,
    diperbaruiPada: kurs.diperbaruiPada,
    dariCache: true,
  );
}

/// Contoh jawaban open.er-api.com dengan angka yang mudah dihitung.
const jawabanKurs = '''
{"result":"success","time_last_update_unix":1798000000,
 "rates":{"USD":1,"IDR":16000,"SGD":1.25,"JPY":160}}
''';
