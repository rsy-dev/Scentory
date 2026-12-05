import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'language.dart';

const screenPadding = EdgeInsets.fromLTRB(20, 12, 20, 28);
const panelPadding = EdgeInsets.all(16);

ThemeData scentoryTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF718650),
        brightness: brightness,
      ).copyWith(
        surface: dark ? const Color(0xFF1D211D) : const Color(0xFFF5F1E8),
        onSurface: dark ? const Color(0xFFF0F0E8) : const Color(0xFF27302B),
        onSurfaceVariant: dark
            ? const Color(0xFFDAC6B1)
            : const Color(0xFF62695F),
        surfaceContainerLow: dark
            ? const Color(0xFF271F19)
            : const Color(0xFFFFFDF7),
        outlineVariant: dark
            ? const Color(0xFF584A3E)
            : const Color(0xFFDFD2C3),
      );
  final base = ThemeData(colorScheme: colors);
  final outline = OutlineInputBorder(borderRadius: BorderRadius.circular(12));
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(12),
  );
  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: const Color(0xFFC7D3B0),
      foregroundColor: const Color(0xFF27302B),
    ),
    textTheme: base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w600,
      ),
    ),
    appBarTheme: AppBarThemeData(
      centerTitle: false,
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    cardTheme: CardThemeData(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: colors.surfaceContainerLow,
      border: outline,
      enabledBorder: outline.copyWith(
        borderSide: BorderSide(color: colors.outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: buttonShape,
        minimumSize: const Size(48, 48),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        minimumSize: const Size(48, 48),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      side: BorderSide(color: colors.outline),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant),
    listTileTheme: const ListTileThemeData(
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 6),
    ),
  );
}

class ScreenBar extends StatelessWidget implements PreferredSizeWidget {
  const ScreenBar({
    required this.title,
    required this.scaler,
    this.leading,
    this.actions,
    this.titleStyle,
    super.key,
  });

  final String title;
  final TextScaler scaler;
  final Widget? leading;
  final List<Widget>? actions;
  final TextStyle? titleStyle;

  // Give the title its own row when scaled text would compete with navigation.
  bool get stacked => scaler.scale(20) > 28;
  double get titleHeight =>
      2 * scaler.scale(titleStyle?.fontSize ?? 22) * 1.2 + 8;

  @override
  Size get preferredSize =>
      Size.fromHeight(kToolbarHeight + (stacked ? titleHeight : 0));

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.titleLarge?.merge(titleStyle);
    return AppBar(
      title: stacked ? null : Text(title, style: style),
      leading: leading,
      actions: actions,
      bottom: stacked
          ? PreferredSize(
              preferredSize: Size.fromHeight(titleHeight),
              child: Container(
                height: titleHeight,
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 20),
                alignment: AlignmentDirectional.centerStart,
                child: Semantics(
                  header: true,
                  child: Text(title, style: style?.copyWith(height: 1.15)),
                ),
              ),
            )
          : null,
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.label, {super.key});

  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Text(label, style: Theme.of(context).textTheme.titleMedium),
  );
}

class Guidance extends StatelessWidget {
  const Guidance(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Text(
      text,
      style: theme.textTheme.bodySmall?.copyWith(
        color: theme.colorScheme.onSurfaceVariant,
        height: 1.5,
      ),
    );
  }
}

class ScentoryNavigation extends StatelessWidget {
  const ScentoryNavigation({required this.selected, super.key});
  final int selected;
  @override
  Widget build(BuildContext context) => NavigationBar(
    selectedIndex: selected,
    onDestinationSelected: (index) => context.go(switch (index) {
      0 => '/',
      1 => '/catalog',
      2 => '/blend',
      _ => '/recipes',
    }),
    destinations: [
      NavigationDestination(
        icon: const Icon(Icons.home_outlined),
        selectedIcon: const Icon(Icons.home_rounded),
        label: context.tr('홈', 'Home'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.search_rounded),
        label: context.tr('향료', 'Explore'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.add_circle_outline_rounded),
        selectedIcon: const Icon(Icons.add_circle_rounded),
        label: context.tr('배합', 'Blend'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.bookmark_border_rounded),
        selectedIcon: const Icon(Icons.bookmark_rounded),
        label: context.tr('내 배합', 'My blends'),
      ),
    ],
  );
}
