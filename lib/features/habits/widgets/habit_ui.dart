import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../core/theme.dart';

/// Tema halaman habits (font dan bentuk tombol/field sesuai Figma).
/// Dipasang di setiap halaman modul; dialog dan bottom sheet ikut mewarisinya.
ThemeData habitsTheme(BuildContext context) {
  final base = Theme.of(context);
  final scheme = base.colorScheme;
  final rounded = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
  );
  OutlineInputBorder border(Color color) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(MosslySpace.radiusMd),
    borderSide: BorderSide(color: color),
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'PlusJakartaSans'),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: rounded,
        textStyle: const TextStyle(
          fontFamily: 'PlusJakartaSans',
          fontSize: 16,
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size.fromHeight(52),
        shape: rounded,
        side: BorderSide(color: scheme.outline),
        foregroundColor: scheme.onSurface,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLowest,
      border: border(scheme.outline),
      enabledBorder: border(scheme.outline),
      focusedBorder: border(scheme.primary),
      errorBorder: border(scheme.error),
    ),
    dialogTheme: base.dialogTheme.copyWith(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
    ),
    bottomSheetTheme: base.bottomSheetTheme.copyWith(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: MosslyColors.moss300,
    ),
  );
}

/// Judul bergaya Mossly (Red Hat Display), dipakai untuk judul halaman,
/// bagian, dialog, dan bottom sheet.
TextStyle habitsHeading(double size) => TextStyle(
  fontFamily: 'RedHatDisplay',
  fontSize: size,
  fontWeight: FontWeight.w700,
  color: MosslyColors.moss800,
);

/// Logo Mossly di kiri atas. Aset dan ukurannya sama dengan logo di
/// Carbon dan Dashboard (CarbonBrand).
class HabitsBrand extends StatelessWidget {
  const HabitsBrand({super.key});

  @override
  Widget build(BuildContext context) => Align(
    // Tanpa Align, Column stretch akan meregangkan logo selebar layar
    alignment: Alignment.centerLeft,
    child: SvgPicture.asset(
      'assets/branding/mossly-logo.svg',
      width: 143,
      height: 38,
      semanticsLabel: 'Mossly',
    ),
  );
}

/// Ikon habit (nilai Habit.Icon di Django) → ikon Material + labelnya.
/// Urutannya sama dengan pilihan di form web.
const Map<String, (IconData, String)> habitIcons = {
  'cup-soda': (Icons.local_drink_outlined, 'Tumbler'),
  'recycle': (Icons.recycling, 'Daur ulang'),
  'train-front': (Icons.train_outlined, 'Transportasi umum'),
  'shopping-bag': (Icons.shopping_bag_outlined, 'Tas belanja'),
  'droplet': (Icons.water_drop_outlined, 'Air'),
  'lightbulb': (Icons.lightbulb_outline, 'Listrik'),
  'leaf': (Icons.eco_outlined, 'Daun'),
  'utensils': (Icons.restaurant_outlined, 'Makanan'),
};

IconData habitIcon(String name) => habitIcons[name]?.$1 ?? Icons.eco_outlined;

/// Ikon goal (target), dipakai di kartu goal.
const IconData goalIcon = Icons.track_changes;

const _days = ['Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu', 'Minggu'];
const _months = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', //
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

/// Nama hari, Senin = 0 (sama dengan weekdays di server)
String dayName(int weekday) => _days[weekday];

/// "Kamis, 19 November"
String dayMonthLong(DateTime d) =>
    '${_days[d.weekday - 1]}, ${d.day} ${_months[d.month - 1]}';

/// "30 November 2026"
String dateLong(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// "30 Nov"
String dateShort(DateTime d) =>
    '${d.day} ${_months[d.month - 1].substring(0, 3)}';

/// "November"
String monthName(DateTime d) => _months[d.month - 1];

/// Label kecil di atas field form ("Nama habit", "Deadline", ...).
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: MosslySpace.s4, bottom: MosslySpace.s2),
    child: Text(
      text,
      style: Theme.of(context).textTheme.labelLarge
          ?.copyWith(fontWeight: FontWeight.w700),
    ),
  );
}

/// Judul bottom sheet + tombol tutup bulat di kanan.
class SheetHeader extends StatelessWidget {
  const SheetHeader(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: habitsHeading(24))),
      IconButton.outlined(
        onPressed: () => Navigator.pop(context),
        tooltip: 'Tutup',
        icon: const Icon(Icons.close),
      ),
    ],
  );
}

/// Dialog sukses: ikon centang, judul, pesan, satu tombol.
Future<void> showDoneDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String button,
}) => showDialog<void>(
  context: context,
  builder: (context) => _ResultDialog(
    icon: Icons.check_circle_outline,
    iconColor: Theme.of(context).colorScheme.primary,
    title: title,
    message: message,
    actions: [
      FilledButton(
        onPressed: () => Navigator.pop(context),
        child: Text(button),
      ),
    ],
  ),
);

/// Dialog konfirmasi hapus. Hasilnya true kalau pengguna memilih hapus.
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
}) async {
  final scheme = Theme.of(context).colorScheme;
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => _ResultDialog(
      icon: Icons.delete_outline,
      iconColor: scheme.error,
      title: title,
      message: message,
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        const SizedBox(height: MosslySpace.s3),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: scheme.error,
            foregroundColor: scheme.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return result ?? false;
}

class _ResultDialog extends StatelessWidget {
  const _ResultDialog({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.message,
    required this.actions,
  });

  final IconData icon;
  final Color iconColor;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Dialog(
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(MosslySpace.radiusXl),
    ),
    child: Padding(
      padding: const EdgeInsets.all(MosslySpace.s6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Icon(icon, size: 48, color: iconColor),
          const SizedBox(height: MosslySpace.s4),
          Text(title, textAlign: TextAlign.center, style: habitsHeading(24)),
          const SizedBox(height: MosslySpace.s3),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: MosslySpace.s6),
          ...actions,
        ],
      ),
    ),
  );
}
