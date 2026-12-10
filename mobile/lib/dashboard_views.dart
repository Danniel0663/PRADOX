import 'package:flutter/material.dart';

import 'client.dart';
import 'diary_glyph.dart';
import 'forms.dart';
import 'views.dart' show CardSurface, ink, line, moss, sage, soft;

String dayLabel(String iso) {
  final date = DateTime.parse(iso);
  const months = [
    'enero',
    'febrero',
    'marzo',
    'abril',
    'mayo',
    'junio',
    'julio',
    'agosto',
    'septiembre',
    'octubre',
    'noviembre',
    'diciembre',
  ];
  return '${date.day} de ${months[date.month - 1]}';
}

class SectionTitle extends StatelessWidget {
  const SectionTitle({
    required this.title,
    required this.subtitle,
    this.action,
    super.key,
  });
  final String title, subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 24,
    runSpacing: 12,
    alignment: WrapAlignment.spaceBetween,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              title,
              style: const TextStyle(
                color: ink,
                fontSize: 35,
                fontWeight: FontWeight.w800,
                height: 1.10,
                letterSpacing: -1.2,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(subtitle, style: const TextStyle(fontSize: 15, color: soft)),
        ],
      ),
      ?action,
    ],
  );
}

class TodayView extends StatelessWidget {
  const TodayView({
    required this.dashboard,
    required this.onAdd,
    required this.onEdit,
    required this.onArchive,
    required this.onCheck,
    super.key,
  });
  final Data dashboard;
  final VoidCallback? onAdd;
  final ValueChanged<Data> onEdit, onArchive, onCheck;

  @override
  Widget build(BuildContext context) {
    final habits = [...rows(dashboard['habits'])]
      ..sort((left, right) {
        int priority(Data habit) => habit['scheduled_today'] != true
            ? 2
            : habit['done_today'] == true
            ? 1
            : 0;
        final order = priority(left).compareTo(priority(right));
        return order != 0
            ? order
            : (left['title'] as String).compareTo(right['title'] as String);
      });
    final active = habits
        .where((habit) => habit['scheduled_today'] == true)
        .toList();
    final done = active.where((habit) => habit['done_today'] == true).length;
    final denominator = active.length;
    final rate = denominator == 0 ? 0.0 : done / denominator;
    final stats = rows(dashboard['stats']['habits']);
    final advice = rows(dashboard['recommendations']).single;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: 'Mis hábitos',
          subtitle: 'Hoy · ${dayLabel(dashboard['today'] as String)}',
          action: FilledButton.icon(
            onPressed: onAdd,
            icon: const Icon(Icons.add_rounded, size: 19),
            label: const Text('Nuevo hábito'),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.fromLTRB(22, 17, 22, 19),
          decoration: BoxDecoration(
            color: const Color(0xffffe2cb),
            border: Border.all(color: const Color(0xffefc6b0)),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$done de $denominator',
                      style: const TextStyle(
                        color: ink,
                        fontSize: 30,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'Sesiones completadas hoy',
                      style: TextStyle(color: soft),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              SizedBox(
                width: 126,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${(rate * 100).round()}%',
                      style: const TextStyle(
                        color: moss,
                        fontSize: 17,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: rate,
                        minHeight: 7,
                        backgroundColor: const Color(0xffe6baa4),
                        color: moss,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 19),
        LayoutBuilder(
          builder: (context, size) {
            final list = CardSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Rutina',
                    style: TextStyle(
                      color: ink,
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 11),
                  if (habits.isEmpty)
                    const Text(
                      'Crea un hábito para empezar tu rutina.',
                      style: TextStyle(color: soft),
                    ),
                  for (var i = 0; i < habits.length; i++) ...[
                    if (i > 0) const Divider(height: 15),
                    HabitRow(
                      habit: habits[i],
                      streak:
                          stats.firstWhere(
                                (item) => item['id'] == habits[i]['id'],
                              )['streak']
                              as int,
                      onCheck: onCheck,
                      onEdit: onEdit,
                      onArchive: onArchive,
                    ),
                  ],
                ],
              ),
            );
            final tip = Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                color: const Color(0xfffff9f3),
                border: Border.all(color: line),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      color: sage,
                      borderRadius: BorderRadius.all(Radius.circular(10)),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.lightbulb_outline_rounded,
                        color: moss,
                        size: 21,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Recomendación',
                    style: TextStyle(color: soft, fontSize: 13),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    advice['title'] as String,
                    style: const TextStyle(
                      color: ink,
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    advice['text'] as String,
                    style: const TextStyle(color: soft, height: 1.5),
                  ),
                ],
              ),
            );
            final companion = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                WeekStrip(days: rows(dashboard['stats']['days'])),
                const SizedBox(height: 13),
                tip,
              ],
            );
            return size.maxWidth >= 670
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 7, child: list),
                      const SizedBox(width: 17),
                      Expanded(flex: 4, child: companion),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [list, const SizedBox(height: 14), companion],
                  );
          },
        ),
      ],
    );
  }
}

class WeekStrip extends StatelessWidget {
  const WeekStrip({required this.days, super.key});
  final List<Data> days;

