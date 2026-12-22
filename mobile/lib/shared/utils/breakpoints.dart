import 'package:material_ui/material_ui.dart';

/// Umbral estándar Android `sw600dp`: móvil (< 600) vs tablet (>= 600).
/// Usa `shortestSide` para que tanto en vertical como en horizontal
/// funcione predecible.
const double kTabletBreakpoint = 600;

/// `true` si el dispositivo es tablet (shortestSide >= 600).
bool isTablet(BuildContext context) {
  return MediaQuery.sizeOf(context).shortestSide >= kTabletBreakpoint;
}

/// Equivalente al anterior pero desde un `BoxConstraints` (para usar en
/// `LayoutBuilder` sin `MediaQuery`).
bool isTabletConstraints(BoxConstraints constraints) {
  return constraints.biggest.shortestSide >= kTabletBreakpoint;
}