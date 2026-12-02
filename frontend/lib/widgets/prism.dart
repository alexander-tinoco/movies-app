import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';

// ── Materiales ────────────────────────────────────────────

/// Vidrio regular (blanco 60 %, blur 30, borde 1 px al 50 %) o claro (15 %, blur 20).
class Glass extends StatelessWidget {
  const Glass({
    super.key,
    required this.child,
    this.radius = P.rMd,
    this.clear = false,
    this.padding,
    this.dark = false,
  });
  final Widget child;
  final double radius;
  final bool clear;
  final bool dark;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final fill = dark ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: clear ? 0.15 : 0.6);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: clear ? 20 : 30, sigmaY: clear ? 20 : 30),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: fill,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: Colors.white.withValues(alpha: dark ? 0.18 : 0.5)),
          ),
          child: child,
        ),
      ),
    );
  }
}

/// Botón circular de vidrio (atrás, compartir, favorito…).
class GlassIconButton extends StatelessWidget {
  const GlassIconButton({
    super.key,
    required this.icon,
    required this.onTap,
    this.clear = false,
    this.color,
    this.semantic,
  });
  final IconData icon;
  final VoidCallback? onTap;
  final bool clear;
  final Color? color;
  final String? semantic;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: semantic,
    child: GestureDetector(
      onTap: onTap,
      child: Glass(
        radius: 22,
        clear: clear,
        child: SizedBox(
          width: 44,
          height: 44,
          child: Icon(icon, size: 20, color: color ?? (clear ? Colors.white : P.label)),
        ),
      ),
    ),
  );
}

class Card2 extends StatelessWidget {
  const Card2({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.radius = 24});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double radius;

  @override
  Widget build(BuildContext context) => Material(
    color: P.surface,
    borderRadius: BorderRadius.circular(radius),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: padding, child: child),
    ),
  );
}

// ── Botones ───────────────────────────────────────────────

enum BtnKind { primary, secondary, glass, destructive, accent }

class PrismButton extends StatelessWidget {
  const PrismButton(
    this.label, {
    super.key,
    this.onPressed,
    this.kind = BtnKind.primary,
    this.icon,
    this.loading = false,
    this.expand = true,
  });
  final String label;
  final VoidCallback? onPressed;
  final BtnKind kind;
  final IconData? icon;
  final bool loading;
  final bool expand;

  @override
  Widget build(BuildContext context) {
    final (bg, fg) = switch (kind) {
      BtnKind.primary => (P.graphite, Colors.white),
      BtnKind.secondary => (P.surface, P.label),
      BtnKind.glass => (Colors.white.withValues(alpha: 0.6), P.label),
      BtnKind.destructive => (P.error.withValues(alpha: 0.12), P.error),
      BtnKind.accent => (P.accent, Colors.white),
    };
    final disabled = onPressed == null || loading;
    final content = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (loading)
          SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: fg))
        else ...[
          if (icon != null) ...[Icon(icon, size: 18, color: fg), const SizedBox(width: 8)],
          Flexible(
            child: Text(
              label,
              style: T.headline.copyWith(color: fg),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
    return Opacity(
      opacity: disabled && !loading ? 0.4 : 1,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(P.rPill),
        child: InkWell(
          borderRadius: BorderRadius.circular(P.rPill),
          onTap: disabled ? null : onPressed,
          child: Container(
            height: 52,
            padding: const EdgeInsets.symmetric(horizontal: 22),
            decoration: kind == BtnKind.secondary
                ? BoxDecoration(
                    borderRadius: BorderRadius.circular(P.rPill),
                    border: Border.all(color: P.separator),
                  )
                : null,
            child: content,
          ),
        ),
      ),
    );
  }
}

class GenreChip extends StatelessWidget {
  const GenreChip(this.label, {super.key, required this.selected, required this.onTap, this.dark = false});
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final bool dark;

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          color: selected ? P.graphite : P.surface,
          borderRadius: BorderRadius.circular(P.rPill),
          border: Border.all(color: selected ? P.graphite : P.separator),
        ),
        child: Text(label, style: T.callout.copyWith(color: selected ? Colors.white : P.label)),
      ),
    ),
  );
}

// ── Arte de póster ────────────────────────────────────────

/// Paletas del arte en degradado de las películas ficticias (art_palette).
const palettes = <String, List<Color>>{
  'orbita': [Color(0xFFF59E6B), Color(0xFF8C7DFF), Color(0xFF1F2952)],
  'marea': [Color(0xFF5CC7CC), Color(0xFF296B9E), Color(0xFF0F1F3D)],
  'neon': [Color(0xFFFF59B3), Color(0xFF7333D9), Color(0xFF1A0F40)],
  'lumbre': [Color(0xFFFFD673), Color(0xFFFF855C), Color(0xFF99334D)],
  'km': [Color(0xFFFF5C4D), Color(0xFF8C1F29), Color(0xFF1F1F24)],
  'sal': [Color(0xFFEBD9BD), Color(0xFF9E8066), Color(0xFF382E29)],
  'bruma': [Color(0xFFBFC7D1), Color(0xFF667385), Color(0xFF1A1F29)],
  'jardin': [Color(0xFFC7F2D9), Color(0xFF8CC7FA), Color(0xFF4D66B3)],
};

