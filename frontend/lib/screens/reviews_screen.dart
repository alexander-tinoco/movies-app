import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key, required this.movie});
  final Movie movie;
  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  final _loader = GlobalKey<LoaderState<List<Review>>>();
  final _comment = TextEditingController();
  int _rating = 0;
  Review? _mine;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _mine = widget.movie.myReview;
    if (_mine != null) {
      _rating = _mine!.rating;
      _comment.text = _mine!.comment;
    }
  }

  Future<void> _save() async {
    if (_rating == 0) return setState(() => _error = 'Elige una calificación.');
    if (_comment.text.trim().length < 10) {
      return setState(() => _error = 'El comentario debe tener al menos 10 caracteres.');
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().saveReview(
        reviewId: _mine?.id,
        movieId: widget.movie.id,
        rating: _rating,
        comment: _comment.text.trim(),
      );
      if (!mounted) return;
      toast(context, _mine == null ? 'Reseña publicada' : 'Reseña actualizada');
      await _refreshMine();
    } on ApiException catch (e) {
      setState(() => _error = e.fieldErrors.values.firstOrNull ?? e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    try {
      await context.read<AppState>().deleteReview(_mine!.id);
      if (!mounted) return;
      toast(context, 'Reseña eliminada');
      setState(() {
        _mine = null;
        _rating = 0;
        _comment.clear();
      });
      unawaited(_loader.currentState?.reload());
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _refreshMine() async {
    final m = await context.read<AppState>().movie(widget.movie.id);
    if (mounted) setState(() => _mine = m.myReview);
    unawaited(_loader.currentState?.reload());
  }

  @override
  Widget build(BuildContext context) {
    final me = context.read<AppState>().user?.id;
    return Scaffold(
      appBar: AppBar(title: const Text('Reseñas')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          Text(widget.movie.title, style: T.title),
          const SizedBox(height: 16),
          Card2(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(_mine == null ? 'Tu reseña' : 'Editar tu reseña', style: T.headline),
                const SizedBox(height: 6),
                Stars(_rating, size: 30, onChanged: (v) => setState(() => _rating = v)),
                const SizedBox(height: 10),
                TextField(
                  controller: _comment,
                  maxLines: 4,
                  maxLength: 1000,
                  decoration: const InputDecoration(hintText: '¿Qué te pareció? (mínimo 10 caracteres)'),
                ),
                if (_error != null) Text(_error!, style: T.caption.copyWith(color: P.error)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (_mine != null) ...[
                      Expanded(
                        child: PrismButton('Eliminar', kind: BtnKind.destructive, onPressed: _delete),
                      ),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: PrismButton(_mine == null ? 'Publicar' : 'Guardar', loading: _busy, onPressed: _save),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text('LO QUE DICE LA GENTE', style: T.overline),
          const SizedBox(height: 8),
          Loader<List<Review>>(
            key: _loader,
            load: () => context.read<AppState>().reviews(widget.movie.id),
            loading: const ListSkeleton(items: 3, height: 90),
            isEmpty: (l) => l.where((r) => r.userId != me).isEmpty,
            empty: const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(child: Text('Aún no hay reseñas de otras personas.')),
            ),
            builder: (_, list, _) => Column(
              children: [
                for (final r in list.where((r) => r.userId != me))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Card2(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: P.bg,
                                child: Text((r.author ?? '?').substring(0, 1), style: T.callout),
                              ),
                              const SizedBox(width: 10),
                              Expanded(child: Text(r.author ?? 'Usuario', style: T.callout)),
                              Text(relative(r.createdAt), style: T.caption),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Stars(r.rating, size: 14),
                          const SizedBox(height: 6),
                          Text(r.comment, style: T.body.copyWith(fontSize: 15)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
