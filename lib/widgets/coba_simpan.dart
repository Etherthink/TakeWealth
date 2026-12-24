import 'package:material_ui/material_ui.dart';

/// Menjalankan [aksi] yang menulis ke penyimpanan. Jika gagal, pengguna diberi
/// tahu dan hasilnya false.
Future<bool> cobaSimpan(
  BuildContext context,
  Future<void> Function() aksi,
) async {
  final pesan = ScaffoldMessenger.of(context);
  try {
    await aksi();
    return true;
  } catch (galat) {
    debugPrint('Perubahan gagal disimpan: $galat');
    pesan.showSnackBar(
      const SnackBar(content: Text('Perubahan gagal disimpan. Coba lagi.')),
    );
    return false;
  }
}