List<Color> paletteFor(String? key, int seed) {
  if (key != null && palettes.containsKey(key)) return palettes[key]!;
  final values = palettes.values.toList();
  return values[seed % values.length];
}

class PosterArt extends StatelessWidget {
  const PosterArt({super.key, this.palette, this.imageUrl, this.seed = 0, this.radius = P.rMd, this.child});
  final String? palette;
  final String? imageUrl;
  final int seed;
  final double radius;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final c = paletteFor(palette, seed);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: c,
                stops: const [0, .55, 1],
              ),
            ),
          ),
          Align(
            alignment: const Alignment(0.45, -0.35),
            child: FractionallySizedBox(
              widthFactor: 0.7,
              child: AspectRatio(
                aspectRatio: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [Colors.white.withValues(alpha: 0.45), Colors.white.withValues(alpha: 0)],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (imageUrl != null)
            Image.network(
              imageUrl!,
              fit: BoxFit.cover,
              // Aparece suave sobre el degradado mientras carga; si falla, queda el degradado.
              frameBuilder: (_, child, frame, sync) => sync
                  ? child
                  : AnimatedOpacity(
                      opacity: frame == null ? 0 : 1,
                      duration: const Duration(milliseconds: 300),
                      child: child,
                    ),
              errorBuilder: (_, _, _) => const SizedBox(),
            ),
          ?child,
        ],
      ),
    );
  }
}

/// Tarjeta de póster con título (2 líneas máx.), metadatos y calificación.
class PosterCard extends StatelessWidget {
  const PosterCard({super.key, required this.movie, this.width = 160, this.onTap, this.footer});
  final Movie movie;
  final double width;
  final VoidCallback? onTap;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: movie.title,
    child: GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: width,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 2 / 3,
              child: Container(
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(P.rMd), boxShadow: P.softShadow),
                child: PosterArt(
                  palette: movie.artPalette,
                  imageUrl: movie.posterUrl,
                  seed: movie.id,
                  child: Stack(
                    children: [
                      if (movie.ratingsCount > 0)
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Glass(
                            radius: 12,
                            clear: true,
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(CupertinoIcons.star_fill, size: 12, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  movie.ratingAvg.toStringAsFixed(1),
                                  style: T.caption.copyWith(color: Colors.white, fontWeight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(movie.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: T.headline),
            const SizedBox(height: 2),
            Text(
              [
                movie.classification,
                if (movie.durationMinutes > 0)
                  '${movie.durationMinutes ~/ 60} h ${(movie.durationMinutes % 60).toString().padLeft(2, '0')}',
                if (movie.genres.isNotEmpty) movie.genres.first.name,
              ].join(' · '),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: T.caption,
            ),
            ?footer,
          ],
        ),
      ),
    ),
  );
}

class Stars extends StatelessWidget {
  const Stars(this.value, {super.key, this.size = 16, this.onChanged, this.color = P.accent});
  final num value;
  final double size;
  final ValueChanged<int>? onChanged;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '${value.round()} de 5 estrellas',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final filled = value >= i + 0.75;
        final half = !filled && value >= i + 0.25;
        final icon = Icon(
          filled
              ? CupertinoIcons.star_fill
              : half
              ? CupertinoIcons.star_lefthalf_fill
              : CupertinoIcons.star,
          size: size,
          color: filled || half ? color : P.separator,
        );
        return onChanged == null
            ? Padding(padding: const EdgeInsets.only(right: 2), child: icon)
            : IconButton(
                onPressed: () => onChanged!(i + 1),
                icon: icon,
                tooltip: '${i + 1} estrellas',
                visualDensity: VisualDensity.compact,
              );
      }),
    ),
  );
}

// ── Encabezados ───────────────────────────────────────────

class LargeTitle extends StatelessWidget {
  const LargeTitle(this.title, {super.key, this.subtitle, this.trailing});
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (subtitle != null) Text(subtitle!.toUpperCase(), style: T.overline),
              Text(title, style: T.largeTitle),
            ],
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});
  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 12, 12),
    child: Row(
      children: [
        Expanded(child: Text(title, style: T.title3)),
        if (action != null)
          TextButton(
            onPressed: onAction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(action!, style: T.callout.copyWith(color: P.accent)),
                const Icon(CupertinoIcons.chevron_right, size: 14, color: P.accent),
              ],
            ),
          ),
      ],
    ),
  );
}

/// Campana con contador de avisos sin leer.
class BellButton extends StatelessWidget {
  const BellButton({super.key, required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = context.watch<AppState>().unread;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        GlassIconButton(icon: CupertinoIcons.bell, onTap: onTap, semantic: 'Notificaciones, $unread sin leer'),
        if (unread > 0)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              constraints: const BoxConstraints(minWidth: 18),
              decoration: BoxDecoration(
                color: P.error,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: P.bg, width: 2),
              ),
              child: Text(
                unread > 9 ? '9+' : '$unread',
                textAlign: TextAlign.center,
                style: T.caption.copyWith(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
              ),
            ),
          ),
      ],
    );
  }
}

