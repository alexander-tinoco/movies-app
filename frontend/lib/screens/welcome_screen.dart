import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/prism.dart';
import 'auth_screens.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final posters = ['orbita', 'neon', 'marea', 'lumbre', 'jardin', 'km', 'sal', 'bruma', 'orbita'];
    return Scaffold(
      body: Stack(
        children: [
          // Mosaico de pósters de fondo
          Positioned.fill(
            child: Opacity(
              opacity: 0.9,
              child: GridView.count(
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 3,
                padding: const EdgeInsets.fromLTRB(16, 40, 16, 0),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 2 / 3,
                children: [for (final (i, p) in posters.indexed) PosterArt(palette: p, seed: i)],
              ),
            ),
          ),
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: const [0, .35, .6],
                  colors: [P.bg.withValues(alpha: 0), P.bg.withValues(alpha: .7), P.bg],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 0, 28, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Spacer(),
                  const PrismLogo(size: 72),
                  const SizedBox(height: 20),
                  Text('Prism.', style: T.display),
                  const SizedBox(height: 6),
                  Text(
                    'Cine, sin ruido.',
                    style: T.title3.copyWith(color: P.label2, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Cartelera, estrenos, eventos y tu boleto en el teléfono.',
                    style: T.body.copyWith(color: P.label2),
                  ),
                  const SizedBox(height: 32),
                  PrismButton(
                    'Crear cuenta',
                    onPressed: () => Navigator.of(context, rootNavigator: true).push(route(const RegisterScreen())),
                  ),
                  const SizedBox(height: 12),
                  PrismButton(
                    'Ya tengo cuenta',
                    kind: BtnKind.secondary,
                    onPressed: () => Navigator.of(context, rootNavigator: true).push(route(const LoginScreen())),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
