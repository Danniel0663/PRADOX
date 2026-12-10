import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pradox/views.dart';

final dashboard = <String, dynamic>{
  'today': '2026-12-10',
  'habits': [
    <String, dynamic>{
      'id': 'sample',
      'title': 'Leer',
      'category': 'learning',
      'scheduled_today': true,
      'done_today': false,
      'reminder': '08:00:00',
    },
  ],
  'stats': <String, dynamic>{
    'planned': 1,
    'done': 0,
    'days': [
      <String, dynamic>{'day': '2026-12-10', 'planned': 1, 'done': 0},
    ],
    'habits': [
      <String, dynamic>{
        'id': 'sample',
        'streak': 0,
        'title': 'Leer',
        'active': true,
        'done': 0,
        'planned': 1,
      },
    ],
  },
  'recommendations': [
    <String, dynamic>{
      'title': 'Prueba en pequeño',
      'text': 'Escoge una sesión corta.',
    },
  ],
};

void main() {
  testWidgets('today renders a habit and routes the check-in action', (
    tester,
  ) async {
    String? checked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: TodayView(
              dashboard: dashboard,
              onAdd: () {},
              onEdit: (_) {},
              onArchive: (_) {},
              onCheck: (habit) => checked = habit['id'] as String,
            ),
          ),
        ),
      ),
    );
    expect(find.text('Mis hábitos'), findsOneWidget);
    expect(find.text('0 de 1'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    expect(checked, 'sample');
  });

  testWidgets('an empty habit title is rejected inline', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: HabitForm())),
    );
    await tester.ensureVisible(find.text('Guardar hábito'));
    await tester.tap(find.text('Guardar hábito'));
    await tester.pumpAndSettle();
    expect(find.text('Escribe un nombre.'), findsOneWidget);
  });

  testWidgets('progress can request the thirty day report', (tester) async {
    int? window;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProgressView(
            dashboard: dashboard,
            window: 7,
            onWindow: (value) => window = value,
          ),
        ),
      ),
    );
    expect(find.text('0% de cumplimiento'), findsOneWidget);
    await tester.tap(find.text('30 días'));
    expect(window, 30);
  });
}
