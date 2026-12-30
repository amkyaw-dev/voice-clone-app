import 'package:flutter/material.dart';

/// Amkyaw AI Studio palette — Black, Gray and Ocean Blue only.
abstract final class C {
  static const Color bg = Color(0xFF000000);
  static const Color card = Color(0xFF151515);
  static const Color cardHigh = Color(0xFF1C1C1E);
  static const Color stroke = Color(0xFF2A2A2A);
  static const Color text = Color(0xFFFFFFFF);
  static const Color muted = Color(0xFF8E8E93);
  static const Color ocean = Color(0xFF0A84FF);
  static const Color oceanDeep = Color(0xFF087FAF);
}

ThemeData studioTheme({bool gray = false}) {
  final ThemeData base = ThemeData.dark(useMaterial3: true);
  final Color bg = gray ? const Color(0xFF1C1C1E) : C.bg;
  final Color card = gray ? const Color(0xFF2C2C2E) : C.card;
  final Color stroke = gray ? const Color(0xFF3A3A3C) : C.stroke;
  return base.copyWith(
    scaffoldBackgroundColor: bg,
    canvasColor: bg,
    cardColor: card,
    dividerColor: stroke,
    colorScheme: base.colorScheme.copyWith(
      primary: C.text,
      secondary: C.ocean,
      surface: card,
    ),
    textTheme: base.textTheme.apply(bodyColor: C.text, displayColor: C.text),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: <TargetPlatform, PageTransitionsBuilder>{
        TargetPlatform.android: FadeSlideTransitionsBuilder(),
        TargetPlatform.iOS: FadeSlideTransitionsBuilder(),
        TargetPlatform.linux: FadeSlideTransitionsBuilder(),
        TargetPlatform.macOS: FadeSlideTransitionsBuilder(),
        TargetPlatform.windows: FadeSlideTransitionsBuilder(),
        TargetPlatform.fuchsia: FadeSlideTransitionsBuilder(),
      },
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.text,
        foregroundColor: C.bg,
        textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        shape: const StadiumBorder(),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: C.card,
      hintStyle: const TextStyle(color: C.muted, fontSize: 14),
      contentPadding:
          const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    ),
  );
}

/// Fade + slight upward slide used for every pushed route and dialog.
class FadeSlideTransitionsBuilder extends PageTransitionsBuilder {
  const FadeSlideTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final Animation<double> curved =
        CurvedAnimation(parent: animation, curve: Curves.easeOutCubic);
    return FadeTransition(
      opacity: curved,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(curved),
        child: child,
      ),
    );
  }
}

/// Round outlined icon button (44 px) used in the headers.
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, this.onTap, this.size = 44});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: C.cardHigh,
          border: Border.all(color: C.stroke),
        ),
        child: Icon(icon, size: size * 0.46, color: C.text),
      ),
    );
  }
}

/// Page header: big title on the left, action buttons on the right.
class PageHeader extends StatelessWidget {
  const PageHeader({super.key, required this.title, this.actions = const [], this.center = false});
  final String title;
  final List<Widget> actions;
  final bool center;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              textAlign: center ? TextAlign.center : TextAlign.start,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, height: 1.1),
            ),
          ),
          for (final Widget a in actions) ...[const SizedBox(width: 10), a],
        ],
      ),
    );
  }
}

/// Rounded dark card with a hairline border.
class StudioCard extends StatelessWidget {
  const StudioCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.radius = 28, this.color, this.onTap, this.border});
  final Widget child;
  final EdgeInsets padding;
  final double radius;
  final Color? color;
  final VoidCallback? onTap;
  final Color? border;

  @override
  Widget build(BuildContext context) {
    final Widget box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: border ?? Theme.of(context).dividerColor),
      ),
      child: child,
    );
    if (onTap == null) return box;
    return InkWell(borderRadius: BorderRadius.circular(radius), onTap: onTap, child: box);
  }
}

/// White pill primary button (the design's main action).
class PillButton extends StatelessWidget {
  const PillButton({super.key, required this.label, this.onTap, this.icon, this.busy = false, this.height = 56});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;
  final bool busy;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: FilledButton(
        onPressed: busy ? null : onTap,
        style: FilledButton.styleFrom(
          disabledBackgroundColor: C.cardHigh,
          disabledForegroundColor: C.muted,
        ),
        child: busy
            ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: C.bg))
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[Icon(icon, size: 18), const SizedBox(width: 8)],
                  Text(label),
                ],
              ),
      ),
    );
  }
}

/// Round dark secondary button with an icon (play / settings / more).
class DarkIconButton extends StatelessWidget {
  const DarkIconButton({super.key, required this.icon, this.onTap, this.size = 48});
  final IconData icon;
  final VoidCallback? onTap;
  final double size;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: C.cardHigh,
          border: Border.all(color: C.stroke),
        ),
        child: Icon(icon, size: size * 0.42, color: C.text),
      ),
    );
  }
}

/// Pill shaped dropdown field (speed / format / resolution).
class PillDropdown<T> extends StatelessWidget {
  const PillDropdown({super.key, required this.value, required this.items, required this.onChanged, this.icon});
  final T value;
  final List<T> items;
  final ValueChanged<T> onChanged;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 44,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(999), border: Border.all(color: C.stroke)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: C.muted), const SizedBox(width: 6)],
          DropdownButtonHideUnderline(
            child: DropdownButton<T>(
              value: value,
              isDense: true,
              dropdownColor: C.cardHigh,
              icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: C.muted),
              style: const TextStyle(color: C.text, fontSize: 14, fontWeight: FontWeight.w600),
              borderRadius: BorderRadius.circular(16),
              items: [
                for (final T item in items)
                  DropdownMenuItem<T>(value: item, child: Text('$item')),
              ],
              onChanged: (v) { if (v != null) onChanged(v); },
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom navigation bar from the design (5 icons, rounded dark bar).
class StudioBottomNav extends StatelessWidget {
  const StudioBottomNav({super.key, required this.index, required this.onChanged});
  final int index;
  final ValueChanged<int> onChanged;

  static const List<IconData> _icons = [
    Icons.home_rounded,
    Icons.download_rounded,
    Icons.graphic_eq_rounded,
    Icons.mic_none_rounded,
    Icons.grid_view_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 68,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          for (int i = 0; i < _icons.length; i++)
            InkWell(
              borderRadius: BorderRadius.circular(999),
              onTap: () => onChanged(i),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: i == index ? C.text : Colors.transparent,
                ),
                child: Icon(_icons[i], size: 22, color: i == index ? C.bg : C.muted),
              ),
            ),
        ],
      ),
    );
  }
}

/// Centred phone-width body used on wide screens so the layout stays mobile.
class PhoneFrame extends StatelessWidget {
  const PhoneFrame({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 430),
        child: child,
      ),
    );
  }
}
