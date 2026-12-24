import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Kartu kertas dengan garis tepi tipis, dipakai di semua halaman.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final warna = Theme.of(context).colorScheme;
    return Material(
      color: warna.surfaceContainerLow,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: sudut,
        side: BorderSide(color: warna.outlineVariant),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
