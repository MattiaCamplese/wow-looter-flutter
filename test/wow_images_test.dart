import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:wow_looter/app/theme/app_colors.dart';
import 'package:wow_looter/features/raids/domain/raid.dart';
import 'package:wow_looter/features/raids/presentation/wow_images.dart';

/// Monta [child] con il tema vero e le immagini di rete spente.
Widget _app(Widget child) => ProviderScope(
  overrides: [wowImagesOnlineProvider.overrideWithValue(false)],
  child: MaterialApp(
    theme: ThemeData(
      extensions: const <ThemeExtension<dynamic>>[AppColors.lichKing],
    ),
    home: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  test('gli indirizzi delle immagini sono quelli del CDN di Wowhead', () {
    expect(
      raidBackgroundUrl('mc'),
      '$zamimg/journal/ui-ej-background-moltencore.png',
    );
    expect(raidBackgroundUrl('sconosciuto'), isNull);
    expect(classIconUrl('mage'), '$zamimg/icons/medium/classicon_mage.jpg');
    expect(
      roleIconUrl(Role.healer),
      '$zamimg/TextureAtlas/live/groupfinder-icon-role-large-heal.png',
    );
  });

  testWidgets('offline il pallino del ruolo diventa l\'icona Material', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const RoleIcon(role: Role.tank)));

    expect(find.byIcon(Icons.shield), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('offline l\'icona di classe è un quadrato della sua misura', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(_app(const ClassIcon(classId: 'mage', size: 32)));

    expect(find.byType(Image), findsNothing);
    expect(tester.getSize(find.byType(ClassIcon)), const Size(32, 32));
  });
}
