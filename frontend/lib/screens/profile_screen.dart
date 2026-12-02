import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';
import 'admin/admin_screen.dart';
import 'catalog_screens.dart';
import 'notifications_screen.dart';
import 'shell.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _loader = GlobalKey<LoaderState<(Map<String, dynamic>, List<Genre>, List<Cinema>)>>();

  Future<(Map<String, dynamic>, List<Genre>, List<Cinema>)> _load() async {
    final app = context.read<AppState>();
    final r = await Future.wait([app.profile(), app.genres(), app.cinemas()]);
    return (r[0] as Map<String, dynamic>, r[1] as List<Genre>, r[2] as List<Cinema>);
  }

  Future<void> _update(Map<String, Object?> data) async {
    try {
      await context.read<AppState>().updateProfile(data);
      unawaited(_loader.currentState?.reload());
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  Future<void> _editName(String current) async {
    final c = TextEditingController(text: current);
    final name = await showCupertinoDialog<String>(
      context: context,
      builder: (ctx) => CupertinoAlertDialog(
        title: const Text('Tu nombre'),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(controller: c, autofocus: true),
        ),
        actions: [
          CupertinoDialogAction(child: const Text('Cancelar'), onPressed: () => Navigator.pop(ctx)),
          CupertinoDialogAction(
            isDefaultAction: true,
            child: const Text('Guardar'),
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
          ),
        ],
      ),
    );
    if (name != null && name.length >= 2) await _update({'fullName': name});
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppState>().user;
    if (user == null) return const SizedBox();
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Loader<(Map<String, dynamic>, List<Genre>, List<Cinema>)>(
          key: _loader,
          load: _load,
          loading: const ListSkeleton(),
          builder: (_, data, _) {
            final (profile, genres, cinemas) = data;
            final prefs = profile['preferences'] as Map<String, dynamic>;
            final mine = (profile['favoriteGenres'] as List).map((g) => (g as Map)['id'] as int).toSet();
            final stats = profile['stats'] as Map<String, dynamic>;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, tabBarSpace),
              children: [
                const LargeTitle('Perfil'),
                const SizedBox(height: 8),
                Card2(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: P.accent,
                        child: Text(user.initials, style: T.title3.copyWith(color: Colors.white)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(user.fullName, style: T.title3),
                            Text(user.email, style: T.caption),
                            if (user.isAdmin)
                              Text(
                                'Administrador',
                                style: T.caption.copyWith(color: P.accent, fontWeight: FontWeight.w600),
                              ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Editar nombre',
                        onPressed: () => _editName(user.fullName),
                        icon: const Icon(CupertinoIcons.pencil, color: P.label2),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    for (final s in [
                      ('Favoritas', stats['favorites']),
                      ('Reseñas', stats['reviews']),
                      ('Reservas', stats['reservations']),
                    ])
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Card2(
                            child: Column(
                              children: [
                                Text('${s.$2}', style: T.title),
                                Text(s.$1, style: T.caption),
                              ],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (user.isAdmin) ...[
                  const SizedBox(height: 16),
                  PrismButton(
                    'Panel de administración',
                    icon: CupertinoIcons.chart_bar_alt_fill,
                    onPressed: () => Navigator.of(context, rootNavigator: true).push(route(const AdminScreen())),
                  ),
                ],
                _group('Avisos', [
                  _switch(
                    'Estrenos',
                    'Cuando se anuncie una película',
                    prefs['notifyReleases'] == true,
                    (v) => _update({'notifyReleases': v}),
                  ),
                  _switch(
                    'Eventos',
                    'Festivales, preestrenos y maratones',
                    prefs['notifyEvents'] == true,
                    (v) => _update({'notifyEvents': v}),
                  ),
                  _switch(
                    'Promociones',
                    'Descuentos y funciones especiales',
                    prefs['notifyPromotions'] == true,
                    (v) => _update({'notifyPromotions': v}),
                  ),
                  ListTile(
                    title: Text('Ver notificaciones', style: T.body),
                    trailing: const Icon(CupertinoIcons.chevron_right, size: 16, color: P.label2),
                    onTap: () => Navigator.of(context, rootNavigator: true).push(route(const NotificationsScreen())),
                  ),
                ]),
                _group('Cine preferido', [
                  for (final c in cinemas)
                    ListTile(
                      title: Text(c.name, style: T.body),
                      subtitle: Text(c.address, style: T.caption),
                      trailing: prefs['preferredCinemaId'] == c.id
                          ? const Icon(CupertinoIcons.checkmark_alt, color: P.accent)
                          : null,
                      onTap: () => _update({'preferredCinemaId': c.id}),
                    ),
                  ListTile(
                    title: Text('Ver cines y salas', style: T.body),
                    trailing: const Icon(CupertinoIcons.chevron_right, size: 16, color: P.label2),
                    onTap: () => Navigator.of(context, rootNavigator: true).push(route(const CinemasScreen())),
                  ),
                ]),
                const SizedBox(height: 24),
                Text('GÉNEROS FAVORITOS', style: T.overline),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final g in genres)
                      GenreChip(
                        g.name,
                        selected: mine.contains(g.id),
                        onTap: () {
                          final next = {...mine};
                          next.contains(g.id) ? next.remove(g.id) : next.add(g.id);
                          _update({'genreIds': next.toList()});
                        },
                      ),
                  ],
                ),
                const SizedBox(height: 28),
                const _About(),
                const SizedBox(height: 20),
                PrismButton(
                  'Cerrar sesión',
                  kind: BtnKind.destructive,
                  onPressed: () => context.read<AppState>().logout(),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _group(String title, List<Widget> children) => Padding(
    padding: const EdgeInsets.only(top: 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title.toUpperCase(), style: T.overline),
        const SizedBox(height: 8),
        Material(
          color: P.surface,
          borderRadius: BorderRadius.circular(24),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: ListTile.divideTiles(context: context, color: P.separator, tiles: children).toList(),
          ),
        ),
      ],
    ),
  );

  Widget _switch(String title, String sub, bool value, ValueChanged<bool> onChanged) => SwitchListTile.adaptive(
    title: Text(title, style: T.body),
    subtitle: Text(sub, style: T.caption),
    value: value,
    activeTrackColor: P.success,
    onChanged: onChanged,
  );
}

/// Atribución requerida por los términos de uso de la API de TMDB.
class _About extends StatelessWidget {
  const _About();
  @override
  Widget build(BuildContext context) => Card2(
    child: Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(color: const Color(0xFF0D253F), borderRadius: BorderRadius.circular(8)),
          child: Text(
            'TMDB',
            style: T.callout.copyWith(color: const Color(0xFF01B4E4), fontWeight: FontWeight.w800),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Datos e imágenes de películas: The Movie Database (TMDB). Este producto usa la API de TMDB, pero no está avalado ni certificado por TMDB.',
            style: T.caption,
          ),
        ),
      ],
    ),
  );
}
