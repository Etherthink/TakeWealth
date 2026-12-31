import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/layanan_notifikasi.dart';
import 'anggaran_page.dart';
import 'beranda_page.dart';
import 'form_transaksi_page.dart';
import 'kurs_page.dart';
import 'pengaturan_page.dart';
import 'transaksi_page.dart';

/// Kerangka utama: halaman yang dipilih lewat navigasi bawah.
class UtamaPage extends StatefulWidget {
  const UtamaPage({super.key});

  @override
  State<UtamaPage> createState() => _UtamaPageState();
}

class _UtamaPageState extends State<UtamaPage> {
  // Tab aktif hanya dipakai widget ini, jadi setState sudah cukup.
  int _indeks = 0;
  final List<StreamSubscription<void>> _langganan = [];

  @override
  void initState() {
    super.initState();
    final notifikasi = context.read<LayananNotifikasi?>();
    if (notifikasi == null) return;
    _langganan.addAll([
      notifikasi.pesanMasuk.listen(_tampilkanPesan),
      notifikasi.diketuk.listen((_) => _catat()),
    ]);
  }

  @override
  void dispose() {
    for (final l in _langganan) {
      l.cancel();
    }
    super.dispose();
  }

  void _catat() {
    if (mounted) bukaFormTransaksi(context);
  }

  /// Android tidak menampilkan notifikasi FCM saat aplikasi sedang terbuka,
  /// jadi isinya ditampilkan di dalam aplikasi.
  void _tampilkanPesan(PesanNotifikasi pesan) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          [pesan.judul, pesan.isi].where((t) => t.isNotEmpty).join('\n'),
        ),
        duration: const Duration(seconds: 8),
        persist: false,
        action: SnackBarAction(label: 'Catat', onPressed: _catat),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _indeks,
        children: [
          BerandaPage(
            onLihatTransaksi: () => setState(() => _indeks = 1),
            onAturAnggaran: () => setState(() => _indeks = 2),
          ),
          const TransaksiPage(),
          const AnggaranPage(),
          const KursPage(),
          const PengaturanPage(),
        ],
      ),
      // Tombol catat hanya muncul di Beranda dan Transaksi.
      floatingActionButton: _indeks > 1
          ? null
          : FloatingActionButton.extended(
              onPressed: () => bukaFormTransaksi(context),
              icon: const Icon(Icons.add),
              label: const Text('Catat'),
            ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _indeks,
        onDestinationSelected: (i) => setState(() => _indeks = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Transaksi',
          ),
          NavigationDestination(
            icon: Icon(Icons.savings_outlined),
            selectedIcon: Icon(Icons.savings),
            label: 'Anggaran',
          ),
          NavigationDestination(
            icon: Icon(Icons.currency_exchange),
            label: 'Kurs',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            selectedIcon: Icon(Icons.settings),
            label: 'Pengaturan',
          ),
        ],
      ),
    );
  }
}
