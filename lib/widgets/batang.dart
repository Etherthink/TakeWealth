import 'package:material_ui/material_ui.dart';

/// Batang mendatar yang terisi sebesar [bagian], dari 0 sampai 1.
class Batang extends StatelessWidget {
  const Batang({super.key, required this.bagian, required this.warna});

  final double bagian;
  final Color warna;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(3),
    child: LinearProgressIndicator(
      value: bagian.clamp(0, 1),
      minHeight: 6,
      color: warna,
      backgroundColor: Theme.of(context).colorScheme.outlineVariant,
    ),
  );
}
