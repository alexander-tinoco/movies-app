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
import 'ticket_pass_screen.dart';

// ── Horarios por fecha ────────────────────────────────────

class ShowtimesScreen extends StatefulWidget {
  const ShowtimesScreen({super.key, required this.movie});
  final Movie movie;
  @override
  State<ShowtimesScreen> createState() => _ShowtimesScreenState();
}

class _ShowtimesScreenState extends State<ShowtimesScreen> {
  final _days = List.generate(7, (i) {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day).add(Duration(days: i));
  });
  late DateTime _day = _days.first;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.movie.title)),
    body: Column(
      children: [
        SizedBox(
          height: 84,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            itemCount: _days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (_, i) {
              final d = _days[i];
              final sel = d == _day;
              final label = i == 0
                  ? 'Hoy'
                  : i == 1
                  ? 'Mañana'
                  : dayShort(d).split(' ').first;
              return Semantics(
                selected: sel,
                button: true,
                child: GestureDetector(
                  onTap: () => setState(() => _day = d),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: 64,
                    decoration: BoxDecoration(
                      color: sel ? P.graphite : P.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: sel ? P.graphite : P.separator),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(label, style: T.caption.copyWith(color: sel ? Colors.white70 : P.label2)),
                        Text('${d.day}', style: T.title3.copyWith(color: sel ? Colors.white : P.label)),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: Loader<List<Showtime>>(
            key: ValueKey(_day),
            load: () => context.read<AppState>().showtimes(movieId: widget.movie.id, date: isoDate(_day)),
            loading: const ListSkeleton(height: 120, items: 3),
            isEmpty: (l) => l.isEmpty,
            empty: const EmptyState(
              icon: CupertinoIcons.clock,
              title: 'Sin funciones',
              message: 'No hay funciones disponibles este día. Prueba otra fecha.',
            ),
            builder: (_, list, _) {
              final byCinema = <String, List<Showtime>>{};
              for (final s in list) {
                byCinema.putIfAbsent(s.room?.cinema?.name ?? 'Cine', () => []).add(s);
              }
              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
                children: [
                  for (final e in byCinema.entries) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                      child: Row(
                        children: [
                          const Icon(CupertinoIcons.location_solid, size: 16, color: P.label2),
                          const SizedBox(width: 6),
                          Text(e.key, style: T.headline),
                        ],
                      ),
                    ),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [for (final s in e.value) _TimeTile(show: s, movie: widget.movie)],
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ],
    ),
  );
}

class _TimeTile extends StatelessWidget {
  const _TimeTile({required this.show, required this.movie});
  final Showtime show;
  final Movie movie;

  @override
  Widget build(BuildContext context) {
    final soldOut = (show.availableSeats ?? 1) <= 0;
    return Opacity(
      opacity: soldOut ? 0.4 : 1,
      child: Card2(
        radius: 18,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        onTap: soldOut
            ? null
            : () => Navigator.of(context, rootNavigator: true).push(route(SeatsScreen(show: show, movie: movie))),
        child: SizedBox(
          width: 120,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(hhmm(show.startsAt), style: T.title3),
              const SizedBox(height: 2),
              Text(
                '${show.room?.format ?? ''} · ${show.language == 'sub' ? 'SUB' : 'ESP'}',
                style: T.caption.copyWith(color: P.label),
              ),
              Text(soldOut ? 'Agotada' : '${show.availableSeats} lugares · ${money(show.price)}', style: T.caption),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Selección de asientos ─────────────────────────────────

class SeatsScreen extends StatefulWidget {
  const SeatsScreen({super.key, required this.show, required this.movie});
  final Showtime show;
  final Movie movie;
  @override
  State<SeatsScreen> createState() => _SeatsScreenState();
}

class _SeatsScreenState extends State<SeatsScreen> {
  static const maxSeats = 8;
  final _loader = GlobalKey<LoaderState<SeatMap>>();
  final Set<int> _selected = {};
  Set<int> _conflict = {};
  bool _busy = false;

  void _toggle(SeatInfo s) {
    if (s.taken) return;
    setState(() {
      if (_selected.contains(s.id)) {
        _selected.remove(s.id);
      } else if (_selected.length >= maxSeats) {
        toast(context, 'Puedes elegir hasta $maxSeats asientos.', error: true);
      } else {
        _selected.add(s.id);
      }
    });
  }

  Future<void> _confirm(SeatMap map) async {
    setState(() => _busy = true);
    try {
      final r = await context.read<AppState>().reserve(widget.show.id, _selected.toList());
      if (!mounted) return;
      unawaited(
        Navigator.of(context).pushAndRemoveUntil(route(ConfirmationScreen(reservation: r)), (route) => route.isFirst),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'SEATS_TAKEN') {
        final ids = ((e.details as Map?)?['seatIds'] as List?)?.cast<int>() ?? [];
        setState(() {
          _conflict = ids.toSet();
          _selected.removeAll(ids);
        });
        toast(
          context,
          'Alguien acaba de reservar ${ids.length == 1 ? 'un asiento' : 'algunos asientos'}. Elige otros.',
          error: true,
        );
        await _loader.currentState?.reload();
      } else {
        toast(context, e.message, error: true);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Column(
        children: [
          Text(widget.movie.title, style: T.headline),
          Text(
            '${widget.show.room?.cinema?.name ?? ''} · ${widget.show.room?.name ?? ''} · ${dateTimeLong(widget.show.startsAt)}',
            style: T.caption,
          ),
        ],
      ),
    ),
    body: Loader<SeatMap>(
      key: _loader,
      load: () => context.read<AppState>().seatMap(widget.show.id),
      builder: (_, map, _) => _content(map),
    ),
  );

  Widget _content(SeatMap map) {
    final rows = <String, List<SeatInfo>>{};
    for (final s in map.seats) {
      rows.putIfAbsent(s.row, () => []).add(s);
    }
    final labels = map.seats.where((s) => _selected.contains(s.id)).map((s) => s.label).toList();
    final total = map.price * _selected.length;
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              // Pantalla
              CustomPaint(size: const Size(double.infinity, 36), painter: _ScreenPainter()),
              Text('PANTALLA', textAlign: TextAlign.center, style: T.overline),
              const SizedBox(height: 18),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Column(
                  children: [
                    for (final e in rows.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SizedBox(width: 20, child: Text(e.key, style: T.caption)),
                            for (final (i, s) in e.value.indexed) ...[
                              if (i == e.value.length ~/ 2) const SizedBox(width: 14),
                              _SeatTile(
                                seat: s,
                                selected: _selected.contains(s.id),
                                conflict: _conflict.contains(s.id),
                                onTap: () => _toggle(s),
                              ),
                            ],
                            SizedBox(
                              width: 20,
                              child: Text(e.key, style: T.caption, textAlign: TextAlign.right),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              const Wrap(
                alignment: WrapAlignment.center,
                spacing: 16,
                runSpacing: 8,
                children: [
                  _Legend(kind: 'free', label: 'Libre'),
                  _Legend(kind: 'selected', label: 'Tu selección'),
                  _Legend(kind: 'taken', label: 'Ocupado'),
                  _Legend(kind: 'accessible', label: 'Accesible'),
                ],
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
            decoration: const BoxDecoration(
              color: P.surface,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: P.softShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _selected.isEmpty
                                ? 'Elige tus asientos'
                                : '${_selected.length} ${_selected.length == 1 ? 'asiento' : 'asientos'} · ${labels.join(', ')}',
                            style: T.callout,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text('${money(map.price)} c/u · máximo $maxSeats', style: T.caption),
                        ],
                      ),
                    ),
                    Text(money(total), style: T.title3),
                  ],
                ),
                const SizedBox(height: 12),
                PrismButton(
                  'Confirmar reserva',
                  loading: _busy,
                  onPressed: _selected.isEmpty ? null : () => _confirm(map),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SeatTile extends StatelessWidget {
  const _SeatTile({required this.seat, required this.selected, required this.conflict, required this.onTap});
  final SeatInfo seat;
  final bool selected;
  final bool conflict;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final (bg, fg, icon) = seat.taken
        ? (const Color(0xFFE5E5EA), P.label2, CupertinoIcons.xmark)
        : selected
        ? (P.accent, Colors.white, CupertinoIcons.checkmark_alt)
        : seat.accessible
        ? (const Color(0xFFE6F0FF), const Color(0xFF0A84FF), Icons.accessible)
        : (P.surface, P.label2, null);
    return Semantics(
      button: !seat.taken,
      selected: selected,
      label: 'Asiento ${seat.label}${seat.taken ? ', ocupado' : ''}${seat.accessible ? ', accesible' : ''}',
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 28,
          height: 28,
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(10), bottom: Radius.circular(6)),
            border: Border.all(
              color: conflict
                  ? P.error
                  : selected
                  ? P.accent
                  : P.separator,
              width: conflict ? 2 : 1,
            ),
          ),
          child: icon == null ? null : Icon(icon, size: 15, color: fg),
        ),
      ),
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({required this.kind, required this.label});
  final String kind;
  final String label;
  @override
  Widget build(BuildContext context) {
    final (bg, icon, color) = switch (kind) {
      'selected' => (P.accent, CupertinoIcons.checkmark_alt, Colors.white),
      'taken' => (const Color(0xFFE5E5EA), CupertinoIcons.xmark, P.label2),
      'accessible' => (const Color(0xFFE6F0FF), Icons.accessible, const Color(0xFF0A84FF)),
      _ => (P.surface, null, P.label2),
    };
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: P.separator),
          ),
          child: icon == null ? null : Icon(icon, size: 11, color: color),
        ),
        const SizedBox(width: 6),
        Text(label, style: T.caption),
      ],
    );
  }
}

class _ScreenPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(s.width * .08, s.height * .8)
      ..quadraticBezierTo(s.width / 2, 0, s.width * .92, s.height * .8);
    canvas.drawPath(
      path,
      Paint()
        ..color = P.accent
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Confirmación ──────────────────────────────────────────

class ConfirmationScreen extends StatelessWidget {
  const ConfirmationScreen({super.key, required this.reservation});
  final Reservation reservation;

  @override
  Widget build(BuildContext context) {
    final s = reservation.showtime;
    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(k, style: T.callout.copyWith(color: P.label2)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(v, textAlign: TextAlign.right, style: T.callout),
          ),
        ],
      ),
    );
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
          children: [
            Center(
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: P.success.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: const Icon(CupertinoIcons.checkmark_alt, size: 42, color: P.success),
              ),
            ),
            const SizedBox(height: 20),
            Text('¡Listo!', textAlign: TextAlign.center, style: T.largeTitle),
            const SizedBox(height: 6),
            Text(
              'Tu reserva está confirmada. Te enviamos un aviso con los detalles.',
              textAlign: TextAlign.center,
              style: T.body.copyWith(color: P.label2),
            ),
            const SizedBox(height: 28),
            Card2(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  row('Película', s.movie?.title ?? ''),
                  row('Fecha', dateTimeLong(s.startsAt)),
                  row('Cine', '${s.room?.cinema?.name ?? ''} · ${s.room?.name ?? ''}'),
                  row('Asientos', reservation.seatLabels.join(', ')),
                  const Divider(color: P.separator, height: 20),
                  row('Código', reservation.code),
                  Row(
                    children: [
                      Text('Total', style: T.headline),
                      const Spacer(),
                      Text(money(reservation.total), style: T.title3),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 28),
            PrismButton(
              'Ver mi boleto',
              icon: CupertinoIcons.qrcode,
              onPressed: () =>
                  Navigator.of(context).pushReplacement(route(TicketPassScreen(reservationId: reservation.id))),
            ),
            const SizedBox(height: 12),
            PrismButton(
              'Volver al inicio',
              kind: BtnKind.secondary,
              onPressed: () => Navigator.of(context).popUntil((r) => r.isFirst),
            ),
          ],
        ),
      ),
    );
  }
}
