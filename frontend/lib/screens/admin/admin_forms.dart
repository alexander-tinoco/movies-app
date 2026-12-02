import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/api.dart';
import '../../core/format.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../state/app_state.dart';
import '../../widgets/prism.dart';

/// Base de los formularios de admin: muestra errores por campo que manda la API (422).
abstract class _FormState<W extends StatefulWidget> extends State<W> {
  final form = GlobalKey<FormState>();
  Map<String, String> fieldErrors = {};
  String? error;
  bool busy = false;

  Api get api => context.read<AppState>().api;

  Future<void> submit(Future<void> Function() action) async {
    setState(() {
      fieldErrors = {};
      error = null;
    });
    if (!form.currentState!.validate()) return;
    setState(() => busy = true);
    try {
      await action();
      if (mounted) {
        toast(context, 'Guardado');
        Navigator.of(context).pop(true);
      }
    } on ApiException catch (e) {
      setState(() {
        fieldErrors = e.fieldErrors;
        error = e.fieldErrors.isEmpty ? e.message : 'Revisa los campos marcados.';
      });
      form.currentState!.validate();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String? Function(String?) req(String field, {int min = 1}) =>
      (v) =>
          fieldErrors[field] ??
          ((v?.trim().length ?? 0) < min ? (min > 1 ? 'Mínimo $min caracteres.' : 'Obligatorio.') : null);

  String? Function(String?) num_(String field, {num min = 0, num max = 100000}) => (v) {
    if (fieldErrors[field] != null) return fieldErrors[field];
    final n = num.tryParse(v ?? '');
    if (n == null) return 'Escribe un número.';
    if (n < min || n > max) return 'Entre $min y $max.';
    return null;
  };

  Widget scaffold(String title, List<Widget> fields) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          ...fields.expand((f) => [f, const SizedBox(height: 14)]),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(error!, style: T.callout.copyWith(color: P.error)),
            ),
          PrismButton('Guardar', loading: busy, onPressed: save),
        ],
      ),
    ),
  );

  void save();
}

InputDecoration _dec(String label) => InputDecoration(labelText: label);

Widget _dropdown<V>(
  String label,
  V? value,
  Map<V, String> items,
  ValueChanged<V?> onChanged, {
  String? Function(V?)? validator,
}) => DropdownButtonFormField<V>(
  initialValue: value,
  decoration: _dec(label),
  items: items.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
  onChanged: onChanged,
  validator: validator ?? (v) => v == null ? 'Obligatorio.' : null,
);

Future<DateTime?> pickDateTime(BuildContext context, DateTime initial, {bool time = true}) async {
  final d = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime.now().subtract(const Duration(days: 365)),
    lastDate: DateTime.now().add(const Duration(days: 730)),
  );
  if (d == null || !time || !context.mounted) return d;
  final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
  if (t == null) return null;
  return DateTime(d.year, d.month, d.day, t.hour, t.minute);
}

class _DateField extends StatelessWidget {
  const _DateField({required this.label, required this.value, required this.onTap, this.error, this.time = true});
  final String label;
  final DateTime value;
  final VoidCallback onTap;
  final String? error;
  final bool time;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: InputDecorator(
      decoration: _dec(label).copyWith(errorText: error, suffixIcon: const Icon(CupertinoIcons.calendar)),
      child: Text(time ? dateTimeLong(value) : dayLong(value), style: T.body),
    ),
  );
}

// ── Película ──────────────────────────────────────────────

class MovieForm extends StatefulWidget {
  const MovieForm({super.key, this.movie});
  final Movie? movie;
  @override
  State<MovieForm> createState() => _MovieFormState();
}

