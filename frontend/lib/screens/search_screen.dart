import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';
import 'movie_detail_screen.dart';
import 'shell.dart';

/// Catálogo y búsqueda por título, año y género.
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _q = TextEditingController();
  Timer? _debounce;
  String _query = '';
  String? _genre;
  int? _year;
  String _sort = 'popularity';
  List<Genre> _genres = [];

  @override
  void initState() {
    super.initState();
    context.read<AppState>().genres().then((g) => mounted ? setState(() => _genres = g) : null).catchError((_) => null);
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String v) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => setState(() => _query = v.trim()));
  }

  Future<void> _filters() async {
    final years = List.generate(6, (i) => DateTime.now().year + 1 - i);
    await showModalBottomSheet(
      context: context,
      backgroundColor: P.bg,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
      builder: (c) => StatefulBuilder(
        builder: (c, set) => Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Filtros', style: T.title3),
              const SizedBox(height: 16),
              Text('AÑO DE ESTRENO', style: T.overline),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  GenreChip(
                    'Cualquiera',
                    selected: _year == null,
                    onTap: () => set(() => setState(() => _year = null)),
                  ),
                  for (final y in years)
                    GenreChip('$y', selected: _year == y, onTap: () => set(() => setState(() => _year = y))),
                ],
              ),
              const SizedBox(height: 20),
              Text('ORDENAR POR', style: T.overline),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in const [
                    ('popularity', 'Popularidad'),
                    ('rating', 'Calificación'),
                    ('release', 'Estreno'),
                    ('title', 'Título'),
                  ])
                    GenreChip(s.$2, selected: _sort == s.$1, onTap: () => set(() => setState(() => _sort = s.$1))),
                ],
              ),
              const SizedBox(height: 24),
              PrismButton('Ver resultados', onPressed: () => Navigator.pop(c)),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtersOn = _year != null || _sort != 'popularity';
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const LargeTitle('Buscar'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _q,
                      onChanged: _onChanged,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Películas, por título',
                        prefixIcon: const Icon(CupertinoIcons.search, color: P.label2),
                        suffixIcon: _q.text.isEmpty
                            ? null
                            : IconButton(
                                tooltip: 'Borrar',
                                icon: const Icon(CupertinoIcons.clear_circled_solid, color: P.label2),
                                onPressed: () {
                                  _q.clear();
                                  setState(() => _query = '');
                                },
                              ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(P.rPill),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(P.rPill),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Stack(
                    children: [
                      GlassIconButton(icon: CupertinoIcons.slider_horizontal_3, onTap: _filters, semantic: 'Filtros'),
                      if (filtersOn)
                        const Positioned(right: 4, top: 4, child: CircleAvatar(radius: 4, backgroundColor: P.accent)),
                    ],
                  ),
                ],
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
            const SizedBox(height: 8),
            Expanded(
              child: Loader<Paged<Movie>>(
                key: ValueKey('$_query|$_genre|$_year|$_sort'),
                load: () => context.read<AppState>().search(q: _query, genre: _genre, year: _year, sort: _sort),
                loading: const ListSkeleton(height: 110),
                isEmpty: (p) => p.items.isEmpty,
                empty: EmptyState(
                  icon: CupertinoIcons.film,
                  title: 'Sin resultados',
                  message: _query.isEmpty
                      ? 'Prueba con otro género o año.'
                      : 'No encontramos “$_query”. Revisa la ortografía o prueba otro filtro.',
                ),
                builder: (_, page, _) => ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, tabBarSpace),
                  itemCount: page.items.length + 1,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (_, i) {
                    if (i == 0) {
                      return Text('${page.total} ${page.total == 1 ? 'película' : 'películas'}', style: T.caption);
                    }
                    final m = page.items[i - 1];
                    return Card2(
                      padding: const EdgeInsets.all(10),
                      onTap: () => Navigator.of(
                        context,
                        rootNavigator: true,
                      ).push(route(MovieDetailScreen(movieId: m.id, preview: m))),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 60,
                            height: 90,
                            child: PosterArt(palette: m.artPalette, imageUrl: m.posterUrl, seed: m.id, radius: 12),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(m.title, style: T.headline, maxLines: 2, overflow: TextOverflow.ellipsis),
                                const SizedBox(height: 2),
                                Text(
                                  '${m.releaseDate?.year ?? ''} · ${m.classification} · ${m.genreLine}',
                                  style: T.caption,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                if (m.isUpcoming)
                                  Text(
                                    'Próximamente',
                                    style: T.caption.copyWith(color: P.accent, fontWeight: FontWeight.w600),
                                  )
                                else if (m.ratingsCount > 0)
                                  Row(
                                    children: [
                                      Stars(m.ratingAvg, size: 13),
                                      const SizedBox(width: 6),
                                      Text(m.ratingAvg.toStringAsFixed(1), style: T.caption),
                                    ],
                                  ),
                              ],
                            ),
                          ),
                          const Icon(CupertinoIcons.chevron_right, size: 16, color: P.label2),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
