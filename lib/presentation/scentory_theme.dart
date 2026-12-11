import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'language.dart';

const scentoryInk = Color(0xFF27302B);
const scentoryPaper = Color(0xFFF5F1E8);
const scentorySage = Color(0xFFC7D3B0);
const scentoryMuted = Color(0xFF60685B);
const scentoryLine = Color(0xFFE1DFD4);
const scentoryWarmWhite = Color(0xFFFFFDF7);
const scentoryCoral = Color(0xFFD99473);
const scentoryLilac = Color(0xFFC7B8CC);
const scentoryBlue = Color(0xFFA7C5BC);

const screenPadding = EdgeInsets.fromLTRB(20, 10, 20, 20);
const panelPadding = EdgeInsets.all(16);

ThemeData scentoryTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final colors =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF718E4C),
        brightness: brightness,
      ).copyWith(
        primary: dark ? const Color(0xFFC7D3B0) : const Color(0xFF536A3B),
        onPrimary: dark ? scentoryInk : Colors.white,
        secondary: dark ? const Color(0xFFDCA98E) : const Color(0xFF8A634D),
        surface: dark ? const Color(0xFF202722) : scentoryPaper,
        onSurface: dark ? const Color(0xFFF0F0E8) : scentoryInk,
        onSurfaceVariant: dark ? const Color(0xFFD2D4C8) : scentoryMuted,
        surfaceContainerLow: dark ? const Color(0xFF292F29) : scentoryWarmWhite,
        surfaceContainer: dark
            ? const Color(0xFF30362F)
            : const Color(0xFFE8E8DD),
        outline: dark ? const Color(0xFF6F776C) : const Color(0xFFCCCBBE),
        outlineVariant: dark ? const Color(0xFF4B554C) : scentoryLine,
      );
  final base = ThemeData(colorScheme: colors, useMaterial3: true);
  final outline = OutlineInputBorder(
    borderRadius: BorderRadius.circular(13),
    borderSide: BorderSide(color: colors.outlineVariant),
  );
  final buttonShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(15),
  );
  return base.copyWith(
    scaffoldBackgroundColor: colors.surface,
    appBarTheme: AppBarTheme(
      toolbarHeight: 56,
      centerTitle: false,
      titleSpacing: 20,
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      surfaceTintColor: Colors.transparent,
      scrolledUnderElevation: 0,
    ),
    textTheme: base.textTheme.copyWith(
      headlineMedium: base.textTheme.headlineMedium?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.12,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.55,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
      ),
      bodySmall: base.textTheme.bodySmall?.copyWith(
        color: colors.onSurfaceVariant,
        height: 1.4,
      ),
    ),
    cardTheme: CardThemeData(
      margin: const EdgeInsets.only(bottom: 8),
      elevation: 0,
      color: colors.surfaceContainerLow,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surfaceContainer,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: outline,
      enabledBorder: outline.copyWith(borderSide: BorderSide.none),
      focusedBorder: outline.copyWith(
        borderSide: BorderSide(color: colors.primary, width: 1.5),
      ),
      errorBorder: outline.copyWith(
        borderSide: BorderSide(color: colors.error),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: buttonShape,
        minimumSize: const Size(48, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        shape: buttonShape,
        minimumSize: const Size(48, 48),
        side: BorderSide(color: colors.outlineVariant),
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
      shape: const StadiumBorder(),
      side: BorderSide(color: colors.outlineVariant),
      showCheckmark: false,
      labelStyle: base.textTheme.labelMedium,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 64,
      backgroundColor: colors.surface,
      indicatorColor: Colors.transparent,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? colors.primary
              : colors.onSurfaceVariant,
          size: 21,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          color: states.contains(WidgetState.selected)
              ? colors.onSurface
              : colors.onSurfaceVariant,
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected)
              ? FontWeight.w600
              : FontWeight.w400,
        ),
      ),
    ),
    dividerTheme: DividerThemeData(color: colors.outlineVariant, thickness: 1),
  );
}

class ScentoryHeader extends StatelessWidget implements PreferredSizeWidget {
  const ScentoryHeader({this.actions = const [], this.leading, super.key});

  final List<Widget> actions;
  final Widget? leading;

  @override
  Size get preferredSize => const Size.fromHeight(56);

  @override
  Widget build(BuildContext context) => AppBar(
    leading: leading,
    leadingWidth: MediaQuery.sizeOf(context).width < 220 ? 40 : null,
    titleSpacing: MediaQuery.sizeOf(context).width < 220
        ? 0
        : NavigationToolbar.kMiddleSpacing,
    title: Text(
      MediaQuery.sizeOf(context).width < 220 ? 's.' : 'scentory.',
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
        color: Theme.of(context).colorScheme.onSurface,
      ),
    ),
    actions: [
      ...actions,
      if (MediaQuery.sizeOf(context).width >= 220) const SizedBox(width: 8),
    ],
  );
}

class RoundActionButton extends StatelessWidget {
  const RoundActionButton({
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    super.key,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsetsDirectional.only(end: 8),
    child: SizedBox.square(
      dimension: 48,
      child: IconButton(
        tooltip: tooltip,
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
          shape: const CircleBorder(),
          padding: EdgeInsets.zero,
        ),
      ),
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
  Widget build(BuildContext context) => Text(
    text,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(height: 1.45),
  );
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
        selectedIcon: const Icon(Icons.search_rounded),
        label: context.tr('향료', 'Notes'),
      ),
      NavigationDestination(
        icon: const Icon(Icons.view_agenda_outlined),
        selectedIcon: const Icon(Icons.view_agenda_rounded),
        label: context.tr('배합', 'Blends'),
      ),
    ],
  );
}
