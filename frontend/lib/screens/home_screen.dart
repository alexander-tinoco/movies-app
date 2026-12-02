import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';
import 'catalog_screens.dart';
import 'movie_detail_screen.dart';
import 'notifications_screen.dart';
import 'shell.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  String? _genre;
  List<Genre> _genres = [];
  Key _nowKey = UniqueKey();
  Key _restKey = UniqueKey();

  @override
  void initState() {
    super.initState();
    context.read<AppState>().genres().then((g) => mounted ? setState(() => _genres = g) : null).catchError((_) => null);
  }

  Future<void> _refresh() async {
    setState(() {
      _nowKey = UniqueKey();
      _restKey = UniqueKey();
    });
    await context.read<AppState>().refreshBadges();
  }

  void _open(Movie m) =>
      Navigator.of(context, rootNavigator: true).push(route(MovieDetailScreen(movieId: m.id, preview: m)));

  @override
  Widget build(BuildContext context) {
    final app = context.read<AppState>();
    final name = context.watch<AppState>().user?.fullName.split(' ').first ?? '';
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            padding: const EdgeInsets.only(bottom: tabBarSpace),
            children: [
              LargeTitle(
                'Prism.',
                subtitle: 'Hola, $name',
                trailing: BellButton(
                  onTap: () => Navigator.of(context, rootNavigator: true).push(route(const NotificationsScreen())),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
                  children: [
                    GenreChip('Todos', selected: _genre == null, onTap: () => setState(() => _genre = null)),
                    for (final g in _genres) ...[
                      const SizedBox(width: 8),
                      GenreChip(g.name, selected: _genre == g.slug, onTap: () => setState(() => _genre = g.slug)),
                    ],
                  ],
                ),
              ),
              const SectionHeader('En cartelera'),
              Loader<Paged<Movie>>(
                key: ValueKey('$_nowKey$_genre'),
                load: () => app.nowShowing(genre: _genre),
                loading: const PosterRowSkeleton(),
                isEmpty: (p) => p.items.isEmpty,
                empty: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: EmptyState(
                    icon: CupertinoIcons.film,
                    title: 'Sin funciones',
                    message: 'No hay películas de este género en cartelera.',
                  ),
                ),
                builder: (_, page, _) => SizedBox(
                  height: 330,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: page.items.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 14),
                    itemBuilder: (_, i) =>
                        PosterCard(movie: page.items[i], width: 170, onTap: () => _open(page.items[i])),
                  ),
                ),
              ),
              SectionHeader(
                'Próximamente',
                action: 'Ver todo',
                onAction: () => Navigator.of(context, rootNavigator: true).push(route(const UpcomingScreen())),
              ),
              Loader<Paged<Movie>>(
                key: _restKey,
                load: app.upcoming,
                loading: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Skeleton(height: 120, radius: 24),
                ),
                builder: (_, page, _) => Column(
                  children: [
                    for (final m in page.items.take(2))
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: Card2(
                          padding: const EdgeInsets.all(12),
                          onTap: () => _open(m),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 64,
                                height: 96,
                                child: PosterArt(palette: m.artPalette, imageUrl: m.posterUrl, seed: m.id, radius: 14),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.title, style: T.headline),
                                    const SizedBox(height: 4),
                                    Text(
                                      '${m.genreLine} · ${m.classification}',
                                      style: T.caption,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 10),
                                    Text(
                                      m.releaseDate == null ? '' : 'Estreno ${dayLong(m.releaseDate!)}',
                                      style: T.caption,
                                    ),
                                  ],
                                ),
                              ),
                              _DaysBadge(days: m.daysUntilRelease ?? 0),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SectionHeader(
                'Eventos',
                action: 'Ver todo',
                onAction: () => Navigator.of(context, rootNavigator: true).push(route(const EventsScreen())),
              ),
              Loader<List<EventItem>>(
                key: ValueKey('ev$_restKey'),
                load: app.events,
                loading: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20),
                  child: Skeleton(height: 150, radius: 24),
                ),
                builder: (_, events, _) => SizedBox(
                  height: 170,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: events.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (_, i) => SizedBox(width: 280, child: EventCard(event: events[i], compact: true)),
                  ),
                ),
              ),
              const SectionHeader('Cines'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Card2(
                  onTap: () => Navigator.of(context, rootNavigator: true).push(route(const CinemasScreen())),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: P.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(CupertinoIcons.location_solid, color: P.accent),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Cines y salas', style: T.headline),
                            Text('Ubicaciones, formatos y funciones', style: T.caption),
                          ],
                        ),
                      ),
                      const Icon(CupertinoIcons.chevron_right, color: P.label2, size: 18),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DaysBadge extends StatelessWidget {
  const _DaysBadge({required this.days});
  final int days;
  @override
  Widget build(BuildContext context) => Container(
    width: 64,
    padding: const EdgeInsets.symmetric(vertical: 10),
    decoration: BoxDecoration(color: P.bg, borderRadius: BorderRadius.circular(16)),
    child: Column(
      children: [
        Text('$days', style: T.title.copyWith(height: 1)),
        Text(days == 1 ? 'día' : 'días', style: T.caption),
      ],
    ),
  );
}
