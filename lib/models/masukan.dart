/// Pesan pengguna untuk pengembang. Kuncinya mengikuti `/posts` di
/// JSONPlaceholder.
class Masukan {
  const Masukan({this.id, required this.judul, required this.isi});

  /// Diisi oleh server.
  final int? id;
  final String judul;
  final String isi;

  factory Masukan.fromJson(Map<String, dynamic> json) => Masukan(
    id: json['id'] as int?,
    judul: json['title'] as String,
    isi: json['body'] as String,
  );

  Map<String, dynamic> toJson() => {'title': judul, 'body': isi, 'userId': 1};
}