class _MovieFormState extends _FormState<MovieForm> {
  late final m = widget.movie;
  late final _title = TextEditingController(text: m?.title);
  late final _synopsis = TextEditingController(text: m?.synopsis);
  late final _duration = TextEditingController(text: m == null ? '' : '${m!.durationMinutes}');
  late final _trailer = TextEditingController(text: m?.trailerUrl);
  late String? _class = m?.classification;
  late String _status = m?.status ?? 'upcoming';
  late String? _palette = m?.artPalette ?? 'orbita';
  late DateTime _release = m?.releaseDate ?? DateTime.now().add(const Duration(days: 14));
  late final Set<int> _genres = {...?m?.genres.map((g) => g.id)};
  List<Genre> _all = [];

  @override
  void initState() {
    super.initState();
    context.read<AppState>().genres().then((g) => mounted ? setState(() => _all = g) : null);
  }

  @override
  void save() => submit(() async {
    final body = {
      'title': _title.text.trim(),
      'synopsis': _synopsis.text.trim(),
      'classification': _class,
      'durationMinutes': int.parse(_duration.text),
      'releaseDate': isoDate(_release),
      'trailerUrl': _trailer.text.trim().isEmpty ? null : _trailer.text.trim(),
      'artPalette': _palette,
      'status': _status,
      'genreIds': _genres.toList(),
    };
    m == null ? await api.post('/admin/movies', body) : await api.put('/admin/movies/${m!.id}', body);
  });

  @override
  Widget build(BuildContext context) => scaffold(m == null ? 'Nueva película' : 'Editar película', [
    TextFormField(controller: _title, decoration: _dec('Título'), validator: req('title')),
    TextFormField(
      controller: _synopsis,
      maxLines: 4,
      decoration: _dec('Sinopsis'),
      validator: req('synopsis', min: 10),
    ),
    Row(
      children: [
        Expanded(
          child: _dropdown('Clasificación', _class, {
            for (final c in ['AA', 'A', 'B', 'B15', 'C', 'D']) c: c,
          }, (v) => setState(() => _class = v)),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: TextFormField(
            controller: _duration,
            keyboardType: TextInputType.number,
            decoration: _dec('Duración (min)'),
            validator: num_('durationMinutes', min: 1, max: 600),
          ),
        ),
      ],
    ),
    _DateField(
      label: 'Fecha de estreno',
      value: _release,
      time: false,
      error: fieldErrors['releaseDate'],
      onTap: () async {
        final d = await pickDateTime(context, _release, time: false);
        if (d != null) setState(() => _release = d);
      },
    ),
    _dropdown('Estado', _status, const {
      'now_showing': 'En cartelera',
      'upcoming': 'Próximamente',
      'archived': 'Archivada',
    }, (v) => setState(() => _status = v!)),
    _dropdown('Arte del póster', _palette, {for (final p in palettes.keys) p: p}, (v) => setState(() => _palette = v)),
    TextFormField(
      controller: _trailer,
      decoration: _dec('URL del tráiler (opcional)'),
      validator: (v) => fieldErrors['trailerUrl'],
    ),
    Text('Géneros', style: T.callout.copyWith(color: fieldErrors['genreIds'] != null ? P.error : P.label2)),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final g in _all)
          GenreChip(
            g.name,
            selected: _genres.contains(g.id),
            onTap: () => setState(() => _genres.contains(g.id) ? _genres.remove(g.id) : _genres.add(g.id)),
          ),
      ],
    ),
    if (fieldErrors['genreIds'] != null) Text(fieldErrors['genreIds']!, style: T.caption.copyWith(color: P.error)),
  ]);
}

// ── Evento ────────────────────────────────────────────────

class EventForm extends StatefulWidget {
  const EventForm({super.key, this.event});
  final EventItem? event;
  @override
  State<EventForm> createState() => _EventFormState();
}

class _EventFormState extends _FormState<EventForm> {
  late final e = widget.event;
  late final _title = TextEditingController(text: e?.title);
  late final _desc = TextEditingController(text: e?.description);
  late final _capacity = TextEditingController(text: e?.capacity?.toString() ?? '');
  late String? _type = e?.type ?? 'special';
  late int? _cinema = e?.cinemaId;
  late DateTime _start = e?.startsAt.toLocal() ?? DateTime.now().add(const Duration(days: 7));
  List<Cinema> _cinemas = [];

