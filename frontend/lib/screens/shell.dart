import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/prism.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';
import 'tickets_screen.dart';

/// Contenedor con la tab bar flotante de vidrio (Inicio, Buscar, Boletos, Favoritos, Perfil).
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _index = 0;
  final _keys = List.generate(5, (_) => GlobalKey<NavigatorState>());

  static const _tabs = [
    (CupertinoIcons.house, CupertinoIcons.house_fill, 'Inicio'),
    (CupertinoIcons.search, CupertinoIcons.search, 'Buscar'),
    (CupertinoIcons.ticket, CupertinoIcons.ticket_fill, 'Boletos'),
    (CupertinoIcons.heart, CupertinoIcons.heart_fill, 'Favoritos'),
    (CupertinoIcons.person, CupertinoIcons.person_fill, 'Perfil'),
  ];

  Widget _page(int i) => switch (i) {
    0 => const HomeScreen(),
    1 => const SearchScreen(),
    2 => const TicketsScreen(),
    3 => const FavoritesScreen(),
    _ => const ProfileScreen(),
  };

  void _select(int i) {
    if (i == _index) {
      _keys[i].currentState?.popUntil((r) => r.isFirst);
    } else {
      setState(() => _index = i);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final nav = _keys[_index].currentState;
        if (nav != null && nav.canPop()) nav.pop();
      },
      child: Scaffold(
        extendBody: true,
        body: IndexedStack(
          index: _index,
          children: List.generate(
            5,
            (i) => Navigator(
              key: _keys[i],
              onGenerateRoute: (_) => CupertinoPageRoute(builder: (_) => _page(i)),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Glass(
            radius: P.rPill,
            child: SizedBox(
              height: 64,
              child: Row(
                children: List.generate(_tabs.length, (i) {
                  final t = _tabs[i];
                  final active = i == _index;
                  return Expanded(
                    child: Semantics(
                      selected: active,
                      button: true,
                      label: t.$3,
                      child: InkResponse(
                        onTap: () => _select(i),
                        radius: 36,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(active ? t.$2 : t.$1, size: 22, color: active ? P.accent : P.label2),
                            const SizedBox(height: 3),
                            Text(
                              t.$3,
                              style: T.caption.copyWith(
                                fontSize: 10.5,
                                color: active ? P.accent : P.label2,
                                fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Relleno inferior para que el contenido no quede debajo de la tab bar.
const double tabBarSpace = 110;
