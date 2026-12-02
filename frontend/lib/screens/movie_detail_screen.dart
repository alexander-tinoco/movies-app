import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';
import 'booking_screens.dart';
import 'catalog_screens.dart';
import 'reviews_screen.dart';

/// Detalle de película en modo oscuro sobre el arte del póster.
class MovieDetailScreen extends StatefulWidget {
  const MovieDetailScreen({super.key, required this.movieId, this.preview});
  final int movieId;
  final Movie? preview;
  @override
  State<MovieDetailScreen> createState() => _MovieDetailScreenState();
}

class _MovieDetailScreenState extends State<MovieDetailScreen> {
  final _loader = GlobalKey<LoaderState<Movie>>();

  Future<void> _toggleFav(Movie m) async {
    final app = context.read<AppState>();
    final adding = !app.favoriteIds.contains(m.id);
    try {
      await app.toggleFavorite(m.id);
      if (mounted) toast(context, adding ? 'Agregada a favoritos' : 'Quitada de favoritos');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Loader<Movie>(
      key: _loader,
      load: () => context.read<AppState>().movie(widget.movieId),
      loading: const Center(child: CupertinoActivityIndicator(color: Colors.white, radius: 14)),
      builder: (context, m, reload) => _body(m, reload),
    ),
  );

  Widget _body(Movie m, Future<void> Function() reload) {
    final fav = context.watch<AppState>().favoriteIds.contains(m.id);
    final top = MediaQuery.paddingOf(context).top;
    final white70 = Colors.white.withValues(alpha: 0.7);
    return Stack(
      children: [
        CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: SizedBox(
                height: 520,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    PosterArt(palette: m.artPalette, imageUrl: m.posterUrl, seed: m.id, radius: 0),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: [0.35, 1],
                          colors: [Color(0x00000000), Color(0xFF000000)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 20,
                      right: 20,
                      bottom: 12,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (m.isUpcoming)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Glass(
                                clear: true,
                                radius: 10,
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                child: Text('PRÓXIMAMENTE', style: T.overline.copyWith(color: Colors.white)),
                              ),
                            ),
                          Text(m.title, style: T.display.copyWith(color: Colors.white, fontSize: 40, height: 1.05)),
                          const SizedBox(height: 10),
                          Text(
                            [
                              m.classification,
                              duration(m.durationMinutes),
                              m.genreLine,
                              if (m.releaseDate != null) '${m.releaseDate!.year}',
                            ].join(' · '),
                            style: T.callout.copyWith(color: white70),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
              sliver: SliverList.list(
                children: [
                  if (m.ratingsCount > 0)
                    GestureDetector(
                      onTap: () => _openReviews(m, reload),
                      child: Row(
                        children: [
                          Stars(m.ratingAvg, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            '${m.ratingAvg.toStringAsFixed(1)} · ${m.ratingsCount} reseñas',
                            style: T.callout.copyWith(color: white70),
                          ),
                          const Icon(CupertinoIcons.chevron_right, size: 14, color: Colors.white54),
                        ],
                      ),
                    ),
                  if (m.tmdbVote > 0) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF01B4E4).withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'TMDB ${m.tmdbVote.toStringAsFixed(1)}',
                            style: T.caption.copyWith(color: const Color(0xFF7FDBF5), fontWeight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text('Calificación del público en TMDB', style: T.caption.copyWith(color: white70)),
                      ],
                    ),
                  ],
                  if (m.tagline != null) ...[
                    const SizedBox(height: 18),
                    Text(
                      '“${m.tagline}”',
                      style: T.headline.copyWith(color: Colors.white, fontStyle: FontStyle.italic),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(m.synopsis, style: T.body.copyWith(color: Colors.white.withValues(alpha: 0.9))),
                  if (m.director != null || m.originalTitle != null) ...[
                    const SizedBox(height: 16),
                    if (m.director != null) Text('Dirección: ${m.director}', style: T.callout.copyWith(color: white70)),
                    if (m.originalTitle != null)
                      Text('Título original: ${m.originalTitle}', style: T.callout.copyWith(color: white70)),
                  ],
                  if (m.cast.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text('REPARTO', style: T.overline.copyWith(color: white70)),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 128,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: m.cast.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 12),
                        itemBuilder: (_, i) => _CastTile(member: m.cast[i]),
                      ),
                    ),
                  ],
                  const SizedBox(height: 24),
                  if (m.isUpcoming && m.releaseDate != null) ...[
                    Text('ESTRENO EN', style: T.overline.copyWith(color: white70)),
                    const SizedBox(height: 8),
                    Countdown(target: m.releaseDate!),
                    const SizedBox(height: 24),
                  ],
                  if (m.trailerUrl != null)
                    PrismButton(
                      'Ver tráiler',
                      kind: BtnKind.glass,
                      icon: CupertinoIcons.play_fill,
                      onPressed: () => openTrailer(context, m.trailerUrl),
                    ),
                  const SizedBox(height: 12),
                  if (!m.isUpcoming)
                    PrismButton(
                      m.myReview == null ? 'Escribir reseña' : 'Editar mi reseña',
                      kind: BtnKind.glass,
                      icon: CupertinoIcons.star,
                      onPressed: () => _openReviews(m, reload),
                    ),
                ],
              ),
            ),
          ],
        ),
        Positioned(
          top: top + 8,
          left: 16,
          right: 16,
          child: Row(
            children: [
              GlassIconButton(
                icon: CupertinoIcons.chevron_left,
                clear: true,
                semantic: 'Atrás',
                onTap: () => Navigator.of(context).pop(),
              ),
              const Spacer(),
              GlassIconButton(
                icon: fav ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                clear: true,
                color: fav ? const Color(0xFFFF6B81) : Colors.white,
                semantic: fav ? 'Quitar de favoritos' : 'Agregar a favoritos',
                onTap: () => _toggleFav(m),
              ),
            ],
          ),
        ),
        if (!m.isUpcoming)
          Positioned(
            left: 16,
            right: 16,
            bottom: 16 + MediaQuery.paddingOf(context).bottom,
            child: Glass(
              dark: true,
              radius: P.rPill,
              padding: const EdgeInsets.all(8),
              child: PrismButton(
                'Comprar boletos',
                kind: BtnKind.accent,
                icon: CupertinoIcons.ticket,
                onPressed: () => Navigator.of(context, rootNavigator: true).push(route(ShowtimesScreen(movie: m))),
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _openReviews(Movie m, Future<void> Function() reload) async {
    await Navigator.of(context, rootNavigator: true).push(route(ReviewsScreen(movie: m)));
    await reload();
  }
}

class _CastTile extends StatelessWidget {
  const _CastTile({required this.member});
  final CastMember member;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 76,
    child: Column(
      children: [
        ClipOval(
          child: SizedBox(
            width: 64,
            height: 64,
            child: member.profileUrl == null
                ? Container(
                    color: Colors.white12,
                    child: const Icon(CupertinoIcons.person_fill, color: Colors.white38),
                  )
                : Image.network(
                    member.profileUrl!,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Container(color: Colors.white12),
                  ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          member.name,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
          style: T.caption.copyWith(color: Colors.white, fontSize: 11.5),
        ),
        if (member.character != null)
          Text(
            member.character!,
            maxLines: 1,
            textAlign: TextAlign.center,
            overflow: TextOverflow.ellipsis,
            style: T.caption.copyWith(color: Colors.white54, fontSize: 10.5),
          ),
      ],
    ),
  );
}
