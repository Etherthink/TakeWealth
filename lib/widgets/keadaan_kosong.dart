import 'package:material_ui/material_ui.dart';

/// Pesan untuk daftar yang belum punya isi.
class KeadaanKosong extends StatelessWidget {
  const KeadaanKosong({
    super.key,
    required this.ikon,
    required this.judul,
    required this.pesan,
    this.aksi,
  });

  final IconData ikon;
  final String judul;
  final String pesan;

  /// Tombol di bawah pesan, misalnya untuk membuka halaman lain.
  final Widget? aksi;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(ikon, size: 40, color: tema.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              judul,
              style: tema.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              pesan,
              style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (aksi != null) ...[const SizedBox(height: 20), aksi!],
          ],
        ),
      ),
    );
  }
}
