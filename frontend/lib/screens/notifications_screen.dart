import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';
import 'movie_detail_screen.dart';
import 'ticket_pass_screen.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _loader = GlobalKey<LoaderState<List<NotificationItem>>>();

  static IconData iconFor(String type) => switch (type) {
    'release' => CupertinoIcons.film,
    'event' => CupertinoIcons.sparkles,
    'reservation' => CupertinoIcons.ticket,
    _ => CupertinoIcons.bell,
  };

  Future<void> _open(NotificationItem n) async {
    final app = context.read<AppState>();
    if (n.readAt == null) {
      unawaited(app.markRead(n.id).catchError((_) {}));
      setState(() => n.readAt = DateTime.now());
    }
    final d = n.data ?? {};
    if (d['reservationId'] != null) {
      unawaited(
        Navigator.of(
          context,
          rootNavigator: true,
        ).push(route(TicketPassScreen(reservationId: d['reservationId'] as int))),
      );
    } else if (d['movieId'] != null) {
      unawaited(
        Navigator.of(context, rootNavigator: true).push(route(MovieDetailScreen(movieId: d['movieId'] as int))),
      );
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Notificaciones'),
      actions: [
        TextButton(
          onPressed: () async {
            await context.read<AppState>().markAllRead();
            unawaited(_loader.currentState?.reload());
          },
          child: Text('Leer todo', style: T.callout.copyWith(color: P.accent)),
        ),
      ],
    ),
    body: Loader<List<NotificationItem>>(
      key: _loader,
      load: context.read<AppState>().notifications,
      loading: const ListSkeleton(),
      isEmpty: (l) => l.isEmpty,
      empty: const EmptyState(
        icon: CupertinoIcons.bell,
        title: 'Todo al día',
        message: 'Aquí verás avisos de estrenos, eventos y tus reservas.',
      ),
      builder: (_, list, reload) => RefreshIndicator(
        onRefresh: reload,
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          itemCount: list.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final n = list[i];
            final unread = n.readAt == null;
            return Card2(
              onTap: () => _open(n),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: (unread ? P.accent : P.label2).withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(iconFor(n.type), size: 20, color: unread ? P.accent : P.label2),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                n.title,
                                style: T.headline.copyWith(fontWeight: unread ? FontWeight.w700 : FontWeight.w500),
                              ),
                            ),
                            Text(relative(n.createdAt), style: T.caption),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          n.body,
                          style: T.callout.copyWith(color: P.label2, fontWeight: FontWeight.w400),
                        ),
                      ],
                    ),
                  ),
                  if (unread)
                    const Padding(
                      padding: EdgeInsets.only(left: 8, top: 6),
                      child: CircleAvatar(radius: 4, backgroundColor: P.accent),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}
