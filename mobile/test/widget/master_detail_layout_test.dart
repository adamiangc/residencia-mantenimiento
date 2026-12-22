import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:residencia_mobile/shared/widgets/master_detail_layout.dart';

Widget _wrap({required Widget master, Widget? detail, Widget? placeholder}) {
  return MaterialApp(
    home: Scaffold(
      body: MasterDetailLayout(
        master: master,
        detail: detail,
        placeholder: placeholder,
      ),
    ),
  );
}

void main() {
  testWidgets('móvil: solo muestra master', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(
      master: const Text('MASTER'),
      detail: const Text('DETAIL'),
      placeholder: const Text('PLACEHOLDER'),
    ));

    expect(find.text('MASTER'), findsOneWidget);
    expect(find.text('DETAIL'), findsNothing);
    expect(find.text('PLACEHOLDER'), findsNothing);
  });

  testWidgets('tablet: muestra master + detail cuando hay detail',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(
      master: const Text('MASTER'),
      detail: const Text('DETAIL'),
      placeholder: const Text('PLACEHOLDER'),
    ));

    expect(find.text('MASTER'), findsOneWidget);
    expect(find.text('DETAIL'), findsOneWidget);
    expect(find.text('PLACEHOLDER'), findsNothing);
  });

  testWidgets('tablet: sin detail → placeholder', (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(
      master: const Text('MASTER'),
      placeholder: const Text('PLACEHOLDER'),
    ));

    expect(find.text('MASTER'), findsOneWidget);
    expect(find.text('PLACEHOLDER'), findsOneWidget);
  });

  testWidgets('tablet sin detail ni placeholder → placeholder por defecto',
      (tester) async {
    tester.view.physicalSize = const Size(1200, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(_wrap(master: const Text('MASTER')));

    expect(find.text('MASTER'), findsOneWidget);
    expect(find.textContaining('Selecciona'), findsOneWidget);
  });
}