  @override
  void initState() {
    super.initState();
    context.read<AppState>().cinemas().then((c) => mounted ? setState(() => _cinemas = c) : null);
  }

  @override
  void save() => submit(() async {
    final body = {
      'title': _title.text.trim(),
      'type': _type,
      'description': _desc.text.trim(),
      'cinemaId': _cinema,
      'startsAt': _start.toUtc().toIso8601String(),
      'endsAt': _start.add(const Duration(hours: 3)).toUtc().toIso8601String(),
      'capacity': _capacity.text.isEmpty ? null : int.parse(_capacity.text),
      'artPalette': palettes.keys.elementAt((_title.text.length) % palettes.length),
    };
    e == null ? await api.post('/admin/events', body) : await api.put('/admin/events/${e!.id}', body);
  });

  @override
  Widget build(BuildContext context) => scaffold(e == null ? 'Nuevo evento' : 'Editar evento', [
    TextFormField(controller: _title, decoration: _dec('Título'), validator: req('title', min: 3)),
    _dropdown('Tipo', _type, EventItem.typeLabels, (v) => setState(() => _type = v)),
    TextFormField(
      controller: _desc,
      maxLines: 3,
      decoration: _dec('Descripción'),
      validator: req('description', min: 10),
    ),
    _dropdown<int>(
      'Cine',
      _cinema,
      {for (final c in _cinemas) c.id: c.name},
      (v) => setState(() => _cinema = v),
      validator: (_) => null,
    ),
    _DateField(
      label: 'Inicio',
      value: _start,
      error: fieldErrors['startsAt'],
      onTap: () async {
        final d = await pickDateTime(context, _start);
        if (d != null) setState(() => _start = d);
      },
    ),
    TextFormField(
      controller: _capacity,
      keyboardType: TextInputType.number,
      decoration: _dec('Cupo (opcional)'),
      validator: (v) => (v ?? '').isEmpty ? fieldErrors['capacity'] : num_('capacity', min: 1, max: 5000)(v),
    ),
  ]);
}

// ── Función ───────────────────────────────────────────────

class ShowtimeForm extends StatefulWidget {
  const ShowtimeForm({super.key, this.showtime});
  final Showtime? showtime;
  @override
  State<ShowtimeForm> createState() => _ShowtimeFormState();
}

class _ShowtimeFormState extends _FormState<ShowtimeForm> {
  late final s = widget.showtime;
  late final _price = TextEditingController(text: s == null ? '85' : '${s!.price}');
  late int? _movie = s?.movieId;
  late int? _room = s?.roomId;
  late String _lang = s?.language ?? 'sub';
  late DateTime _start = s?.startsAt.toLocal() ?? DateTime.now().add(const Duration(days: 1));
  List<Movie> _movies = [];
  List<Room> _rooms = [];

  @override
  void initState() {
    super.initState();
    () async {
      final m = (await api.get('/admin/movies'))['data'] as List;
      final r = (await api.get('/admin/rooms'))['data'] as List;
      if (!mounted) return;
      setState(() {
        _movies = m.map((x) => Movie.fromJson(x as Map<String, dynamic>)).where((x) => x.status != 'archived').toList();
        _rooms = r.map((x) => Room.fromJson(x as Map<String, dynamic>)).toList();
      });
    }();
  }

  @override
  void save() => submit(() async {
    final body = {'startsAt': _start.toUtc().toIso8601String(), 'language': _lang, 'price': num.parse(_price.text)};
    s == null
        ? await api.post('/admin/showtimes', {...body, 'movieId': _movie, 'roomId': _room})
        : await api.put('/admin/showtimes/${s!.id}', body);
  });

