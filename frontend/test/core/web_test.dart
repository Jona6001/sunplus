import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sunplus/core/config/env.dart';
import 'package:sunplus/core/widgets/web_phone_frame.dart';

void main() {
  group('resolveApiBaseUrl', () {
    test('en el emulador de Android localhost → 10.0.2.2', () {
      expect(
        resolveApiBaseUrl('http://localhost:3000/api', isAndroidEmulatorLike: true),
        'http://10.0.2.2:3000/api',
      );
      expect(
        resolveApiBaseUrl('http://127.0.0.1:3000/api', isAndroidEmulatorLike: true),
        'http://10.0.2.2:3000/api',
      );
    });

    test('en el navegador y con otras URLs no cambia nada', () {
      expect(resolveApiBaseUrl('http://localhost:3000/api', isAndroidEmulatorLike: false), 'http://localhost:3000/api');
      expect(
        resolveApiBaseUrl('https://sunplus.vercel.app/api', isAndroidEmulatorLike: true),
        'https://sunplus.vercel.app/api',
      );
      expect(
        resolveApiBaseUrl('http://localhost.example.com/api', isAndroidEmulatorLike: true),
        'http://localhost.example.com/api',
      );
    });
  });

  testWidgets('WebPhoneFrame: ancho de teléfono, pero el reproductor usa toda la ventana', (tester) async {
    tester.view.physicalSize = const Size(1600, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(
      routes: [
        GoRoute(path: '/', builder: (_, _) => const Scaffold(body: Text('inicio'))),
        GoRoute(path: '/movie/:id/watch', builder: (_, _) => const Scaffold(body: Text('reproductor'))),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => WebPhoneFrame(router: router, child: child!),
      ),
    );
    await tester.pumpAndSettle();
    double navigatorWidth() => tester.getSize(find.byType(Navigator)).width;

    expect(navigatorWidth(), WebPhoneFrame.phoneWidth);

    router.push('/movie/10378/watch');
    await tester.pumpAndSettle();
    expect(find.text('reproductor'), findsOneWidget);
    expect(navigatorWidth(), 1600);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('inicio'), findsOneWidget, reason: 'la navegación no se pierde al cambiar el marco');
    expect(navigatorWidth(), WebPhoneFrame.phoneWidth);
  });

  testWidgets('WebPhoneFrame: en ventanas angostas ocupa todo el ancho', (tester) async {
    tester.view.physicalSize = const Size(400, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final router = GoRouter(routes: [GoRoute(path: '/', builder: (_, _) => const Text('inicio'))]);
    addTearDown(router.dispose);

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        builder: (context, child) => WebPhoneFrame(router: router, child: child!),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.getSize(find.byType(Navigator)).width, 400);
  });
}
