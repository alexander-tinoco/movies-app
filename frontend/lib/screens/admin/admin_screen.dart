import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/prism.dart';
import 'admin_forms.dart';
import 'tmdb_import_screen.dart';
import 'validate_ticket_screen.dart';

/// Panel de administración: KPIs, gráfica de reservas y gestión de catálogo.
class AdminScreen extends StatefulWidget {
  const AdminScreen({super.key});
  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
  int _tab = 0;
  Key _listKey = UniqueKey();
  Key _statsKey = UniqueKey();

  Api get _api => context.read<AppState>().api;

  void _refresh() => setState(() {
    _listKey = UniqueKey();
    _statsKey = UniqueKey();
  });

  Future<void> _edit(Widget form) async {
    final changed = await Navigator.of(context, rootNavigator: true).push<bool>(route(form));
    if (changed == true) _refresh();
  }

  Future<void> _delete(String path, String what) async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: Text('¿Eliminar $what?'),
        content: const Text('Esta acción no se puede deshacer.'),
        actions: [
          CupertinoDialogAction(child: const Text('Cancelar'), onPressed: () => Navigator.pop(c, false)),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Eliminar'),
            onPressed: () => Navigator.pop(c, true),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      final res = await _api.delete(path);
      if (mounted) toast(context, res is Map && res['archived'] == true ? 'Tenía reservas: se archivó' : 'Eliminado');
      _refresh();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  bool _syncing = false;

  Future<void> _sync() async {
    setState(() => _syncing = true);
    try {
      final s = (await _api.post('/admin/tmdb/sync'))['data'] as Map<String, dynamic>;
      if (mounted) {
        toast(
          context,
          'TMDB: ${s['nowShowing']} en cartelera, ${s['upcoming']} próximas, ${s['created']} nuevas, ${s['showtimesCreated']} funciones',
        );
      }
      _refresh();
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Administración'),
      actions: [
        IconButton(
          tooltip: 'Validar boleto',
          icon: const Icon(CupertinoIcons.qrcode_viewfinder),
          onPressed: () => Navigator.of(context, rootNavigator: true).push(route(const ValidateTicketScreen())),
        ),
      ],
    ),
    floatingActionButton: FloatingActionButton(
      backgroundColor: P.graphite,
      foregroundColor: Colors.white,
      tooltip: 'Agregar',
      shape: const CircleBorder(),
      onPressed: () => _edit(switch (_tab) {
        0 => const MovieForm(),
        1 => const EventForm(),
        2 => const ShowtimeForm(),
        _ => const RoomForm(),
      }),
      child: const Icon(CupertinoIcons.plus),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
      children: [
        Loader<Map<String, dynamic>>(
          key: _statsKey,
          load: () async => (await _api.get('/admin/stats'))['data'] as Map<String, dynamic>,
          loading: const Skeleton(height: 260, radius: 24),
          builder: (_, s, _) => _Stats(s: s),
        ),
        const SizedBox(height: 16),
        PrismButton(
          'Validar boleto en la entrada',
          kind: BtnKind.accent,
          icon: CupertinoIcons.qrcode_viewfinder,
          onPressed: () => Navigator.of(context, rootNavigator: true).push(route(const ValidateTicketScreen())),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: PrismButton(
                'Sincronizar',
                kind: BtnKind.secondary,
                icon: CupertinoIcons.arrow_2_circlepath,
                loading: _syncing,
                onPressed: _sync,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: PrismButton(
                'Importar',
                kind: BtnKind.secondary,
                icon: CupertinoIcons.cloud_download,
                onPressed: () => _edit(const TmdbImportScreen()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        CupertinoSlidingSegmentedControl<int>(
          groupValue: _tab,
          backgroundColor: const Color(0xFFE3E3E8),
          onValueChanged: (v) => setState(() => _tab = v ?? 0),
          children: const {0: Text('Películas'), 1: Text('Eventos'), 2: Text('Funciones'), 3: Text('Salas')},
        ),
        const SizedBox(height: 12),
        KeyedSubtree(key: ValueKey('$_tab$_listKey'), child: _list()),
      ],
    ),
  );

  Widget _list() => switch (_tab) {
    0 => Loader<List<Movie>>(
      load: () async => ((await _api.get('/admin/movies'))['data'] as List)
          .map((m) => Movie.fromJson(m as Map<String, dynamic>))
          .toList(),
      loading: const ListSkeleton(items: 3),
      builder: (_, list, _) => Column(
        children: [
          for (final m in list)
            _AdminRow(
              leading: SizedBox(
                width: 40,
                height: 60,
                child: PosterArt(palette: m.artPalette, imageUrl: m.posterUrl, seed: m.id, radius: 8),
              ),
              title: m.title,
              subtitle: '${_statusLabel(m.status)} · ${m.classification} · ${duration(m.durationMinutes)}',
              onEdit: () => _edit(MovieForm(movie: m)),
              onDelete: () => _delete('/admin/movies/${m.id}', 'la película'),
            ),
        ],
      ),
    ),
    1 => Loader<List<EventItem>>(
      load: context.read<AppState>().events,
      loading: const ListSkeleton(items: 3),
      isEmpty: (l) => l.isEmpty,
      empty: const Padding(padding: EdgeInsets.all(24), child: Text('Sin eventos próximos.')),
      builder: (_, list, _) => Column(
        children: [
          for (final e in list)
            _AdminRow(
              leading: const _IconBox(CupertinoIcons.sparkles),
              title: e.title,
              subtitle: '${e.typeLabel} · ${dateTimeLong(e.startsAt)}',
              onEdit: () => _edit(EventForm(event: e)),
              onDelete: () => _delete('/admin/events/${e.id}', 'el evento'),
            ),
        ],
      ),
    ),
    2 => Loader<List<Showtime>>(
      load: context.read<AppState>().showtimes,
      loading: const ListSkeleton(items: 3),
      builder: (_, list, _) => Column(
        children: [
          for (final s in list.take(60))
            _AdminRow(
              leading: const _IconBox(CupertinoIcons.clock),
              title: '${s.movie?.title ?? ''} · ${hhmm(s.startsAt)}',
              subtitle:
                  '${dayShort(s.startsAt)} · ${s.room?.cinema?.name ?? ''} ${s.room?.name ?? ''} · ${s.availableSeats}/${s.capacity}',
              onEdit: () => _edit(ShowtimeForm(showtime: s)),
              onDelete: () => _delete('/admin/showtimes/${s.id}', 'la función'),
            ),
        ],
      ),
    ),
    _ => Loader<List<Room>>(
      load: () async => ((await _api.get('/admin/rooms'))['data'] as List)
          .map((r) => Room.fromJson(r as Map<String, dynamic>))
          .toList(),
      loading: const ListSkeleton(items: 3),
      builder: (_, list, _) => Column(
        children: [
          for (final r in list)
            _AdminRow(
              leading: const _IconBox(CupertinoIcons.rectangle_grid_3x2),
              title: '${r.cinema?.name ?? ''} · ${r.name}',
              subtitle: '${r.format} · ${r.rowsCount} filas × ${r.seatsPerRow} = ${r.capacity} asientos',
              onEdit: () => _edit(RoomForm(room: r)),
              onDelete: () => _delete('/admin/rooms/${r.id}', 'la sala'),
            ),
        ],
      ),
    ),
  };

  static String _statusLabel(String s) => switch (s) {
    'now_showing' => 'En cartelera',
    'upcoming' => 'Próximamente',
    _ => 'Archivada',
  };
}

class _Stats extends StatelessWidget {
  const _Stats({required this.s});
  final Map<String, dynamic> s;

  @override
  Widget build(BuildContext context) {
    final days = (s['reservationsLast7Days'] as List).cast<Map<String, dynamic>>();
    final maxCount = days.fold<int>(1, (m, d) => (d['count'] as int) > m ? d['count'] as int : m);
    final scans = (s['scans'] as Map?) ?? {};
    Widget kpi(String label, String value, IconData icon) => Expanded(
      child: Card2(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: P.accent),
            const SizedBox(height: 8),
            Text(value, style: T.title3),
            Text(label, style: T.caption),
          ],
        ),
      ),
    );
    return Column(
      children: [
        Row(
          children: [
            kpi('Reservas', '${s['reservations']}', CupertinoIcons.ticket),
            const SizedBox(width: 10),
            kpi('Ingresos (sim.)', money(s['revenue'] as num), CupertinoIcons.money_dollar_circle),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            kpi('Películas', '${s['movies']}', CupertinoIcons.film),
            const SizedBox(width: 10),
            kpi('Funciones', '${s['upcomingShowtimes']}', CupertinoIcons.clock),
            const SizedBox(width: 10),
            kpi('Usuarios', '${s['users']}', CupertinoIcons.person_2),
          ],
        ),
        const SizedBox(height: 10),
        Card2(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Reservas, últimos 7 días', style: T.headline),
              const SizedBox(height: 14),
              SizedBox(
                height: 110,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    for (final d in days)
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            Text('${d['count']}', style: T.caption.copyWith(fontSize: 11)),
                            const SizedBox(height: 4),
                            Container(
                              height: 70 * (d['count'] as int) / maxCount + 4,
                              margin: const EdgeInsets.symmetric(horizontal: 6),
                              decoration: BoxDecoration(
                                color: d == days.last ? P.accent : P.graphite.withValues(alpha: 0.8),
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              dayShort(DateTime.parse(d['day'] as String)).split(' ').first,
                              style: T.caption.copyWith(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Escaneos: ${scans['valid'] ?? 0} válidos · ${scans['already_used'] ?? 0} reusados · ${scans['invalid'] ?? 0} inválidos',
                style: T.caption,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdminRow extends StatelessWidget {
  const _AdminRow({
    required this.leading,
    required this.title,
    required this.subtitle,
    required this.onEdit,
    required this.onDelete,
  });
  final Widget leading;
  final String title;
  final String subtitle;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Card2(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
      onTap: onEdit,
      child: Row(
        children: [
          leading,
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: T.callout, maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(subtitle, style: T.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Eliminar',
            onPressed: onDelete,
            icon: const Icon(CupertinoIcons.trash, size: 18, color: P.error),
          ),
        ],
      ),
    ),
  );
}

class _IconBox extends StatelessWidget {
  const _IconBox(this.icon);
  final IconData icon;
  @override
  Widget build(BuildContext context) => Container(
    width: 40,
    height: 40,
    decoration: BoxDecoration(color: P.bg, borderRadius: BorderRadius.circular(12)),
    child: Icon(icon, size: 20, color: P.label2),
  );
}
