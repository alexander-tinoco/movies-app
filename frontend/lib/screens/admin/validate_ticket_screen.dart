import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../state/app_state.dart';
import '../../widgets/prism.dart';

/// PLUS 02 — Validación de boletos en la entrada. Escanea el QR con la cámara
/// o permite pegar el contenido. El resultado (válido / ya usado / anulado /
/// inválido) lo decide la API de forma atómica.
class ValidateTicketScreen extends StatefulWidget {
  const ValidateTicketScreen({super.key});
  @override
  State<ValidateTicketScreen> createState() => _ValidateTicketScreenState();
}

class _ValidateTicketScreenState extends State<ValidateTicketScreen> {
  final _manual = TextEditingController();
  final _gate = TextEditingController(text: 'Puerta 1');
  bool _camera = false;
  bool _busy = false;
  Map<String, dynamic>? _result;
  String? _lastPayload;

  Future<void> _validate(String payload) async {
    if (_busy || payload.trim().isEmpty) return;
    if (payload == _lastPayload && _result != null) return; // evita doble lectura del mismo cuadro
    setState(() {
      _busy = true;
      _lastPayload = payload;
    });
    try {
      final (_, body) = await context.read<AppState>().api.postRaw('/admin/tickets/validate', {
        'payload': payload.trim(),
        'gate': _gate.text.trim(),
      });
      setState(() {
        _result = body;
        _camera = false;
      });
    } on ApiException catch (e) {
      if (mounted) toast(context, e.message, error: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Validar boleto')),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
      children: [
        if (_result != null)
          _ResultCard(
            result: _result!,
            onNext: () => setState(() {
              _result = null;
              _lastPayload = null;
              _manual.clear();
            }),
          ),
        if (_result == null) ...[
          ClipRRect(
            borderRadius: BorderRadius.circular(P.rLg),
            child: AspectRatio(
              aspectRatio: 1,
              child: _camera
                  ? MobileScanner(
                      onDetect: (c) {
                        final v = c.barcodes.firstOrNull?.rawValue;
                        if (v != null) _validate(v);
                      },
                      errorBuilder: (_, e) => _cameraOff('No se pudo abrir la cámara. Usa la captura manual.'),
                    )
                  : _cameraOff('Escanea el QR del boleto con la cámara.'),
            ),
          ),
          const SizedBox(height: 12),
          PrismButton(
            _camera ? 'Detener cámara' : 'Abrir cámara',
            kind: BtnKind.secondary,
            icon: CupertinoIcons.camera,
            onPressed: () => setState(() => _camera = !_camera),
          ),
          const SizedBox(height: 24),
          Text('CAPTURA MANUAL', style: T.overline),
          const SizedBox(height: 8),
          TextField(
            controller: _manual,
            decoration: const InputDecoration(hintText: 'PRS1.…  (contenido del QR)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _gate,
            decoration: const InputDecoration(labelText: 'Puerta / acceso'),
          ),
          const SizedBox(height: 14),
          PrismButton('Validar', loading: _busy, onPressed: () => _validate(_manual.text)),
        ],
      ],
    ),
  );

  Widget _cameraOff(String msg) => Container(
    color: P.graphite,
    alignment: Alignment.center,
    padding: const EdgeInsets.all(24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(CupertinoIcons.qrcode_viewfinder, size: 64, color: Colors.white54),
        const SizedBox(height: 12),
        Text(
          msg,
          textAlign: TextAlign.center,
          style: T.callout.copyWith(color: Colors.white70),
        ),
      ],
    ),
  );
}

class _ResultCard extends StatelessWidget {
  const _ResultCard({required this.result, required this.onNext});
  final Map<String, dynamic> result;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final r = result['result'] as String? ?? 'invalid';
    final ok = r == 'valid';
    final color = ok ? P.success : P.error;
    final title = switch (r) {
      'valid' => 'Acceso permitido',
      'already_used' => 'Boleto ya usado',
      'void' => 'Boleto anulado',
      _ => 'QR no válido',
    };
    final res = result['reservation'] as Map<String, dynamic>?;
    final ticket = result['ticket'] as Map<String, dynamic>?;
    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(P.rLg)),
          child: Column(
            children: [
              Icon(
                ok ? CupertinoIcons.checkmark_seal_fill : CupertinoIcons.xmark_octagon_fill,
                size: 72,
                color: Colors.white,
              ),
              const SizedBox(height: 12),
              Text(title, style: T.title.copyWith(color: Colors.white)),
              const SizedBox(height: 4),
              Text(
                result['message'] as String? ?? '',
                textAlign: TextAlign.center,
                style: T.callout.copyWith(color: Colors.white.withValues(alpha: 0.9)),
              ),
              if (r == 'already_used' && ticket?['usedAt'] != null)
                Text(
                  'Usado: ${dateTimeLong(DateTime.parse(ticket!['usedAt'] as String))} · ${ticket['usedGate'] ?? ''}',
                  style: T.caption.copyWith(color: Colors.white),
                ),
            ],
          ),
        ),
        if (res != null) ...[
          const SizedBox(height: 14),
          Card2(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(res['movie'] as String, style: T.headline),
                const SizedBox(height: 4),
                Text(
                  '${res['cinema']} · ${res['room']} · ${dateTimeLong(DateTime.parse(res['startsAt'] as String))}',
                  style: T.caption,
                ),
                Text('Titular: ${res['holder']} · Asientos ${(res['seats'] as List).join(', ')}', style: T.caption),
                Text('Código ${res['code']}', style: T.caption),
              ],
            ),
          ),
        ],
        const SizedBox(height: 18),
        PrismButton('Escanear otro', onPressed: onNext),
      ],
    );
  }
}
