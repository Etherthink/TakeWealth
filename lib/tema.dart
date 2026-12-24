import 'package:material_ui/material_ui.dart';

/// Warna dasar aplikasi. Halaman memakai `Theme.of(context).colorScheme`;
/// konstanta ini hanya dipakai langsung oleh tema dan bagan.
abstract final class Warna {
  static const krem = Color(0xFFF5F1E9);
  static const kertas = Color(0xFFFCFAF5);
  static const garis = Color(0xFFE2DBCD);
  static const tinta = Color(0xFF22201C);
  static const tintaPudar = Color(0xFF6B665D);
  static const navy = Color(0xFF0A2540);
  static const mint = Color(0xFF00D1A0);
  static const hijauTua = Color(0xFF0B5D4B);
  static const pasir = Color(0xFFD9CCB0);

  static const malam = Color(0xFF171613);
  static const malamPermukaan = Color(0xFF22201C);
  static const malamGaris = Color(0xFF3B3831);
  static const malamPudar = Color(0xFFB0A99B);
}

/// Sudut yang sama untuk kartu, tombol, kolom isian, dan chip.
const sudut = BorderRadius.all(Radius.circular(6));

const _huruf = 'RobotoSlab';

const _skemaTerang = ColorScheme.light(
  primary: Warna.navy,
  onPrimary: Warna.kertas,
  secondary: Warna.mint,
  onSecondary: Warna.tinta,
  surface: Warna.krem,
  onSurface: Warna.tinta,
  onSurfaceVariant: Warna.tintaPudar,
  surfaceContainerLow: Warna.kertas,
  outline: Color(0xFF8A8376),
  outlineVariant: Warna.garis,
);

const _skemaGelap = ColorScheme.dark(
  primary: Warna.mint,
  onPrimary: Warna.tinta,
  secondary: Warna.mint,
  onSecondary: Warna.tinta,
  surface: Warna.malam,
  onSurface: Warna.krem,
  onSurfaceVariant: Warna.malamPudar,
  surfaceContainerLow: Warna.malamPermukaan,
  outline: Color(0xFF8A8376),
  outlineVariant: Warna.malamGaris,
);

TextStyle _slab(double ukuran, FontWeight tebal, {double tinggi = 1.25}) =>
    TextStyle(
      fontFamily: _huruf,
      fontSize: ukuran,
      fontWeight: tebal,
      height: tinggi,
      letterSpacing: ukuran >= 22 ? -0.5 : 0,
    );

ThemeData buatTema(Brightness brightness) {
  final skema = brightness == Brightness.light ? _skemaTerang : _skemaGelap;
  final garisTepi = BorderSide(color: skema.outlineVariant);
  const bentuk = RoundedRectangleBorder(borderRadius: sudut);

  // Judul, tombol, dan angka memakai Roboto Slab. Teks isi memakai huruf
  // bawaan supaya tetap mudah dibaca pada ukuran kecil.
  final teks = TextTheme(
    headlineLarge: _slab(32, FontWeight.w700, tinggi: 1.15),
    headlineMedium: _slab(26, FontWeight.w700, tinggi: 1.2),
    headlineSmall: _slab(22, FontWeight.w700),
    titleLarge: _slab(19, FontWeight.w700),
    titleMedium: _slab(16, FontWeight.w600, tinggi: 1.3),
    labelLarge: _slab(14, FontWeight.w600),
    bodyLarge: const TextStyle(fontSize: 16, height: 1.55),
    bodyMedium: const TextStyle(fontSize: 14, height: 1.5),
    bodySmall: const TextStyle(fontSize: 13, height: 1.4),
  );

  OutlineInputBorder tepiIsian(Color warna, [double tebal = 1]) =>
      OutlineInputBorder(
        borderRadius: sudut,
        borderSide: BorderSide(color: warna, width: tebal),
      );

  final gayaTombol = ButtonStyle(
    shape: const WidgetStatePropertyAll(bentuk),
    minimumSize: const WidgetStatePropertyAll(Size(64, 48)),
    textStyle: WidgetStatePropertyAll(_slab(15, FontWeight.w600)),
  );

  return ThemeData(
    colorScheme: skema,
    scaffoldBackgroundColor: skema.surface,
    textTheme: teks,
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeUpwardsPageTransitionsBuilder()},
    ),
    dividerTheme: DividerThemeData(
      color: skema.outlineVariant,
      space: 1,
      thickness: 1,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: skema.surface,
      foregroundColor: skema.onSurface,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleSpacing: 20,
      titleTextStyle: _slab(
        22,
        FontWeight.w700,
      ).copyWith(color: skema.onSurface),
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: skema.onSurface,
      unselectedLabelColor: skema.onSurfaceVariant,
      labelStyle: _slab(14, FontWeight.w600),
      unselectedLabelStyle: _slab(14, FontWeight.w400),
      indicator: UnderlineTabIndicator(
        borderSide: BorderSide(color: skema.secondary, width: 3),
      ),
      dividerColor: skema.outlineVariant,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: skema.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 68,
      indicatorColor: skema.secondary,
      indicatorShape: bentuk,
      iconTheme: WidgetStateProperty.resolveWith(
        (s) => IconThemeData(
          color: s.contains(WidgetState.selected)
              ? skema.onSecondary
              : skema.onSurfaceVariant,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? _slab(11, FontWeight.w600).copyWith(color: skema.onSurface)
            : _slab(
                11,
                FontWeight.w400,
              ).copyWith(color: skema.onSurfaceVariant),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: skema.primary,
      foregroundColor: skema.onPrimary,
      shape: bentuk,
      extendedTextStyle: _slab(15, FontWeight.w600),
    ),
    filledButtonTheme: FilledButtonThemeData(style: gayaTombol),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: gayaTombol.copyWith(
        foregroundColor: WidgetStatePropertyAll(skema.onSurface),
        backgroundColor: WidgetStatePropertyAll(skema.surfaceContainerLow),
        side: WidgetStatePropertyAll(garisTepi),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: skema.surfaceContainerLow,
      selectedColor: skema.primary,
      showCheckmark: false,
      side: garisTepi,
      shape: bentuk,
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 10),
      labelStyle: _slab(13, FontWeight.w600).copyWith(
        color: WidgetStateColor.resolveWith(
          (s) => s.contains(WidgetState.selected)
              ? skema.onPrimary
              : skema.onSurface,
        ),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: skema.surfaceContainerLow,
      hintStyle: TextStyle(color: skema.onSurfaceVariant),
      prefixIconColor: skema.onSurfaceVariant,
      border: tepiIsian(skema.outlineVariant),
      enabledBorder: tepiIsian(skema.outlineVariant),
      focusedBorder: tepiIsian(skema.primary, 2),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Warna.tinta : skema.outline,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) =>
            s.contains(WidgetState.selected) ? skema.secondary : skema.surface,
      ),
    ),
  );
}

/// Hijau untuk pemasukan, dengan kontras yang cukup di kedua mode.
Color warnaMasuk(BuildContext context) =>
    Theme.of(context).brightness == Brightness.light
    ? Warna.hijauTua
    : Warna.mint;
