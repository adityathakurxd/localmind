import 'package:flutter_test/flutter_test.dart';
import 'package:localmind/core/constants/app_constants.dart';
import 'package:localmind/shared/widgets/brand_logo.dart';
import 'package:material_ui/material_ui.dart' show Size;

import 'helpers/test_app.dart';

void main() {
  testWidgets('the sidebar collapses, expands and remembers it', (
    tester,
  ) async {
    final preferences = await createTestPreferences(onboardingComplete: true);
    await pumpApp(tester, preferences: preferences);

    expect(find.text(AppConstants.appName), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);

    await tester.tap(find.text('Collapse'));
    await tester.pumpAndSettle();

    expect(find.text('Documents'), findsNothing);
    expect(find.byTooltip('Documents'), findsOneWidget);
    expect(find.byType(BrandSymbol), findsOneWidget);
    expect(preferences.isSidebarCollapsed, isTrue);

    await tester.tap(find.byTooltip('Expand sidebar'));
    await tester.pumpAndSettle();

    expect(find.text('Documents'), findsOneWidget);
    expect(preferences.isSidebarCollapsed, isFalse);
  });

  testWidgets('a collapsed sidebar stays collapsed after a restart', (
    tester,
  ) async {
    final preferences = await createTestPreferences(onboardingComplete: true);
    await preferences.setSidebarCollapsed(true);

    await pumpApp(tester, preferences: preferences);

    expect(find.text('Documents'), findsNothing);
    expect(find.byTooltip('Expand sidebar'), findsOneWidget);
  });

  testWidgets('narrow windows force icons and hide the toggle', (tester) async {
    await pumpApp(
      tester,
      preferences: await createTestPreferences(onboardingComplete: true),
      size: const Size(760, 600),
    );

    expect(find.text('Documents'), findsNothing);
    expect(find.byTooltip('Expand sidebar'), findsNothing);
    expect(find.text('Collapse'), findsNothing);
  });
}
