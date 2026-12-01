import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/app/app.dart';
import 'package:localmind/core/constants/app_constants.dart';
import 'package:material_ui/material_ui.dart';

Future<void> pumpApp(WidgetTester tester, {required Size size}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(const ProviderScope(child: LocalMindApp()));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('starts on onboarding and enters the app shell', (tester) async {
    await pumpApp(tester, size: const Size(1280, 800));

    expect(find.text('Welcome to ${AppConstants.appName}'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text('No conversations yet'), findsOneWidget);
    expect(find.text(AppConstants.appName), findsOneWidget);
  });

  testWidgets('sidebar navigates between sections', (tester) async {
    await pumpApp(tester, size: const Size(1280, 800));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('No documents yet'), findsOneWidget);

    await tester.tap(find.text('Model'));
    await tester.pumpAndSettle();
    expect(find.text('No model installed'), findsOneWidget);

    await tester.tap(find.text('Chat'));
    await tester.pumpAndSettle();
    expect(find.text('No conversations yet'), findsOneWidget);
  });

  testWidgets('sidebar collapses to icons in narrow windows', (tester) async {
    await pumpApp(tester, size: const Size(760, 600));
    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();

    expect(find.text(AppConstants.appName), findsNothing);
    expect(find.byTooltip('Documents'), findsOneWidget);

    await tester.tap(find.byTooltip('Documents'));
    await tester.pumpAndSettle();
    expect(find.text('No documents yet'), findsOneWidget);
  });
}
