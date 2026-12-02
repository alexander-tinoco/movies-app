import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../core/format.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';

/// PLUS 02 — Boleto digital estilo pase: póster difuminado, vidrio oscuro y QR firmado.
class TicketPassScreen extends StatelessWidget {
  const TicketPassScreen({super.key, required this.reservationId});
  final int reservationId;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    body: Loader<TicketPass>(
      load: () => context.read<AppState>().ticket(reservationId),
      loading: const Center(child: CupertinoActivityIndicator(color: Colors.white, radius: 14)),
      builder: (context, t, reload) => _Pass(t: t, reload: reload),
    ),
  );
}

class _Pass extends StatelessWidget {
  const _Pass({required this.t, required this.reload});
  final TicketPass t;
  final Future<void> Function() reload;

  @override
  Widget build(BuildContext context) {
    final w70 = Colors.white.withValues(alpha: 0.7);
    final active = t.status == 'active';
    final statusLabel = switch (t.status) {
      'used' => 'USADO',
      'void' => 'ANULADO',
      _ => 'ACTIVO',
    };
    Widget field(String k, String v, {CrossAxisAlignment a = CrossAxisAlignment.start}) => Column(
      crossAxisAlignment: a,
      children: [
        Text(k.toUpperCase(), style: T.overline.copyWith(color: w70, fontSize: 11)),
        const SizedBox(height: 2),
        Text(v, style: T.headline.copyWith(color: Colors.white)),
      ],
    );

    return Stack(
      children: [
        Positioned.fill(
          child: Opacity(
            opacity: 0.55,
            child: PosterArt(palette: t.movie.artPalette, imageUrl: t.movie.posterUrl, seed: t.movie.id, radius: 0),
          ),
        ),
        const Positioned.fill(child: Glass(dark: true, radius: 0, child: SizedBox())),
        SafeArea(
          child: RefreshIndicator(
            onRefresh: reload,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              children: [
                Row(
                  children: [
                    GlassIconButton(
                      icon: CupertinoIcons.chevron_left,
                      clear: true,
                      semantic: 'Atrás',
                      onTap: () => Navigator.of(context).pop(),
                    ),
                    const Spacer(),
                    Text('Boleto', style: T.headline.copyWith(color: Colors.white)),
                    const Spacer(),
                    const SizedBox(width: 44),
                  ],
                ),
                const SizedBox(height: 20),
                ClipRRect(
                  borderRadius: BorderRadius.circular(P.rLg),
                  child: Glass(
                    dark: true,
                    radius: P.rLg,
                    child: Column(
                      children: [
                        SizedBox(
                          height: 150,
                          child: PosterArt(
                            palette: t.movie.artPalette,
                            imageUrl: t.movie.posterUrl,
                            seed: t.movie.id,
                            radius: 0,
                            child: Container(
                              padding: const EdgeInsets.all(20),
                              color: Colors.black.withValues(alpha: 0.25),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const PrismLogo(size: 28),
                                      const SizedBox(width: 8),
                                      Text('Prism', style: T.headline.copyWith(color: Colors.white)),
                                      const Spacer(),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: active ? P.success : Colors.white24,
                                          borderRadius: BorderRadius.circular(10),
                                        ),
                                        child: Text(
                                          statusLabel,
                                          style: T.overline.copyWith(color: Colors.white, fontSize: 11),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const Spacer(),
                                  Text(t.movie.title, style: T.title.copyWith(color: Colors.white)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(child: field('Fecha', dayLong(t.startsAt))),
                                  field('Hora', hhmm(t.startsAt), a: CrossAxisAlignment.end),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(child: field('Cine', t.cinema)),
                                  field('Sala', '${t.room} · ${t.format}', a: CrossAxisAlignment.end),
                                ],
                              ),
                              const SizedBox(height: 16),
                              Row(
                                children: [
                                  Expanded(child: field('Asientos', t.seats.join(', '))),
                                  field(
                                    'Idioma',
                                    t.language == 'sub' ? 'Subtitulada' : 'Español',
                                    a: CrossAxisAlignment.end,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        // Línea perforada
                        Row(
                          children: List.generate(
                            30,
                            (i) => Expanded(
                              child: Container(
                                height: 1.5,
                                margin: const EdgeInsets.symmetric(horizontal: 2),
                                color: i.isEven ? Colors.white24 : Colors.transparent,
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Stack(
                                alignment: Alignment.center,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(14),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Semantics(
                                      label: 'Código QR del boleto',
                                      child: QrImageView(
                                        data: t.qrPayload,
                                        size: 200,
                                        padding: EdgeInsets.zero,
                                        eyeStyle: const QrEyeStyle(eyeShape: QrEyeShape.circle, color: P.graphite),
                                        dataModuleStyle: const QrDataModuleStyle(
                                          dataModuleShape: QrDataModuleShape.circle,
                                          color: P.graphite,
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (!active)
                                    Container(
                                      width: 228,
                                      height: 228,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.6),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Text(statusLabel, style: T.title.copyWith(color: Colors.white)),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 14),
                              GestureDetector(
                                onLongPress: () {
                                  Clipboard.setData(ClipboardData(text: t.qrPayload));
                                  toast(context, 'Contenido del QR copiado');
                                },
                                child: Text(t.code, style: T.title3.copyWith(color: Colors.white, letterSpacing: 2)),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                active
                                    ? 'Muestra este código en la entrada. Sube el brillo de la pantalla.'
                                    : t.status == 'used' && t.usedAt != null
                                    ? 'Usado el ${dateTimeLong(t.usedAt!)}'
                                    : 'Este boleto ya no es válido.',
                                textAlign: TextAlign.center,
                                style: T.caption.copyWith(color: w70),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text('Total pagado (simulado): ${money(t.total)}', style: T.caption.copyWith(color: w70)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
