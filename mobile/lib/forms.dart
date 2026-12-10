import 'package:flutter/material.dart';

import 'client.dart';

const categories = {
  'wellness': 'Bienestar',
  'learning': 'Aprendizaje',
  'movement': 'Movimiento',
  'routine': 'Rutina',
};
const days = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];

class HabitForm extends StatefulWidget {
  const HabitForm({this.habit, super.key});
  final Data? habit;
  @override
  State<HabitForm> createState() => _HabitFormState();
}

class _HabitFormState extends State<HabitForm> {
  final form = GlobalKey<FormState>();
  late final title = TextEditingController(
    text: widget.habit?['title'] as String?,
  );
  late final reminder = TextEditingController(
    text: (widget.habit?['reminder'] as String?)?.substring(0, 5),
  );
  late String category = widget.habit?['category'] as String? ?? 'wellness';
  late final Set<int> selected =
      (widget.habit?['weekdays'] as List?)?.cast<int>().toSet() ??
      {1, 2, 3, 4, 5, 6, 7};
  bool invalidDays = false;

  @override
  void dispose() {
    title.dispose();
    reminder.dispose();
    super.dispose();
  }

  void submit() {
    setState(() => invalidDays = selected.isEmpty);
    if (!form.currentState!.validate() || invalidDays) return;
    Navigator.pop(context, {
      'title': title.text.trim(),
      'category': category,
      'weekdays': selected.toList()..sort(),
      'reminder': reminder.text.trim().isEmpty ? null : reminder.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.habit == null ? 'Nuevo hábito' : 'Editar hábito'),
    scrollable: true,
    content: SizedBox(
      width: 420,
      child: Form(
        key: form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              controller: title,
              decoration: const InputDecoration(labelText: 'Nombre del hábito'),
              autofocus: true,
              maxLength: 70,
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Escribe un nombre.'
                  : null,
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField(
              initialValue: category,
              decoration: const InputDecoration(labelText: 'Categoría'),
              items: [
                for (final item in categories.entries)
                  DropdownMenuItem(value: item.key, child: Text(item.value)),
              ],
              onChanged: (value) => setState(() => category = value!),
            ),
            const SizedBox(height: 15),
            const Text(
              'Días programados',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 5),
            if (widget.habit == null)
              Wrap(
                spacing: 5,
                children: [
                  for (var day = 1; day <= 7; day++)
                    FilterChip(
                      label: Text(days[day - 1]),
                      selected: selected.contains(day),
                      onSelected: (value) => setState(() {
                        value ? selected.add(day) : selected.remove(day);
                        if (selected.isNotEmpty) invalidDays = false;
                      }),
                    ),
                ],
              )
            else
              Text(selected.map((day) => days[day - 1]).join(' · ')),
            if (invalidDays)
              const Text(
                'Selecciona al menos un día.',
                style: TextStyle(color: Colors.red),
              ),
            const SizedBox(height: 13),
            TextFormField(
              controller: reminder,
              decoration: const InputDecoration(
                labelText: 'Recordatorio (HH:MM)',
                helperText: 'Opcional · hora local en formato de 24 horas',
              ),
              maxLength: 5,
              validator: (value) =>
                  value == null ||
                      value.trim().isEmpty ||
                      RegExp(
                        r'^([01]\d|2[0-3]):[0-5]\d$',
                      ).hasMatch(value.trim())
                  ? null
                  : 'Usa una hora válida.',
            ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(onPressed: submit, child: const Text('Guardar hábito')),
    ],
  );
}

class ZoneForm extends StatefulWidget {
  const ZoneForm({required this.initial, super.key});
  final String initial;
  @override
  State<ZoneForm> createState() => _ZoneFormState();
}

class _ZoneFormState extends State<ZoneForm> {
  late final zone = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    zone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Zona horaria'),
    content: TextField(
      controller: zone,
      decoration: const InputDecoration(
        labelText: 'Zona IANA',
        hintText: 'America/Bogota',
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () => Navigator.pop(context, zone.text.trim()),
        child: const Text('Guardar zona'),
      ),
    ],
  );
}
