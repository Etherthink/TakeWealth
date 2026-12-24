import 'package:material_ui/material_ui.dart';

/// Memberi [child] paling banyak 40 persen lebar layar dan mengecilkannya jika
/// tidak muat, supaya tulisan di sebelahnya tetap terbaca.
class JumlahMuat extends StatelessWidget {
  const JumlahMuat({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(
      maxWidth: MediaQuery.sizeOf(context).width * 0.4,
    ),
    child: FittedBox(fit: BoxFit.scaleDown, child: child),
  );
}
