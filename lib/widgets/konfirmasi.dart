import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Meminta persetujuan sebelum menghapus. Hasilnya true hanya jika pengguna
/// menekan Hapus.
Future<bool> konfirmasiHapus(
  BuildContext context, {
  required String judul,
  required String pesan,
}) async {
  final yakin = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      shape: const RoundedRectangleBorder(borderRadius: sudut),
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLow,
      title: Text(judul),
      content: Text(pesan),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        OutlinedButton(
          style: OutlinedButton.styleFrom(
            foregroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Hapus'),
        ),
      ],
    ),
  );
  return yakin ?? false;
}
