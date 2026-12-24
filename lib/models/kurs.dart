/// Mata uang asing yang ditawarkan aplikasi.
const mataUangAsing = {
  'USD': 'Dolar Amerika',
  'SGD': 'Dolar Singapura',
  'MYR': 'Ringgit Malaysia',
  'EUR': 'Euro',
  'JPY': 'Yen Jepang',
  'SAR': 'Riyal Saudi',
  'AUD': 'Dolar Australia',
  'KRW': 'Won Korea',
};

/// Kurs beberapa mata uang terhadap rupiah pada satu waktu.
class Kurs {
  const Kurs({
    required this.rupiahPerUnit,
    required this.diperbaruiPada,
    this.dariCache = false,
  });

  /// Nilai satu unit mata uang dalam rupiah, misalnya `{'USD': 16250.0}`.
  final Map<String, double> rupiahPerUnit;

  /// Waktu kurs diperbarui oleh penyedia API.
  final DateTime diperbaruiPada;

  /// True jika dibaca dari SQLite karena API tidak bisa dihubungi.
  final bool dariCache;

  /// Membaca jawaban open.er-api.com, yang memakai dolar Amerika sebagai acuan.
  factory Kurs.fromJson(Map<String, dynamic> json) {
    if (json['result'] != 'success') {
      throw const FormatException('Jawaban API kurs bukan success.');
    }
    final rates = json['rates'] as Map<String, dynamic>;
    final rupiah = (rates['IDR'] as num).toDouble();
    return Kurs(
      rupiahPerUnit: {
        for (final kode in mataUangAsing.keys)
          if (rates[kode] case final num nilai when nilai > 0)
            kode: rupiah / nilai,
      },
      diperbaruiPada: DateTime.fromMillisecondsSinceEpoch(
        (json['time_last_update_unix'] as num).toInt() * 1000,
      ),
    );
  }

  /// Bentuk yang sama dengan jawaban API, dengan rupiah sebagai perantara.
  Map<String, dynamic> toJson() {
    final dolar = rupiahPerUnit['USD']!;
    return {
      'result': 'success',
      'time_last_update_unix': diperbaruiPada.millisecondsSinceEpoch ~/ 1000,
      'rates': {
        'IDR': dolar,
        for (final e in rupiahPerUnit.entries) e.key: dolar / e.value,
      },
    };
  }

  /// Null jika [kode] tidak ada di data kurs ini.
  int? keRupiah(double jumlah, String kode) {
    final nilai = rupiahPerUnit[kode];
    return nilai == null ? null : (jumlah * nilai).round();
  }
}
