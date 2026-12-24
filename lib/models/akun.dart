/// Pengguna yang sedang masuk.
class Akun {
  const Akun({
    required this.uid,
    this.email,
    this.provider = ProviderAkun.email,
  });

  final String uid;
  final String? email;
  final ProviderAkun provider;
}

enum ProviderAkun {
  email('Email'),
  google('Google'),
  github('GitHub');

  const ProviderAkun(this.label);

  final String label;
}
