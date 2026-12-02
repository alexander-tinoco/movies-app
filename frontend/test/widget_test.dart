import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prism/core/api.dart';
import 'package:prism/models/models.dart';
import 'package:prism/widgets/prism.dart';

void main() {
  test('ApiException expone errores por campo (422)', () {
    final e = ApiException(422, 'VALIDATION_ERROR', 'Revisa los datos', [
      {'field': 'email', 'message': 'Ese correo ya está registrado.', 'rule': 'database.unique'},
    ]);
    expect(e.fieldErrors['email'], 'Ese correo ya está registrado.');
    expect(e.isNetwork, isFalse);
  });

  test('Movie.fromJson lee géneros y calificación', () {
    final m = Movie.fromJson({
      'id': 1,
      'title': 'Órbita',
      'synopsis': 'x',
      'classification': 'A',
      'durationMinutes': 131,
      'releaseDate': '2026-11-20',
      'ratingAvg': '4.50',
      'ratingsCount': 2,
      'status': 'now_showing',
      'genres': [
        {'id': 3, 'name': 'Ciencia ficción', 'slug': 'ciencia-ficcion'},
      ],
    });
    expect(m.ratingAvg, 4.5);
    expect(m.genreLine, 'Ciencia ficción');
    expect(m.isUpcoming, isFalse);
  });

  testWidgets('EmptyState muestra título y acción', (tester) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: EmptyState(
            icon: Icons.favorite,
            title: 'Sin favoritos',
            message: 'Nada aquí',
            action: 'Explorar',
            onAction: () => tapped = true,
          ),
        ),
      ),
    );
    expect(find.text('Sin favoritos'), findsOneWidget);
    await tester.tap(find.text('Explorar'));
    expect(tapped, isTrue);
  });
}
