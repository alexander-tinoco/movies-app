import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/api.dart';
import '../core/theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/prism.dart';

final _emailRe = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _hide = true;
  String? _error;

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().login(_email.text.trim(), _password.text);
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on ApiException catch (e) {
      setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text('Inicia sesión', style: T.largeTitle),
            const SizedBox(height: 8),
            Text('Entra para reservar, guardar favoritas y ver tus boletos.', style: T.body.copyWith(color: P.label2)),
            const SizedBox(height: 32),
            const _Label('Correo'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(hintText: 'tu@correo.com'),
              validator: (v) => _emailRe.hasMatch(v?.trim() ?? '') ? null : 'Escribe un correo válido.',
            ),
            const SizedBox(height: 16),
            const _Label('Contraseña'),
            TextFormField(
              controller: _password,
              obscureText: _hide,
              autofillHints: const [AutofillHints.password],
              onFieldSubmitted: (_) => _submit(),
              decoration: InputDecoration(
                hintText: '••••••••',
                suffixIcon: IconButton(
                  tooltip: _hide ? 'Mostrar contraseña' : 'Ocultar contraseña',
                  icon: Icon(_hide ? CupertinoIcons.eye : CupertinoIcons.eye_slash, color: P.label2),
                  onPressed: () => setState(() => _hide = !_hide),
                ),
              ),
              validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña.' : null,
            ),
            if (_error != null) ...[const SizedBox(height: 16), _ErrorBanner(_error!)],
            const SizedBox(height: 28),
            PrismButton('Entrar', loading: _busy, onPressed: _submit),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(route(const RegisterScreen())),
              child: Text('¿No tienes cuenta? Regístrate', style: T.callout.copyWith(color: P.accent)),
            ),
          ],
        ),
      ),
    ),
  );
}

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final Set<int> _genres = {};
  List<Genre> _allGenres = [];
  Map<String, String> _fieldErrors = {};
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    context
        .read<AppState>()
        .genres()
        .then((g) => mounted ? setState(() => _allGenres = g) : null)
        .catchError((_) => null);
  }

  Future<void> _submit() async {
    setState(() => _fieldErrors = {});
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AppState>().register(_name.text.trim(), _email.text.trim(), _password.text, _genres.toList());
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    } on ApiException catch (e) {
      setState(() {
        _fieldErrors = e.fieldErrors;
        _error = e.fieldErrors.isEmpty ? e.message : null;
      });
      _form.currentState!.validate();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(),
    body: SafeArea(
      child: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
          children: [
            Text('Crea tu cuenta', style: T.largeTitle),
            const SizedBox(height: 8),
            Text('Solo toma un minuto.', style: T.body.copyWith(color: P.label2)),
            const SizedBox(height: 28),
            const _Label('Nombre'),
            TextFormField(
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(hintText: 'Nombre y apellido'),
              validator: (v) => _fieldErrors['fullName'] ?? ((v?.trim().length ?? 0) < 2 ? 'Escribe tu nombre.' : null),
            ),
            const SizedBox(height: 16),
            const _Label('Correo'),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(hintText: 'tu@correo.com'),
              validator: (v) =>
                  _fieldErrors['email'] ?? (_emailRe.hasMatch(v?.trim() ?? '') ? null : 'Escribe un correo válido.'),
            ),
            const SizedBox(height: 16),
            const _Label('Contraseña'),
            TextFormField(
              controller: _password,
              obscureText: true,
              decoration: const InputDecoration(hintText: 'Mínimo 8, con mayúscula y número'),
              validator: (v) {
                if (_fieldErrors['password'] != null) return _fieldErrors['password'];
                final s = v ?? '';
                if (s.length < 8) return 'Debe tener al menos 8 caracteres.';
                if (!RegExp(r'[A-Z]').hasMatch(s) || !RegExp(r'\d').hasMatch(s)) {
                  return 'Incluye una mayúscula y un número.';
                }
                return null;
              },
            ),
            if (_allGenres.isNotEmpty) ...[
              const SizedBox(height: 24),
              const _Label('Géneros que te gustan (opcional)'),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final g in _allGenres)
                    GenreChip(
                      g.name,
                      selected: _genres.contains(g.id),
                      onTap: () => setState(() => _genres.contains(g.id) ? _genres.remove(g.id) : _genres.add(g.id)),
                    ),
                ],
              ),
            ],
            if (_error != null) ...[const SizedBox(height: 16), _ErrorBanner(_error!)],
            const SizedBox(height: 28),
            PrismButton('Crear cuenta', loading: _busy, onPressed: _submit),
            const SizedBox(height: 12),
            TextButton(
              onPressed: () => Navigator.of(context).pushReplacement(route(const LoginScreen())),
              child: Text('Ya tengo cuenta', style: T.callout.copyWith(color: P.accent)),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(text, style: T.callout.copyWith(color: P.label2)),
  );
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner(this.message);
  final String message;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(color: P.error.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(P.rSm)),
    child: Row(
      children: [
        const Icon(CupertinoIcons.exclamationmark_circle, color: P.error, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Text(message, style: T.callout.copyWith(color: P.error)),
        ),
      ],
    ),
  );
}
