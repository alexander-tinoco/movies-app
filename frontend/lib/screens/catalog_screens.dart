import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';
import 'movie_detail_screen.dart';
import 'shell.dart';

Future<void> openTrailer(BuildContext context, String? url) async {
  if (url == null || !await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication)) {
    if (context.mounted) toast(context, 'No se pudo abrir el tráiler.', error: true);
  }
}

// ── Próximos estrenos con cuenta regresiva ────────────────

class UpcomingScreen extends StatelessWidget {
  const UpcomingScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Próximos estrenos')),
    body: Loader<Paged<Movie>>(
      load: context.read<AppState>().upcoming,
      loading: const ListSkeleton(height: 220),
      isEmpty: (p) => p.items.isEmpty,
      empty: const EmptyState(
        icon: CupertinoIcons.calendar,
        title: 'Sin estrenos',
        message: 'Pronto anunciaremos nuevas películas.',
      ),
      builder: (_, page, _) => ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, tabBarSpace),
        itemCount: page.items.length,
        separatorBuilder: (_, _) => const SizedBox(height: 16),
        itemBuilder: (_, i) => _UpcomingCard(movie: page.items[i]),
      ),
    ),
  );
}

class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.movie});
  final Movie movie;

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () =>
        Navigator.of(context, rootNavigator: true).push(route(MovieDetailScreen(movieId: movie.id, preview: movie))),
    child: SizedBox(
      height: 240,
      child: PosterArt(
        palette: movie.artPalette,
        imageUrl: movie.backdropUrl ?? movie.posterUrl,
        seed: movie.id,
        radius: P.rLg,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Colors.black.withValues(alpha: 0), Colors.black.withValues(alpha: 0.55)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Glass(
                clear: true,
                radius: 12,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: Text(
                  movie.releaseDate == null ? 'Próximamente' : 'Estreno · ${dayLong(movie.releaseDate!)}',
                  style: T.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              Text(movie.title, style: T.title.copyWith(color: Colors.white)),
              const SizedBox(height: 10),
              Row(
                children: [
                  if (movie.releaseDate != null) Expanded(child: Countdown(target: movie.releaseDate!)),
                  if (movie.trailerUrl != null)
                    GlassIconButton(
                      icon: CupertinoIcons.play_fill,
                      clear: true,
                      semantic: 'Ver tráiler',
                      onTap: () => openTrailer(context, movie.trailerUrl),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Cuenta regresiva en vivo (días, horas, minutos, segundos) hasta la medianoche del estreno.
class Countdown extends StatefulWidget {
  const Countdown({super.key, required this.target, this.dark = true});
  final DateTime target;
  final bool dark;
  @override
  State<Countdown> createState() => _CountdownState();
}

class _CountdownState extends State<Countdown> {
  late Timer _t;
  Duration _left = Duration.zero;

  void _tick() {
    final local = DateTime(widget.target.year, widget.target.month, widget.target.day);
    final d = local.difference(DateTime.now());
    setState(() => _left = d.isNegative ? Duration.zero : d);
  }

  @override
  void initState() {
    super.initState();
    _tick();
    _t = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.dark ? Colors.white : P.label;
    Widget unit(int v, String l) => Padding(
      padding: const EdgeInsets.only(right: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            v.toString().padLeft(2, '0'),
            style: T.title3.copyWith(color: color, fontFeatures: const [FontFeature.tabularFigures()]),
          ),
          Text(l, style: T.caption.copyWith(color: color.withValues(alpha: 0.75), fontSize: 11)),
        ],
      ),
    );
    return Semantics(
      label: 'Faltan ${_left.inDays} días',
      child: Row(
        children: [
          unit(_left.inDays, 'días'),
          unit(_left.inHours % 24, 'horas'),
          unit(_left.inMinutes % 60, 'min'),
          unit(_left.inSeconds % 60, 'seg'),
        ],
      ),
    );
  }
}

// ── Eventos ───────────────────────────────────────────────

class EventsScreen extends StatefulWidget {
  const EventsScreen({super.key});
  @override
  State<EventsScreen> createState() => _EventsScreenState();
}

class _EventsScreenState extends State<EventsScreen> {
  String? _type;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Eventos')),
    body: Column(
      children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
            children: [
              GenreChip('Todos', selected: _type == null, onTap: () => setState(() => _type = null)),
              for (final e in EventItem.typeLabels.entries) ...[
                const SizedBox(width: 8),
                GenreChip(e.value, selected: _type == e.key, onTap: () => setState(() => _type = e.key)),
              ],
            ],
          ),
        ),
        Expanded(
          child: Loader<List<EventItem>>(
            key: ValueKey(_type),
            load: () => context.read<AppState>().events(type: _type),
            loading: const ListSkeleton(height: 170),
            isEmpty: (l) => l.isEmpty,
            empty: const EmptyState(
              icon: CupertinoIcons.sparkles,
              title: 'Sin eventos',
              message: 'No hay eventos de este tipo por ahora.',
            ),
            builder: (_, list, _) => ListView.separated(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, tabBarSpace),
              itemCount: list.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => EventCard(event: list[i]),
            ),
          ),
        ),
      ],
    ),
  );
}