// ── Estados: carga, vacío y error ─────────────────────────

class Skeleton extends StatefulWidget {
  const Skeleton({super.key, this.width, this.height = 16, this.radius = P.rSm});
  final double? width;
  final double height;
  final double radius;
  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
    ..repeat(reverse: true);
  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: Tween(begin: 0.45, end: 1.0).animate(_c),
    child: Container(
      width: widget.width,
      height: widget.height,
      decoration: BoxDecoration(color: const Color(0xFFE8E8ED), borderRadius: BorderRadius.circular(widget.radius)),
    ),
  );
}

class PosterRowSkeleton extends StatelessWidget {
  const PosterRowSkeleton({super.key, this.width = 150});
  final double width;
  @override
  Widget build(BuildContext context) => SizedBox(
    height: width * 1.5 + 50,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: 4,
      separatorBuilder: (_, _) => const SizedBox(width: 14),
      itemBuilder: (_, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Skeleton(width: width, height: width * 1.5, radius: P.rMd),
          const SizedBox(height: 10),
          Skeleton(width: width * .8, height: 14),
          const SizedBox(height: 6),
          Skeleton(width: width * .5, height: 12),
        ],
      ),
    ),
  );
}

class ListSkeleton extends StatelessWidget {
  const ListSkeleton({super.key, this.items = 5, this.height = 76});
  final int items;
  final double height;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(20),
    child: Column(
      children: List.generate(
        items,
        (_) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Skeleton(height: height, radius: 24),
        ),
      ),
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });
  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: P.surface,
              borderRadius: BorderRadius.circular(28),
              boxShadow: P.softShadow,
            ),
            child: Icon(icon, size: 36, color: P.label2),
          ),
          const SizedBox(height: 20),
          Text(title, style: T.title3, textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Text(
            message,
            style: T.body.copyWith(color: P.label2),
            textAlign: TextAlign.center,
          ),
          if (action != null) ...[const SizedBox(height: 24), PrismButton(action!, onPressed: onAction, expand: false)],
        ],
      ),
    ),
  );
}

class ErrorState extends StatelessWidget {
  const ErrorState({super.key, required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final net = error is ApiException && (error as ApiException).isNetwork;
    return EmptyState(
      icon: net ? CupertinoIcons.wifi_slash : CupertinoIcons.exclamationmark_triangle,
      title: net ? 'Sin conexión' : 'Algo salió mal',
      message: error is ApiException ? (error as ApiException).message : 'No pudimos cargar la información.',
      action: 'Reintentar',
      onAction: onRetry,
    );
  }
}

/// Carga un Future y muestra skeleton, error con reintento, vacío o el contenido.
class Loader<D> extends StatefulWidget {
  const Loader({super.key, required this.load, required this.builder, this.loading, this.isEmpty, this.empty});
  final Future<D> Function() load;
  final Widget Function(BuildContext, D, Future<void> Function() reload) builder;
  final Widget? loading;
  final bool Function(D)? isEmpty;
  final Widget? empty;

  @override
  State<Loader<D>> createState() => LoaderState<D>();
}

class LoaderState<D> extends State<Loader<D>> {
  late Future<D> _future = widget.load();

  Future<void> reload() async {
    final f = widget.load();
    setState(() => _future = f);
    try {
      await f;
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<D>(
    future: _future,
    builder: (context, snap) {
      if (snap.connectionState != ConnectionState.done) {
        return widget.loading ?? const Center(child: CupertinoActivityIndicator(radius: 14));
      }
      if (snap.hasError) return ErrorState(error: snap.error!, onRetry: reload);
      final data = snap.data as D;
      if (widget.isEmpty != null && widget.isEmpty!(data) && widget.empty != null) return widget.empty!;
      return widget.builder(context, data, reload);
    },
  );
}

void toast(BuildContext context, String message, {bool error = false}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              error ? CupertinoIcons.exclamationmark_circle_fill : CupertinoIcons.checkmark_circle_fill,
              color: error ? P.error : P.success,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
      ),
    );
}

Route<R> route<R>(Widget page) => CupertinoPageRoute<R>(builder: (_) => page);

/// Logo Prism: squircle de vidrio con triángulo de play facetado.
class PrismLogo extends StatelessWidget {
  const PrismLogo({super.key, this.size = 96});
  final double size;
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * 0.28),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFFFFFFFF), Color(0xFFE9E9EE)],
      ),
      border: Border.all(color: Colors.white),
      boxShadow: P.softShadow,
    ),
    child: CustomPaint(painter: _PlayPainter()),
  );
}

class _PlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final a = Offset(s.width * .38, s.height * .28);
    final b = Offset(s.width * .38, s.height * .72);
    final c = Offset(s.width * .74, s.height * .5);
    final m = Offset(s.width * .5, s.height * .5);
    canvas.drawPath(Path()..addPolygon([a, c, m], true), Paint()..color = P.graphite);
    canvas.drawPath(Path()..addPolygon([b, c, m], true), Paint()..color = const Color(0xFF48484A));
    canvas.drawPath(Path()..addPolygon([a, b, m], true), Paint()..color = P.accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
