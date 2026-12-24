import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../services/layanan_akun.dart';
import '../state/akun_state.dart';
import '../widgets/panel.dart';

/// Formulir masuk dan daftar dengan email. Keduanya berbagi satu halaman
/// supaya email yang sudah diketik tidak hilang saat berpindah.
class MasukPage extends StatefulWidget {
  const MasukPage({super.key});

  @override
  State<MasukPage> createState() => _MasukPageState();
}

class _MasukPageState extends State<MasukPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _kataSandi = TextEditingController();
  final _ulangi = TextEditingController();

  bool _modeDaftar = false;
  bool _sembunyikan = true;
  bool _memproses = false;
  String? _galat;

  @override
  void dispose() {
    _email.dispose();
    _kataSandi.dispose();
    _ulangi.dispose();
    super.dispose();
  }

  String? _periksaEmail(String? nilai) {
    final email = nilai?.trim() ?? '';
    if (email.isEmpty) return 'Email wajib diisi.';
    final cocok = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email);
    return cocok ? null : 'Format email belum benar.';
  }

  String? _periksaKataSandi(String? nilai) {
    if (nilai == null || nilai.isEmpty) return 'Kata sandi wajib diisi.';
    // Saat masuk, panjangnya tidak diperiksa agar akun lama tetap bisa masuk.
    if (_modeDaftar && nilai.length < 8) return 'Minimal 8 karakter.';
    return null;
  }

  Future<void> _kirim() async {
    if (_memproses || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _memproses = true;
      _galat = null;
    });
    final akun = context.read<AkunState>();
    String? galat;
    try {
      // Jika berhasil, AuthGate langsung menampilkan Beranda.
      await (_modeDaftar ? akun.daftar : akun.masuk)(
        _email.text,
        _kataSandi.text,
      );
    } on GalatAkun catch (e) {
      galat = e.pesan;
    }
    if (!mounted) return;
    setState(() {
      _memproses = false;
      _galat = galat;
    });
  }

  Future<void> _kirimSosial(Future<void> Function() aksi) async {
    if (_memproses) return;
    setState(() {
      _memproses = true;
      _galat = null;
    });
    String? galat;
    try {
      await aksi();
    } on GalatAkun catch (e) {
      galat = e.pesan;
    }
    if (!mounted) return;
    setState(() {
      _memproses = false;
      _galat = galat;
    });
  }

  void _gantiMode() {
    // reset() menghapus pesan validasi sekaligus isinya, jadi email dipasang
    // kembali.
    final email = _email.text;
    _formKey.currentState!.reset();
    setState(() {
      _modeDaftar = !_modeDaftar;
      _galat = null;
      _email.text = email;
      _kataSandi.clear();
      _ulangi.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final warna = tema.colorScheme;

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Form(
                key: _formKey,
                child: AutofillGroup(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text('Take Wealth', style: tema.textTheme.titleLarge),
                      const SizedBox(height: 32),
                      Text.rich(
                        TextSpan(
                          text: _modeDaftar
                              ? 'Buat akun,\n'
                              : 'Selamat datang,\n',
                          children: [
                            TextSpan(
                              text: _modeDaftar
                                  ? 'mulai catat uangmu.'
                                  : 'cek keuanganmu.',
                              style: TextStyle(color: warna.onSurfaceVariant),
                            ),
                          ],
                        ),
                        style: tema.textTheme.headlineLarge,
                      ),
                      if (context.read<AkunState>().modeCoba) ...[
                        const SizedBox(height: 20),
                        const Panel(
                          child: Text(
                            'Mode coba: Firebase belum disambungkan. Daftar '
                            'ulang setiap kali aplikasi dibuka.',
                          ),
                        ),
                      ],
                      const SizedBox(height: 32),
                      OutlinedButton.icon(
                        key: const Key('masuk_google'),
                        onPressed: _memproses
                            ? null
                            : () => _kirimSosial(
                                context.read<AkunState>().masukGoogle,
                              ),
                        icon: const FaIcon(FontAwesomeIcons.google, size: 20),
                        label: const Text('Masuk dengan Google'),
                      ),
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        key: const Key('masuk_github'),
                        onPressed: _memproses
                            ? null
                            : () => _kirimSosial(
                                context.read<AkunState>().masukGitHub,
                              ),
                        icon: const FaIcon(FontAwesomeIcons.github, size: 22),
                        label: const Text('Masuk dengan GitHub'),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          const Expanded(child: Divider()),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            child: Text(
                              'atau dengan email',
                              style: tema.textTheme.bodySmall,
                            ),
                          ),
                          const Expanded(child: Divider()),
                        ],
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        key: const Key('email'),
                        controller: _email,
                        validator: _periksaEmail,
                        enabled: !_memproses,
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.next,
                        autocorrect: false,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          labelText: 'Email',
                          prefixIcon: Icon(Icons.mail_outline),
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        key: const Key('kata_sandi'),
                        controller: _kataSandi,
                        validator: _periksaKataSandi,
                        enabled: !_memproses,
                        obscureText: _sembunyikan,
                        textInputAction: _modeDaftar
                            ? TextInputAction.next
                            : TextInputAction.done,
                        onFieldSubmitted: _modeDaftar ? null : (_) => _kirim(),
                        autofillHints: [
                          _modeDaftar
                              ? AutofillHints.newPassword
                              : AutofillHints.password,
                        ],
                        decoration: InputDecoration(
                          labelText: 'Kata sandi',
                          helperText: _modeDaftar ? 'Minimal 8 karakter' : null,
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _sembunyikan
                                ? 'Tampilkan kata sandi'
                                : 'Sembunyikan kata sandi',
                            icon: Icon(
                              _sembunyikan
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                            onPressed: () =>
                                setState(() => _sembunyikan = !_sembunyikan),
                          ),
                        ),
                      ),
                      if (_modeDaftar) ...[
                        const SizedBox(height: 16),
                        TextFormField(
                          key: const Key('ulangi_kata_sandi'),
                          controller: _ulangi,
                          validator: (nilai) => nilai == _kataSandi.text
                              ? null
                              : 'Kata sandi tidak sama.',
                          enabled: !_memproses,
                          obscureText: _sembunyikan,
                          textInputAction: TextInputAction.done,
                          onFieldSubmitted: (_) => _kirim(),
                          decoration: const InputDecoration(
                            labelText: 'Ulangi kata sandi',
                            prefixIcon: Icon(Icons.lock_outline),
                          ),
                        ),
                      ],
                      if (_galat != null) ...[
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            _galat!,
                            style: TextStyle(color: warna.error),
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _memproses ? null : _kirim,
                        child: _memproses
                            ? const SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(_modeDaftar ? 'Daftar' : 'Masuk'),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: _memproses ? null : _gantiMode,
                        child: Text(
                          _modeDaftar
                              ? 'Sudah punya akun? Masuk'
                              : 'Belum punya akun? Daftar',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
