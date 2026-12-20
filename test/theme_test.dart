import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:wow_looter/app/app.dart';
import 'package:wow_looter/app/theme/app_colors.dart';
import 'package:wow_looter/app/theme/app_theme.dart';
import 'package:wow_looter/app/theme/theme_pref.dart';
import 'package:wow_looter/core/class_colors.dart';
import 'package:wow_looter/core/widgets/app_badge.dart';
import 'package:wow_looter/core/widgets/app_card.dart';
import 'package:wow_looter/features/raids/domain/raid.dart';
import 'package:wow_looter/features/raids/presentation/labels.dart';

import 'support/test_container.dart';

/// Il nome del tema attivo, letto dalla prima schermata.
String temaAttivo(WidgetTester tester) =>
    Theme.of(tester.element(find.byType(Scaffold).first))
        .extension<AppColors>()!
        .name;

Future<ProviderContainer> avviaConTema(
  WidgetTester tester, {
  Map<String, Object> prefs = const <String, Object>{},
}) async {
  final container = await makeContainer(prefs: prefs);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const WowLooterApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('colori e ThemeData', () {
    test('i due temi hanno l\'accento del sito', () {
      expect(AppColors.lichKing.primary, const Color(0xFF60A5FA)); // blu
      expect(AppColors.deathwing.primary, const Color(0xFFFF8A3D)); // arancio
      expect(AppColors.lichKing.name, 'Lich King');
      expect(AppColors.deathwing.name, 'Deathwing');
    });

    test('buildTheme porta i colori nell\'estensione e nel ColorScheme', () {
      for (final c in [AppColors.lichKing, AppColors.deathwing]) {
        final theme = buildTheme(c, webFonts: false);

        expect(theme.extension<AppColors>(), same(c));
        expect(theme.colorScheme.primary, c.primary);
        expect(theme.colorScheme.onPrimary, c.onPrimary);
        expect(theme.colorScheme.error, c.danger);
        expect(theme.scaffoldBackgroundColor, Colors.transparent);
      }
    });

    test('i raggi sono quelli del sito: 10, 14, 20', () {
      expect(AppColors.radiusControl, 10);
      expect(AppColors.radiusCard, 14);
      expect(AppColors.radiusDialog, 20);

      final theme = buildTheme(AppColors.lichKing, webFonts: false);
      final field = theme.inputDecorationTheme.border! as OutlineInputBorder;
      expect(field.borderRadius, BorderRadius.circular(10));
    });

    test(
      'la scala tipografica ha titoli pesanti (800/900) e testo leggero',
      () {
        final text = buildTheme(AppColors.lichKing, webFonts: false).textTheme;

        expect(text.displaySmall!.fontWeight, FontWeight.w900);
        expect(text.displaySmall!.fontSize, 44);
        expect(text.titleMedium!.fontWeight, FontWeight.w800);
        expect(text.bodyMedium!.fontWeight, FontWeight.w400);
      },
    );

    test('ogni tema ha un\'immagine di sfondo e un velo di tre colori', () {
      for (final c in [AppColors.lichKing, AppColors.deathwing]) {
        expect(c.backgroundImage, endsWith('.webp'));
        expect(c.backgroundImageSmall, endsWith('-sm.webp'));
        expect(c.veil, hasLength(3));
      }
    });
  });

  group('scelta del tema', () {
    test('il giro è sistema, giorno, notte', () {
      expect(ThemePref.system.next, ThemePref.light);
      expect(ThemePref.light.next, ThemePref.dark);
      expect(ThemePref.dark.next, ThemePref.system);
      expect(ThemePref.light.mode, ThemeMode.light);
      expect(ThemePref.dark.mode, ThemeMode.dark);
      expect(ThemePref.system.mode, ThemeMode.system);
    });

    test('di default segue il sistema; una scelta si salva', () async {
      final container = await makeContainer();
      expect(container.read(themePrefProvider), ThemePref.system);

      container.read(themePrefProvider.notifier).set(ThemePref.dark);

      expect(container.read(themePrefProvider), ThemePref.dark);
      expect(
        (await SharedPreferences.getInstance()).getString('theme'),
        'dark',
      );
    });

    test(
      'una scelta salvata torna al riavvio; un valore strano vale "sistema"',
      () async {
        final salvata = await makeContainer(prefs: {'theme': 'light'});
        expect(salvata.read(themePrefProvider), ThemePref.light);

        final strana = await makeContainer(prefs: {'theme': 'blu-elettrico'});
        expect(strana.read(themePrefProvider), ThemePref.system);
      },
    );

    testWidgets('con "giorno" l\'app usa Lich King, con "notte" Deathwing', (
      WidgetTester tester,
    ) async {
      await avviaConTema(tester, prefs: {'theme': 'light'});
      expect(temaAttivo(tester), 'Lich King');

      await tester.pumpWidget(const SizedBox.shrink());
      await avviaConTema(tester, prefs: {'theme': 'dark'});
      expect(temaAttivo(tester), 'Deathwing');
    });

    testWidgets('il pulsante passa sistema → giorno → notte e salva', (
      WidgetTester tester,
    ) async {
      final container = await avviaConTema(tester);
      expect(find.byTooltip('Tema: Sistema'), findsOneWidget);

      await tester.tap(find.byTooltip('Tema: Sistema'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tema: Giorno'), findsOneWidget);
      expect(temaAttivo(tester), 'Lich King');

      await tester.tap(find.byTooltip('Tema: Giorno'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tema: Notte'), findsOneWidget);
      expect(temaAttivo(tester), 'Deathwing');
      expect(container.read(themePrefProvider), ThemePref.dark);
      expect(
        (await SharedPreferences.getInstance()).getString('theme'),
        'dark',
      );

      await tester.tap(find.byTooltip('Tema: Notte'));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Tema: Sistema'), findsOneWidget);
    });
  });

  group('componenti', () {
    test('ogni classe di WoW ha il suo colore, una sconosciuta il ripiego', () {
      expect(
        classColor('mage', fallback: Colors.pink),
        const Color(0xFF3FC7EB),
      );
      expect(
        classColor('druid', fallback: Colors.pink),
        const Color(0xFFFF7C0A),
      );
      expect(classColor('deathknight', fallback: Colors.pink), Colors.pink);
    });

    test('ogni stato di iscrizione ha il suo colore, come sul sito', () {
      final c = AppColors.deathwing;
      expect(signupStatusStyle(c, SignupStatus.accepted).color, c.success);
      expect(signupStatusStyle(c, SignupStatus.pending).color, c.warning);
      expect(signupStatusStyle(c, SignupStatus.tentative).color, c.tentative);
      expect(signupStatusStyle(c, SignupStatus.bench).color, c.bench);
      expect(signupStatusStyle(c, SignupStatus.declined).color, c.danger);
      // Ogni stato, anche uno nuovo, ha un colore e un'icona.
      for (final s in SignupStatus.values) {
        expect(signupStatusStyle(c, s).icon, isA<IconData>());
      }
    });

    testWidgets('AppBadge mostra l\'etichetta; AppCard risponde al tocco', (
      WidgetTester tester,
    ) async {
      var toccata = 0;
      await tester.pumpWidget(
        MaterialApp(
          theme: buildTheme(AppColors.lichKing, webFonts: false),
          home: Scaffold(
            body: Column(
              children: [
                AppBadge.solid(
                  label: 'Tu: Accettato',
                  color: AppColors.lichKing.success,
                ),
                AppBadge.soft(
                  label: 'Community',
                  color: AppColors.lichKing.info,
                  softColor: AppColors.lichKing.subtle,
                ),
                AppCard(onTap: () => toccata++, child: const Text('dentro')),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Tu: Accettato'), findsOneWidget);
      expect(find.text('Community'), findsOneWidget);
      await tester.tap(find.text('dentro'));
      expect(toccata, 1);
    });
  });

  testWidgets(
    'la schermata di accesso mostra il marchio e il pulsante del tema',
    (WidgetTester tester) async {
      await avviaConTema(tester);

      // "Wow" + "Looter" sono due pezzi di uno stesso testo con stili diversi.
      expect(find.textContaining('Looter', findRichText: true), findsOneWidget);
      expect(find.byTooltip('Tema: Sistema'), findsOneWidget);
    },
  );
}