class EventCard extends StatelessWidget {
  const EventCard({super.key, required this.event, this.compact = false});
  final EventItem event;
  final bool compact;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: compact ? 170 : 200,
    child: PosterArt(
      palette: event.artPalette,
      imageUrl: event.imageUrl,
      seed: event.id,
      radius: 24,
      child: Container(
        padding: const EdgeInsets.all(16),
        color: Colors.black.withValues(alpha: 0.35),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Glass(
              clear: true,
              radius: 10,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              child: Text(event.typeLabel.toUpperCase(), style: T.overline.copyWith(color: Colors.white)),
            ),
            const Spacer(),
            Text(
              event.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: T.title3.copyWith(color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              '${dateTimeLong(event.startsAt)}${event.cinema != null ? ' · ${event.cinema}' : ''}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.caption.copyWith(color: Colors.white.withValues(alpha: 0.85)),
            ),
            if (!compact) ...[
              const SizedBox(height: 6),
              Text(
                event.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: T.caption.copyWith(color: Colors.white.withValues(alpha: 0.85)),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

// ── Cines con ubicación simulada ──────────────────────────

class CinemasScreen extends StatelessWidget {
  const CinemasScreen({super.key});

  /// Ubicación simulada del usuario (Plaza de Armas, Durango).
  static const userLat = 24.0249, userLng = -104.6576;

  static double distanceKm(double lat, double lng) {
    const r = 6371.0;
    double rad(double d) => d * math.pi / 180;
    final dLat = rad(lat - userLat), dLng = rad(lng - userLng);
    final a =
        math.pow(math.sin(dLat / 2), 2) + math.cos(rad(userLat)) * math.cos(rad(lat)) * math.pow(math.sin(dLng / 2), 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Cines y salas')),
    body: Loader<List<Cinema>>(
      load: context.read<AppState>().cinemas,
      loading: const ListSkeleton(height: 140),
      builder: (_, cinemas, _) {
        final sorted = [...cinemas]
          ..sort((a, b) => distanceKm(a.latitude, a.longitude).compareTo(distanceKm(b.latitude, b.longitude)));
        return ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, tabBarSpace),
          children: [
            _SimulatedMap(cinemas: sorted),
            const SizedBox(height: 8),
            Text('Ubicación simulada: centro de Durango', style: T.caption, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            for (final c in sorted) ...[
              Card2(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(c.name, style: T.headline)),
                        Text(
                          '${distanceKm(c.latitude, c.longitude).toStringAsFixed(1)} km',
                          style: T.callout.copyWith(color: P.accent),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text('${c.address}, ${c.city}', style: T.caption),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        for (final r in c.rooms)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: P.bg, borderRadius: BorderRadius.circular(10)),
                            child: Text(
                              '${r.name} · ${r.format} · ${r.capacity}',
                              style: T.caption.copyWith(color: P.label),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
          ],
        );
      },
    ),
  );
}

class _SimulatedMap extends StatelessWidget {
  const _SimulatedMap({required this.cinemas});
  final List<Cinema> cinemas;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(24),
    child: AspectRatio(
      aspectRatio: 1.4,
      child: LayoutBuilder(
        builder: (context, box) {
          const minLat = 24.015, maxLat = 24.052, minLng = -104.678, maxLng = -104.640;
          Offset pos(double lat, double lng) => Offset(
            (lng - minLng) / (maxLng - minLng) * box.maxWidth,
            (1 - (lat - minLat) / (maxLat - minLat)) * box.maxHeight,
          );
          final me = pos(CinemasScreen.userLat, CinemasScreen.userLng);
          return Stack(
            children: [
              Positioned.fill(child: CustomPaint(painter: _MapPainter())),
              Positioned(
                left: me.dx - 9,
                top: me.dy - 9,
                child: Container(
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A84FF),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white, width: 3),
                    boxShadow: P.softShadow,
                  ),
                ),
              ),
              for (final c in cinemas)
                Positioned(
                  left: pos(c.latitude, c.longitude).dx - 60,
                  top: pos(c.latitude, c.longitude).dy - 40,
                  width: 120,
                  child: Column(
                    children: [
                      Glass(
                        radius: 10,
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(
                          c.name,
                          style: T.caption.copyWith(color: P.label, fontWeight: FontWeight.w600),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          color: P.graphite,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    ),
  );
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = const Color(0xFFE9EEF0));
    final park = Paint()..color = const Color(0xFFD5E8D4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s.width * .62, s.height * .1, s.width * .22, s.height * .25),
        const Radius.circular(18),
      ),
      park,
    );
    final road = Paint()
      ..color = Colors.white
      ..strokeWidth = 10
      ..strokeCap = StrokeCap.round;
    final minor = Paint()
      ..color = Colors.white.withValues(alpha: 0.8)
      ..strokeWidth = 4;
    for (var i = 1; i < 8; i++) {
      canvas.drawLine(Offset(0, s.height * i / 8), Offset(s.width, s.height * i / 8), minor);
      canvas.drawLine(Offset(s.width * i / 8, 0), Offset(s.width * i / 8, s.height), minor);
    }
    canvas.drawLine(Offset(0, s.height * .78), Offset(s.width, s.height * .55), road);
    canvas.drawLine(Offset(s.width * .3, s.height), Offset(s.width * .55, 0), road);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
