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
import 'shell.dart';
import 'ticket_pass_screen.dart';

class TicketsScreen extends StatefulWidget {
  const TicketsScreen({super.key});
  @override
  State<TicketsScreen> createState() => _TicketsScreenState();
}

class _TicketsScreenState extends State<TicketsScreen> {
  final _loader = GlobalKey<LoaderState<List<Reservation>>>();

  Future<void> _cancel(Reservation r) async {
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: const Text('¿Cancelar reserva?'),
        content: Text('Se liberarán los asientos ${r.seatLabels.join(', ')} y el boleto dejará de ser válido.'),
        actions: [
          CupertinoDialogAction(child: const Text('No'), onPressed: () => Navigator.pop(c, false)),
          CupertinoDialogAction(
            isDestructiveAction: true,
            child: const Text('Cancelar reserva'),
            onPressed: () => Navigator.pop(c, true),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    try {
      await context.read<AppState>().cancelReservation(r.id);
      if (mounted) toast(context, 'Reserva cancelada');
      unawaited(_loader.currentState?.reload());
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      bottom: false,
      child: Column(
        children: [
          const LargeTitle('Boletos'),
          Expanded(
            child: Loader<List<Reservation>>(
              key: _loader,
              load: context.read<AppState>().myReservations,
              loading: const ListSkeleton(height: 120),
              isEmpty: (l) => l.isEmpty,
              empty: const EmptyState(
                icon: CupertinoIcons.ticket,
                title: 'Aún no tienes boletos',
                message: 'Cuando reserves una función, tu boleto aparecerá aquí.',
              ),
              builder: (_, list, reload) {
                final upcoming = list.where((r) => !r.cancelled && !r.past).toList();
                final history = list.where((r) => r.cancelled || r.past).toList();
                return RefreshIndicator(
                  onRefresh: reload,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, tabBarSpace),
                    children: [
                      if (upcoming.isNotEmpty) Text('PRÓXIMOS', style: T.overline),
                      for (final r in upcoming) _TicketRow(r: r, onCancel: () => _cancel(r)),
                      if (history.isNotEmpty) ...[const SizedBox(height: 16), Text('HISTORIAL', style: T.overline)],
                      for (final r in history) _TicketRow(r: r),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    ),
  );
}

class _TicketRow extends StatelessWidget {
  const _TicketRow({required this.r, this.onCancel});
  final Reservation r;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final m = r.showtime.movie;
    final status = r.cancelled
        ? 'Cancelada'
        : r.ticketStatus == 'used'
        ? 'Usado'
        : r.past
        ? 'Finalizada'
        : 'Activa';
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Opacity(
        opacity: r.cancelled ? 0.55 : 1,
        child: Card2(
          padding: const EdgeInsets.all(12),
          onTap: () => Navigator.of(context, rootNavigator: true).push(route(TicketPassScreen(reservationId: r.id))),
          child: Row(
            children: [
              SizedBox(
                width: 60,
                height: 90,
                child: PosterArt(palette: m?.artPalette, imageUrl: m?.posterUrl, seed: m?.id ?? 0, radius: 12),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m?.title ?? '', style: T.headline),
                    const SizedBox(height: 2),
                    Text(dateTimeLong(r.showtime.startsAt), style: T.caption.copyWith(color: P.label)),
                    Text('${r.showtime.room?.cinema?.name ?? ''} · ${r.showtime.room?.name ?? ''}', style: T.caption),
                    Text(
                      r.seatLabels.isEmpty ? '${r.seatsCount} asientos' : 'Asientos ${r.seatLabels.join(', ')}',
                      style: T.caption,
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    status,
                    style: T.caption.copyWith(
                      color: status == 'Activa' ? P.success : P.label2,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (onCancel != null)
                    IconButton(
                      tooltip: 'Cancelar reserva',
                      onPressed: onCancel,
                      icon: const Icon(CupertinoIcons.xmark_circle, color: P.label2),
                    ),
                  const Icon(CupertinoIcons.qrcode, color: P.label2),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
