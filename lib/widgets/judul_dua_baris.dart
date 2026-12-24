import 'package:material_ui/material_ui.dart';

/// Judul besar dengan baris kedua yang lebih pudar.
class JudulDuaBaris extends StatelessWidget {
  const JudulDuaBaris(this.utama, this.lanjutan, {super.key});

  final String utama;
  final String lanjutan;

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    return Text.rich(
      TextSpan(
        text: '$utama\n',
        children: [
          TextSpan(
            text: lanjutan,
            style: TextStyle(color: tema.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
      style: tema.textTheme.headlineLarge,
    );
  }
}