  @override
  Widget build(BuildContext context) => scaffold(s == null ? 'Nueva función' : 'Editar función', [
    if (s == null) ...[
      _dropdown<int>('Película', _movie, {for (final m in _movies) m.id: m.title}, (v) => setState(() => _movie = v)),
      _dropdown<int>('Sala', _room, {
        for (final r in _rooms) r.id: '${r.cinema?.name ?? ''} · ${r.name} (${r.format})',
      }, (v) => setState(() => _room = v)),
    ] else
      Text('${s!.movie?.title} · ${s!.room?.cinema?.name ?? ''} ${s!.room?.name ?? ''}', style: T.headline),
    _DateField(
      label: 'Fecha y hora',
      value: _start,
      error: fieldErrors['startsAt'],
      onTap: () async {
        final d = await pickDateTime(context, _start);
        if (d != null) setState(() => _start = d);
      },
    ),
    _dropdown('Idioma', _lang, const {'sub': 'Subtitulada', 'dub': 'Doblada'}, (v) => setState(() => _lang = v!)),
    TextFormField(
      controller: _price,
      keyboardType: TextInputType.number,
      decoration: _dec('Precio por asiento'),
      validator: num_('price', max: 5000),
    ),
  ]);
}

// ── Sala ──────────────────────────────────────────────────

class RoomForm extends StatefulWidget {
  const RoomForm({super.key, this.room});
  final Room? room;
  @override
  State<RoomForm> createState() => _RoomFormState();
}

class _RoomFormState extends _FormState<RoomForm> {
  late final r = widget.room;
  late final _name = TextEditingController(text: r?.name);
  late final _rows = TextEditingController(text: r == null ? '8' : '${r!.rowsCount}');
  late final _per = TextEditingController(text: r == null ? '12' : '${r!.seatsPerRow}');
  late String _format = r?.format ?? '2D';
  late int? _cinema = r?.cinemaId;
  List<Cinema> _cinemas = [];

  @override
  void initState() {
    super.initState();
    context.read<AppState>().cinemas().then((c) => mounted ? setState(() => _cinemas = c) : null);
  }

  @override
  void save() => submit(() async {
    if (r == null) {
      await api.post('/admin/rooms', {
        'cinemaId': _cinema,
        'name': _name.text.trim(),
        'format': _format,
        'rowsCount': int.parse(_rows.text),
        'seatsPerRow': int.parse(_per.text),
        'accessibleSeats': ['A1', 'A2'],
      });
    } else {
      await api.put('/admin/rooms/${r!.id}', {'name': _name.text.trim(), 'format': _format});
    }
  });

  @override
  Widget build(BuildContext context) => scaffold(r == null ? 'Nueva sala' : 'Editar sala', [
    if (r == null)
      _dropdown<int>('Cine', _cinema, {for (final c in _cinemas) c.id: c.name}, (v) => setState(() => _cinema = v)),
    TextFormField(controller: _name, decoration: _dec('Nombre'), validator: req('name')),
    _dropdown('Formato', _format, {
      for (final f in ['2D', '3D', 'IMAX', 'VIP', '4DX']) f: f,
    }, (v) => setState(() => _format = v!)),
    if (r == null)
      Row(
        children: [
          Expanded(
            child: TextFormField(
              controller: _rows,
              keyboardType: TextInputType.number,
              decoration: _dec('Filas'),
              validator: num_('rowsCount', min: 1, max: 26),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TextFormField(
              controller: _per,
              keyboardType: TextInputType.number,
              decoration: _dec('Asientos por fila'),
              validator: num_('seatsPerRow', min: 1, max: 40),
            ),
          ),
        ],
      )
    else
      Text(
        'El mapa de asientos (${r!.rowsCount} × ${r!.seatsPerRow}) no se modifica para no afectar reservas.',
        style: T.caption,
      ),
    if (r == null) Text('Se generan los asientos automáticamente; A1 y A2 quedan como accesibles.', style: T.caption),
  ]);
}
