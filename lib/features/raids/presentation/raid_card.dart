import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme/app_colors.dart';
import '../../../core/formatting.dart';
import '../../../core/widgets/app_badge.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/wow_classes.dart';
import '../domain/raid.dart';
import 'labels.dart';
import 'wow_images.dart';

/// La scheda di un raid nell'elenco: banner a sinistra, ambito, titolo, data,
/// posti per ruolo e la tua iscrizione. È la `RaidCard` del sito.
class RaidCard extends StatelessWidget {
  const RaidCard({super.key, required this.raid});

  final Raid raid;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    final TextTheme text = Theme.of(context).textTheme;
    final String? title = raid.title;
    final SignupStatus? mine = raid.mySignupStatus;

    // Il banner si nasconde sugli schermi molto stretti, come sul sito.
    final double width = MediaQuery.sizeOf(context).width;
    final bool showBanner = width >= 460;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      // Un raid chiuso è un po' spento.
      child: Opacity(
        opacity: raid.closed ? 0.8 : 1,
        child: AppCard(
          padding: EdgeInsets.zero,
          onTap: () => context.go(AppRoutes.raidDetail(raid.id)),
          // `IntrinsicHeight` + `stretch`: il banner prende l'altezza del testo.
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                if (showBanner)
                  SizedBox(
                    width: width >= 640 ? 144 : 112,
                    child: RaidBanner(raidId: raid.raidId),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        _ScopeBadge(guildName: raid.guildName),
                        const SizedBox(height: 8),
                        // Con un titolo, il nome del raid va sotto in piccolo.
                        Text(
                          title ?? raid.name,
                          style: text.titleMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (title != null)
                          Text(
                            raid.name,
                            style: text.bodySmall,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        const SizedBox(height: 8),
                        Row(
                          children: <Widget>[
                            Icon(Icons.schedule, size: 16, color: c.muted),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '${formatDate(raid.date)} · ${raid.startTime}',
                                style: text.bodyMedium?.copyWith(
                                  color: c.muted,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        // `Wrap` va a capo da solo quando non c'è spazio.
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          children: <Widget>[
                            for (final Role role in Role.values)
                              Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: RoleIcon(role: role, size: 16),
                                label: Text(
                                  '${roleLabel(role)} '
                                  '${raid.accepted.of(role)}/${raid.slotsFor(role)}',
                                ),
                              ),
                            if (raid.closed)
                              const Chip(
                                visualDensity: VisualDensity.compact,
                                avatar: Icon(Icons.lock_outline, size: 14),
                                label: Text('Chiuso'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // Lo stato della *tua* iscrizione, in alto a destra.
                if (mine != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(0, 16, 16, 16),
                    child: Align(
                      alignment: Alignment.topRight,
                      child: _MyStatus(status: mine),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// L'immagine del raid, con una sfumatura scura verso il testo.
///
/// Online è lo sfondo del raid nel diario di WoW (un paesaggio senza
/// scritte): il banner con il nome, ritagliato in uno spazio stretto,
/// mostrava solo un pezzo della scritta ("TEN" di Molten Core). Il banner
/// incluso nell'app resta come riserva: offline, nei test, se non carica.
class RaidBanner extends ConsumerWidget {
  const RaidBanner({super.key, required this.raidId});

  final String raidId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final Widget local = Image.asset(
      'assets/images/raid_banners/$raidId.png',
      fit: BoxFit.cover,
      // Un raid senza banner (o un'immagine che non carica) non rompe nulla.
      errorBuilder: (BuildContext context, Object error, StackTrace? s) =>
          ColoredBox(color: context.colors.night),
    );
    final String? url = raidBackgroundUrl(raidId);

    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        if (url != null && ref.watch(wowImagesOnlineProvider))
          // Le texture del diario sono 512×512: l'illustrazione sta in alto a
          // sinistra, con i bordi "strappati", e il resto è grigio. Ingrandisco
          // e sposto per mostrare solo la parte pulita. `Transform` cambia
          // solo il disegno, non la misura: va d'accordo con `IntrinsicHeight`.
          ClipRect(
            child: Transform.scale(
              scale: 1.55,
              alignment: const Alignment(-0.05, -0.6),
              child: Image.network(
                url,
                fit: BoxFit.cover,
                alignment: Alignment.topLeft,
                errorBuilder: (_, _, _) => local,
              ),
            ),
          )
        else
          local,
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: <Color>[Color(0x00000000), Color(0x73000000)],
            ),
          ),
        ),
      ],
    );
  }
}

/// "Community" (raid aperto a tutti) oppure il nome della gilda.
class _ScopeBadge extends StatelessWidget {
  const _ScopeBadge({required this.guildName});

  final String? guildName;

  @override
  Widget build(BuildContext context) {
    final AppColors c = context.colors;
    final String? guild = guildName;

    return guild == null
        ? AppBadge.soft(
            label: 'Community',
            color: c.info,
            softColor: c.info.withValues(alpha: 0.15),
            icon: Icons.public,
          )
        : AppBadge.soft(
            label: guild,
            color: c.primary,
            softColor: c.primarySoft,
            icon: Icons.shield,
          );
  }
}

/// "Tu: Accettato" e simili, nel colore dello stato.
class _MyStatus extends StatelessWidget {
  const _MyStatus({required this.status});

  final SignupStatus status;

  @override
  Widget build(BuildContext context) {
    final style = signupStatusStyle(context.colors, status);

    return AppBadge.solid(
      label: 'Tu: ${signupStatusLabel(status)}',
      color: style.color,
      icon: style.icon,
    );
  }
}
