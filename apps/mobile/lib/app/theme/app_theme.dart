import 'package:alpaso/app/theme/app_colors.dart';
import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoPageTransitionsBuilder;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Tema de Al Paso (parte 9A): de noche, con dos letras.
///
/// - **Bricolage Grotesque** para títulos, precios y códigos: tiene carácter
///   y se reconoce de lejos.
/// - **Plus Jakarta Sans** para el resto: abierta y muy legible en tamaños
///   chicos, con todos los acentos y la ñ.
abstract final class AppTheme {
  static const displayFont = 'Bricolage Grotesque';
  static const fontFamily = 'Plus Jakarta Sans';

  /// Radios de las esquinas.
  static const radiusSm = 12.0;
  static const radiusMd = 16.0;
  static const radiusLg = 22.0;
  static const radiusXl = 28.0;

  /// Duraciones y curvas de los movimientos de la app.
  static const quick = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 520);
  static const easeOut = Curves.easeOutCubic;
  static const spring = Curves.easeOutBack;

  /// Precios y totales: la letra de títulos con números de igual ancho, para
  /// que no bailen al cambiar.
  static TextStyle price(BuildContext context, {double size = 18}) => TextStyle(
    fontFamily: displayFont,
    fontSize: size,
    fontWeight: FontWeight.w700,
    letterSpacing: -0.2,
    fontFeatures: const [FontFeature.tabularFigures()],
    color: Theme.of(context).colorScheme.primary,
  );

  /// Botón relleno sin el degradado dorado (por ejemplo, el rojo de
  /// "Eliminar mi cuenta").
  static Widget _plain(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) => child ?? const SizedBox.shrink();
  static const plainFilled = ButtonStyle(backgroundBuilder: _plain);

  static Widget _goldGradient(
    BuildContext context,
    Set<WidgetState> states,
    Widget? child,
  ) {
    if (states.contains(WidgetState.disabled)) {
      return child ?? const SizedBox.shrink();
    }
    final pressed = states.contains(WidgetState.pressed);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: pressed
              ? const [AppColors.gold, AppColors.goldDeep]
              : AppColors.goldGradient,
        ),
      ),
      child: child,
    );
  }

  static TextTheme _textTheme() {
    const display = displayFont;
    const body = fontFamily;
    TextStyle d(double size, FontWeight weight, double spacing, double h) =>
        TextStyle(
          fontFamily: display,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
          height: h,
          color: AppColors.pearl,
        );
    TextStyle b(double size, FontWeight weight, double spacing, double h) =>
        TextStyle(
          fontFamily: body,
          fontSize: size,
          fontWeight: weight,
          letterSpacing: spacing,
          height: h,
          color: AppColors.pearl,
        );
    return TextTheme(
      displayLarge: d(52, FontWeight.w800, -1.8, 1.02),
      displayMedium: d(42, FontWeight.w800, -1.4, 1.04),
      displaySmall: d(34, FontWeight.w800, -1.0, 1.08),
      headlineLarge: d(30, FontWeight.w700, -0.8, 1.12),
      headlineMedium: d(26, FontWeight.w700, -0.6, 1.15),
      headlineSmall: d(22, FontWeight.w700, -0.4, 1.2),
      titleLarge: d(20, FontWeight.w700, -0.3, 1.25),
      titleMedium: b(16, FontWeight.w700, -0.1, 1.3),
      titleSmall: b(14, FontWeight.w600, 0, 1.35),
      bodyLarge: b(16, FontWeight.w400, 0, 1.5),
      bodyMedium: b(14, FontWeight.w400, 0, 1.45),
      bodySmall: b(
        12.5,
        FontWeight.w500,
        0.1,
        1.4,
      ).copyWith(color: AppColors.muted),
      labelLarge: b(15, FontWeight.w700, 0.1, 1.2),
      labelMedium: b(12.5, FontWeight.w600, 0.2, 1.2),
      labelSmall: b(11, FontWeight.w600, 0.4, 1.2),
    );
  }

  static ThemeData get dark {
    const scheme = ColorScheme.dark(
      primary: AppColors.gold,
      onPrimary: AppColors.charcoal,
      primaryContainer: Color(0xFF3A3020),
      onPrimaryContainer: AppColors.goldLight,
      secondary: AppColors.goldLight,
      onSecondary: AppColors.charcoal,
      secondaryContainer: Color(0xFF2E2819),
      onSecondaryContainer: AppColors.goldLight,
      tertiary: AppColors.success,
      onTertiary: AppColors.charcoal,
      surface: AppColors.charcoal,
      onSurface: AppColors.pearl,
      onSurfaceVariant: AppColors.muted,
      surfaceContainerLowest: Color(0xFF0C0C0C),
      surfaceContainerLow: Color(0xFF151515),
      surfaceContainer: AppColors.charcoalLight,
      surfaceContainerHigh: AppColors.charcoalMid,
      surfaceContainerHighest: Color(0xFF2C2C2C),
      outline: Color(0xFF3A3A3A),
      outlineVariant: AppColors.border,
      error: AppColors.danger,
      onError: AppColors.pearl,
      errorContainer: Color(0xFF3B1414),
      onErrorContainer: Color(0xFFFFB4AB),
    );
    final text = _textTheme();
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(radiusMd),
    );
    final buttonText = text.labelLarge!.copyWith(fontSize: 16);

    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      fontFamily: fontFamily,
      textTheme: text,
      scaffoldBackgroundColor: scheme.surface,
      splashFactory: InkSparkle.splashFactory,
      visualDensity: VisualDensity.standard,
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          // Android: la página entra deslizándose y aparece (estilo de
          // Android 15). iPhone: la de siempre, con el gesto para volver.
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(
            backgroundColor: AppColors.charcoal,
          ),
          TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(
            backgroundColor: AppColors.charcoal,
          ),
          TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(
            backgroundColor: AppColors.charcoal,
          ),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.charcoal,
        foregroundColor: AppColors.pearl,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleSpacing: 20,
        titleTextStyle: text.headlineSmall,
        systemOverlayStyle: SystemUiOverlayStyle.light.copyWith(
          statusBarColor: Colors.transparent,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: const Color(0xFF141414),
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: AppColors.gold.withValues(alpha: 0.16),
        indicatorShape: const StadiumBorder(),
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        iconTheme: WidgetStateProperty.resolveWith(
          (states) => IconThemeData(
            size: 24,
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : AppColors.muted,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium!.copyWith(
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w600,
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : AppColors.muted,
          ),
        ),
      ),
      cardTheme: CardThemeData(
        color: AppColors.charcoalLight,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusLg),
          side: const BorderSide(color: AppColors.border),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 20),
          shape: shape,
          textStyle: buttonText,
          backgroundColor: AppColors.gold,
          foregroundColor: AppColors.charcoal,
          disabledBackgroundColor: AppColors.charcoalMid,
          disabledForegroundColor: AppColors.muted,
        ).copyWith(backgroundBuilder: _goldGradient),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(54),
          padding: const EdgeInsets.symmetric(horizontal: 18),
          foregroundColor: AppColors.goldLight,
          side: BorderSide(color: AppColors.gold.withValues(alpha: 0.7)),
          shape: shape,
          textStyle: buttonText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AppColors.goldLight,
          minimumSize: const Size(48, 48),
          textStyle: text.labelLarge,
          shape: shape,
        ),
      ),
      iconButtonTheme: IconButtonThemeData(
        style: IconButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.gold,
        foregroundColor: AppColors.charcoal,
        elevation: 4,
        shape: CircleBorder(),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AppColors.charcoalLight,
        selectedColor: AppColors.gold,
        disabledColor: AppColors.charcoalLight,
        side: WidgetStateBorderSide.resolveWith(
          (states) => BorderSide(
            color: states.contains(WidgetState.selected)
                ? AppColors.gold
                : AppColors.border,
          ),
        ),
        shape: const StadiumBorder(),
        showCheckmark: false,
        labelStyle: text.labelLarge!.copyWith(
          fontSize: 14,
          color: WidgetStateColor.resolveWith(
            (states) => states.contains(WidgetState.selected)
                ? AppColors.charcoal
                : AppColors.pearl,
          ),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        iconTheme: const IconThemeData(color: AppColors.gold, size: 18),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.charcoalLight,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm + 2),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm + 2),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm + 2),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.6),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm + 2),
          borderSide: const BorderSide(color: AppColors.danger),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(radiusSm + 2),
          borderSide: const BorderSide(color: AppColors.danger, width: 1.6),
        ),
        labelStyle: text.bodyMedium!.copyWith(color: AppColors.muted),
        floatingLabelStyle: text.bodyMedium!.copyWith(
          color: AppColors.goldLight,
          fontWeight: FontWeight.w600,
        ),
        hintStyle: text.bodyMedium!.copyWith(color: AppColors.muted),
        helperStyle: text.bodySmall,
        prefixIconColor: AppColors.muted,
        suffixIconColor: AppColors.muted,
      ),
      listTileTheme: ListTileThemeData(
        iconColor: AppColors.gold,
        titleTextStyle: text.titleSmall!.copyWith(fontSize: 15),
        subtitleTextStyle: text.bodySmall,
        minVerticalPadding: 10,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusSm),
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.charcoal
              : AppColors.muted,
        ),
        trackColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.gold
              : AppColors.charcoalMid,
        ),
        trackOutlineColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.gold
              : AppColors.border,
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
        fillColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? AppColors.gold
              : Colors.transparent,
        ),
        checkColor: const WidgetStatePropertyAll(AppColors.charcoal),
        side: const BorderSide(color: AppColors.muted, width: 1.6),
      ),
      sliderTheme: const SliderThemeData(
        activeTrackColor: AppColors.gold,
        thumbColor: AppColors.goldLight,
        inactiveTrackColor: AppColors.charcoalMid,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: AppColors.gold,
        linearTrackColor: AppColors.charcoalMid,
        circularTrackColor: Colors.transparent,
      ),
      // Fijo abajo (no flotante): uno flotante tapa los botones de abajo de
      // la pantalla mientras se ve.
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.fixed,
        backgroundColor: const Color(0xFF2A2A2A),
        contentTextStyle: text.bodyMedium!.copyWith(
          color: AppColors.pearl,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: AppColors.goldLight,
        elevation: 6,
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppColors.charcoalLight,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(radiusXl),
        ),
        titleTextStyle: text.headlineSmall,
        contentTextStyle: text.bodyMedium,
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AppColors.charcoalLight,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: AppColors.charcoalLight,
        showDragHandle: true,
        dragHandleColor: Color(0xFF4A4A4A),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(radiusXl)),
        ),
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: AppColors.pearl,
          borderRadius: BorderRadius.circular(8),
        ),
        textStyle: text.labelMedium!.copyWith(color: AppColors.charcoal),
      ),
      badgeTheme: const BadgeThemeData(
        backgroundColor: AppColors.goldLight,
        textColor: AppColors.charcoal,
      ),
      dividerTheme: const DividerThemeData(
        color: AppColors.border,
        space: 1,
        thickness: 1,
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: AppColors.gold,
          selectedForegroundColor: AppColors.charcoal,
          side: const BorderSide(color: AppColors.border),
          textStyle: text.labelLarge,
        ),
      ),
    );
  }
}
