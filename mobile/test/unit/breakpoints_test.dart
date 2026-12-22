import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:residencia_mobile/shared/utils/breakpoints.dart';

void main() {
  testWidgets('móvil (shortestSide < 600) → isTablet false', (tester) async {
    late bool result;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(400, 800)),
          child: Builder(builder: (ctx) {
            result = isTablet(ctx);
            return const SizedBox.shrink();
          }),
        ),
      ),
    );
    expect(result, isFalse);
  });

  testWidgets('tablet (shortestSide = 800) → isTablet true', (tester) async {
    late bool result;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(1200, 800)),
          child: Builder(builder: (ctx) {
            result = isTablet(ctx);
            return const SizedBox.shrink();
          }),
        ),
      ),
    );
    expect(result, isTrue);
  });

  testWidgets('tablet vertical (800x1200) → isTablet true', (tester) async {
    late bool result;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(800, 1200)),
          child: Builder(builder: (ctx) {
            result = isTablet(ctx);
            return const SizedBox.shrink();
          }),
        ),
      ),
    );
    expect(result, isTrue);
  });

  testWidgets('límite exacto (600x800) → isTablet true', (tester) async {
    late bool result;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(600, 800)),
          child: Builder(builder: (ctx) {
            result = isTablet(ctx);
            return const SizedBox.shrink();
          }),
        ),
      ),
    );
    expect(result, isTrue);
  });

  testWidgets('justo debajo (599x800) → isTablet false', (tester) async {
    late bool result;
    await tester.pumpWidget(
      MaterialApp(
        home: MediaQuery(
          data: const MediaQueryData(size: Size(599, 800)),
          child: Builder(builder: (ctx) {
            result = isTablet(ctx);
            return const SizedBox.shrink();
          }),
        ),
      ),
    );
    expect(result, isFalse);
  });
}