import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/prism.dart';

/// Busca películas en TMDB (a través de la API de Prism) y las importa al catálogo.
class TmdbImportScreen extends StatefulWidget {
  const TmdbImportScreen({super.key});
  @override
  State<TmdbImportScreen> createState() => _TmdbImportScreenState();
}

class _TmdbImportScreenState extends State<TmdbImportScreen> {
  Timer? _debounce;
  String _q = '';
  final Set<int> _busy = {};
  bool _changed = false;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Api get _api => context.read<AppState>().api;

  Future<List<Map<String, dynamic>>> _search() async =>
      ((await _api.get('/admin/tmdb/search', {'q': _q}))['data'] as List).cast<Map<String, dynamic>>();

  Future<void> _import(Map<String, dynamic> m) async {
    setState(() => _busy.add(m['tmdbId'] as int));
    try {
      await _api.post('/admin/movies/import-tmdb', {'tmdbId': m['tmdbId']});
      if (!mounted) return;
      setState(() {
        m['imported'] = true;
        _changed = true;
      });
      toast(context, '${m['title']} importada');
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy.remove(m['tmdbId']));
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: false,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) Navigator.of(context).pop(_changed);
    },
    child: Scaffold(
      appBar: AppBar(title: const Text('Importar de TMDB')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: TextField(
              autofocus: true,
              decoration: const InputDecoration(
                hintText: 'Título de la película',
                prefixIcon: Icon(CupertinoIcons.search),
              ),
              onChanged: (v) {
                _debounce?.cancel();
                _debounce = Timer(const Duration(milliseconds: 400), () => setState(() => _q = v.trim()));
              },
            ),
          ),
          Expanded(
            child: _q.length < 2
                ? const EmptyState(
                    icon: CupertinoIcons.film,
                    title: 'Busca en TMDB',
                    message: 'Escribe al menos 2 letras para buscar en The Movie Database.',
                  )
                : Loader<List<Map<String, dynamic>>>(
                    key: ValueKey(_q),
                    load: _search,
                    loading: const ListSkeleton(height: 90),
                    isEmpty: (l) => l.isEmpty,
                    empty: const EmptyState(
                      icon: CupertinoIcons.film,
                      title: 'Sin resultados',
                      message: 'TMDB no encontró películas con ese título.',
                    ),
                    builder: (_, list, _) => ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 40),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) {
                        final m = list[i];
                        final imported = m['imported'] == true;
                        return Card2(
                          padding: const EdgeInsets.all(10),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 48,
                                height: 72,
                                child: PosterArt(
                                  imageUrl: m['posterUrl'] as String?,
                                  seed: m['tmdbId'] as int,
                                  radius: 10,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      m['title'] as String,
                                      style: T.headline,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    Text(
                                      (m['releaseDate'] as String?)?.substring(0, 4) ?? 'Sin fecha',
                                      style: T.caption,
                                    ),
                                  ],
                                ),
                              ),
                              imported
                                  ? const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: Icon(CupertinoIcons.checkmark_alt_circle_fill, color: P.success),
                                    )
                                  : PrismButton(
                                      'Importar',
                                      expand: false,
                                      loading: _busy.contains(m['tmdbId']),
                                      onPressed: () => _import(m),
                                    ),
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