  @override
  Widget build(BuildContext context) {
    final week = days.reversed.take(7).toList().reversed;
    return CardSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'Últimos 7 días',
            style: TextStyle(
              color: ink,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              for (final day in week)
                Expanded(
                  child: Tooltip(
                    message:
                        '${dayLabel(day['day'] as String)} · ${day['done']} de ${day['planned']}',
                    child: Column(
                      children: [
                        Text(
                          (day['day'] as String).substring(8),
                          style: const TextStyle(color: soft, fontSize: 11),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: day['done'] == 0 ? line : moss,
                            ),
                            color: day['done'] == 0 ? Colors.transparent : moss,
                          ),
                          child: day['done'] == 0
                              ? null
                              : const Icon(
                                  Icons.check,
                                  color: Colors.white,
                                  size: 12,
                                ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class HabitRow extends StatelessWidget {
  const HabitRow({
    required this.habit,
    required this.streak,
    required this.onCheck,
    required this.onEdit,
    required this.onArchive,
    super.key,
  });
  final Data habit;
  final int streak;
  final ValueChanged<Data> onCheck, onEdit, onArchive;

  @override
  Widget build(BuildContext context) {
    final title = habit['title'] as String;
    final complete = habit['done_today'] == true;
    final scheduled = habit['scheduled_today'] == true;
    final category = habit['category'] as String;
    final reminder = (habit['reminder'] as String?)?.substring(0, 5);
    return Row(
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: sage,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Padding(
            padding: const EdgeInsets.all(9),
            child: DiaryGlyph(category, color: moss, size: 20),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  color: ink,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                [
                  categories[category],
                  ?reminder,
                  if (streak > 0) 'Racha: $streak',
                  if (!scheduled) 'Sin sesión hoy',
                ].join(' · '),
                style: const TextStyle(fontSize: 12, color: soft),
              ),
            ],
          ),
        ),
        Tooltip(
          message: complete ? 'Desmarcar $title' : 'Completar $title',
          child: Checkbox(
            value: complete,
            onChanged: scheduled ? (_) => onCheck(habit) : null,
            semanticLabel: complete ? 'Desmarcar $title' : 'Completar $title',
          ),
        ),
        PopupMenuButton<String>(
          tooltip: 'Opciones de $title',
          icon: const Icon(Icons.more_vert, size: 20),
          onSelected: (action) =>
              action == 'edit' ? onEdit(habit) : onArchive(habit),
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Editar')),
            PopupMenuItem(value: 'archive', child: Text('Archivar')),
          ],
        ),
      ],
    );
  }
}

class ProgressView extends StatelessWidget {
  const ProgressView({
    required this.dashboard,
    required this.window,
    required this.onWindow,
    super.key,
  });
  final Data dashboard;
  final int window;
  final ValueChanged<int> onWindow;

  @override
  Widget build(BuildContext context) {
    final report = dashboard['stats'] as Data;
    final done = report['done'] as int;
    final planned = report['planned'] as int;
    final rate = planned == 0 ? 0 : (100 * done / planned).round();
    final chart = rows(report['days']);
    final habits = rows(report['habits']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: 'Mi progreso',
          subtitle: 'Cumplimiento de tus sesiones programadas.',
          action: SegmentedButton<int>(
            segments: const [
              ButtonSegment(value: 7, label: Text('7 días')),
              ButtonSegment(value: 30, label: Text('30 días')),
            ],
            selected: {window},
            onSelectionChanged: (values) {
              if (values.single != window) onWindow(values.single);
            },
          ),
        ),
        const SizedBox(height: 20),
        CardSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '$rate% de cumplimiento',
                style: const TextStyle(
                  color: ink,
                  fontSize: 25,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '$done de $planned sesiones · últimos $window días',
                style: const TextStyle(color: soft),
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  for (final count in chart)
                    Expanded(
                      child: Tooltip(
                        message:
                            '${dayLabel(count['day'] as String)} · ${count['done']} de ${count['planned']}',
                        child: Column(
                          children: [
                            Container(
                              height: count['done'] == 0
                                  ? 4
                                  : 16 +
                                        60 *
                                            (count['done'] as int) /
                                            (count['planned'] as int),
                              margin: const EdgeInsets.symmetric(horizontal: 2),
                              decoration: BoxDecoration(
                                color: count['done'] == 0 ? line : moss,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                            if (window == 7)
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  (count['day'] as String).substring(8),
                                  style: const TextStyle(
                                    color: soft,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CardSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Por hábito',
                style: TextStyle(
                  color: ink,
                  fontSize: 21,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (habits.isEmpty)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: Text('Aún no hay sesiones en tu historial.'),
                ),
              for (final habit in habits)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(habit['title'] as String),
                  subtitle: Text(
                    habit['active'] == true
                        ? 'Racha actual: ${habit['streak']}'
                        : 'Archivado',
                  ),
                  trailing: Text(
                    '${habit['done']} / ${habit['planned']}',
                    style: const TextStyle(
                      color: moss,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class InboxView extends StatelessWidget {
  const InboxView({
    required this.dashboard,
    required this.onRead,
    this.onEnable,
    super.key,
  });
  final Data dashboard;
  final ValueChanged<Data> onRead;
  final VoidCallback? onEnable;

  @override
  Widget build(BuildContext context) {
    final entries = rows(dashboard['reminders']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(
          title: 'Recordatorios pendientes',
          subtitle: 'Avisos de los hábitos con horario configurado.',
          action: onEnable == null
              ? null
              : FilledButton.icon(
                  onPressed: onEnable,
                  icon: const Icon(Icons.notifications_active_outlined),
                  label: const Text('Activar avisos de Android'),
                ),
        ),
        const SizedBox(height: 20),
        CardSurface(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (entries.isEmpty)
                const Text(
                  'No hay avisos. Puedes añadir una hora al crear o editar un hábito.',
                  style: TextStyle(color: soft),
                ),
              for (final entry in entries)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    entry['read'] == true
                        ? Icons.done_all
                        : Icons.notifications_active_outlined,
                    color: moss,
                  ),
                  title: Text(entry['title'] as String),
                  subtitle: Text(dayLabel(entry['day'] as String)),
                  trailing: entry['read'] == true
                      ? const Text('Leído')
                      : IconButton(
                          tooltip: 'Marcar aviso como leído',
                          onPressed: () => onRead(entry),
                          icon: const Icon(Icons.done),
                        ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
