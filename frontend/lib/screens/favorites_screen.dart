import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';
import 'movie_detail_screen.dart';
import 'shell.dart';

class FavoritesScreen extends StatelessWidget {
  const FavoritesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Se recarga cuando cambia el conjunto de favoritos.
    final ids = context.select<AppState, String>((s) => (s.favoriteIds.toList()..sort()).join(','));
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            const LargeTitle('Favoritos'),
            Expanded(
              child: Loader<List<Movie>>(
                key: ValueKey(ids),
                load: context.read<AppState>().favorites,
                loading: GridView.count(
                  crossAxisCount: 2,
                  padding: const EdgeInsets.all(20),
                  childAspectRatio: .55,
                  crossAxisSpacing: 14,
                  children: List.generate(4, (_) => const Skeleton(radius: P.rMd)),
                ),
                isEmpty: (l) => l.isEmpty,
                empty: const EmptyState(
                  icon: CupertinoIcons.heart,
                  title: 'Sin favoritos',
                  message: 'Toca el corazón en una película para guardarla aquí.',
                ),
                builder: (_, list, _) => LayoutBuilder(
                  builder: (context, box) {
                    final cols = box.maxWidth > 700 ? 4 : 2;
                    final w = (box.maxWidth - 40 - (cols - 1) * 14) / cols;
                    return GridView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, tabBarSpace),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 18,
                        mainAxisExtent: w * 1.5 + 62,
                      ),
                      itemCount: list.length,
                      itemBuilder: (_, i) => PosterCard(
                        movie: list[i],
                        width: w,
                        onTap: () => Navigator.of(
                          context,
                          rootNavigator: true,
                        ).push(route(MovieDetailScreen(movieId: list[i].id, preview: list[i]))),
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
