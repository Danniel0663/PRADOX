import 'package:flutter/material.dart';

import 'diary_glyph.dart';

export 'dashboard_views.dart';
export 'forms.dart';

const moss = Color(0xff63384b);
const ink = Color(0xff33242d);
const soft = Color(0xff66525d);
const paper = Color(0xfff9f2ee);
const line = Color(0xffe7d8da);
const sage = Color(0xfff4e3e6);
const lime = Color(0xfff8d7b7);

class Brand extends StatelessWidget {
  const Brand({super.key});
  @override
  Widget build(BuildContext context) => const Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      DecoratedBox(
        decoration: BoxDecoration(
          color: lime,
          borderRadius: BorderRadius.all(Radius.circular(11)),
        ),
        child: Padding(
          padding: EdgeInsets.all(8),
          child: DiaryGlyph('brand', size: 22, color: moss),
        ),
      ),
      SizedBox(width: 10),
      Text(
        'PRADOX',
        style: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
    ],
  );
}

class CardSurface extends StatelessWidget {
  const CardSurface({required this.child, this.padding = 20, super.key});
  final Widget child;
  final double padding;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      border: Border.all(color: line),
      borderRadius: BorderRadius.circular(17),
    ),
    padding: EdgeInsets.all(padding),
    child: child,
  );
}

class Problem extends StatelessWidget {
  const Problem(this.text, {super.key});
  final String text;
  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(text, style: const TextStyle(color: Color(0xffa12730))),
  );
}

class LoginView extends StatelessWidget {
  const LoginView({
    required this.email,
    required this.password,
    required this.register,
    required this.busy,
    required this.error,
    required this.onToggle,
    required this.onSubmit,
    required this.onDemo,
    super.key,
  });
  final TextEditingController email, password;
  final bool register, busy;
  final String? error;
  final VoidCallback onToggle, onSubmit, onDemo;

  @override
  Widget build(BuildContext context) {
    final form = GlobalKey<FormState>();
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: CardSurface(
              padding: 28,
              child: Form(
                key: form,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Brand(),
                    ),
                    const SizedBox(height: 27),
                    Text(
                      register ? 'Crea tu cuenta' : 'Tu espacio de hábitos',
                      style: const TextStyle(
                        fontSize: 29,
                        height: 1.12,
                        fontWeight: FontWeight.w800,
                        color: ink,
                        letterSpacing: -.8,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Organiza las acciones que quieres repetir y sigue tu progreso.',
                      style: TextStyle(color: soft),
                    ),
                    const SizedBox(height: 21),
                    AutofillGroup(
                      child: Column(
                        children: [
                          TextFormField(
                            controller: email,
                            keyboardType: TextInputType.emailAddress,
                            autofillHints: const [AutofillHints.email],
                            decoration: const InputDecoration(
                              labelText: 'Correo',
                            ),
                            validator: (value) =>
                                value != null && value.contains('@')
                                ? null
                                : 'Escribe tu correo.',
                          ),
                          const SizedBox(height: 13),
                          TextFormField(
                            controller: password,
                            obscureText: true,
                            autofillHints: [
                              register
                                  ? AutofillHints.newPassword
                                  : AutofillHints.password,
                            ],
                            decoration: const InputDecoration(
                              labelText: 'Contraseña',
                            ),
                            validator: (value) =>
                                value != null && value.length >= 6
                                ? null
                                : 'Usa al menos seis caracteres.',
                            onFieldSubmitted: (_) {
                              if (!busy && form.currentState!.validate()) {
                                onSubmit();
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    if (error case final text?) ...[
                      const SizedBox(height: 13),
                      Problem(text),
                    ],
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () {
                              if (form.currentState!.validate()) onSubmit();
                            },
                      child: Text(register ? 'Crear cuenta' : 'Iniciar sesión'),
                    ),
                    TextButton(
                      onPressed: busy ? null : onToggle,
                      child: Text(
                        register ? 'Ya tengo una cuenta' : 'Crear una cuenta',
                      ),
                    ),
                    const Divider(),
                    OutlinedButton.icon(
                      onPressed: busy ? null : onDemo,
                      icon: const Icon(Icons.arrow_outward_rounded, size: 17),
                      label: const Text('Explorar con datos de ejemplo'),
                    ),
                    if (busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: LinearProgressIndicator(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class Shell extends StatelessWidget {
  const Shell({
    required this.page,
    required this.account,
    required this.change,
    required this.onLogout,
    required this.onProfile,
    required this.child,
    super.key,
  });
  final int page;
  final String account;
  final ValueChanged<int> change;
  final VoidCallback? onLogout, onProfile;
  final Widget child;

  static const labels = ['Hoy', 'Progreso', 'Recordatorios'];
  static const icons = [
    Icons.wb_sunny_outlined,
    Icons.bar_chart_rounded,
    Icons.notifications_outlined,
  ];

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, size) {
      final wide = size.maxWidth >= 760;
      return Scaffold(
        appBar: wide
            ? null
            : AppBar(
                backgroundColor: Colors.white,
                title: const Brand(),
                actions: [
                  IconButton(
                    tooltip: 'Zona horaria',
                    onPressed: onProfile,
                    icon: const Icon(Icons.settings_outlined),
                  ),
                  IconButton(
                    tooltip: 'Cerrar sesión',
                    onPressed: onLogout,
                    icon: const Icon(Icons.logout_rounded),
                  ),
                ],
              ),
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (wide)
              Container(
                width: 218,
                padding: const EdgeInsets.fromLTRB(17, 25, 17, 14),
                decoration: const BoxDecoration(
                  color: Color(0xfffff9f4),
                  border: Border(right: BorderSide(color: line)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Brand(),
                    ),
                    const SizedBox(height: 42),
                    for (var index = 0; index < labels.length; index++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(11),
                          ),
                          selected: page == index,
                          selectedTileColor: sage,
                          selectedColor: moss,
                          visualDensity: VisualDensity.compact,
                          leading: Icon(icons[index], size: 21),
                          title: Text(labels[index]),
                          onTap: () => change(index),
                        ),
                      ),
                    const Spacer(),
                    Text(
                      account,
                      overflow: TextOverflow.ellipsis,
                      maxLines: 2,
                      style: const TextStyle(color: soft, fontSize: 12),
                    ),
                    TextButton.icon(
                      onPressed: onProfile,
                      icon: const Icon(Icons.settings_outlined, size: 18),
                      label: const Text('Zona horaria'),
                    ),
                    TextButton.icon(
                      onPressed: onLogout,
                      icon: const Icon(Icons.logout_rounded, size: 18),
                      label: const Text('Cerrar sesión'),
                    ),
                  ],
                ),
              ),
            Expanded(
              child: SafeArea(
                top: false,
                child: SingleChildScrollView(
                  key: ValueKey(page),
                  padding: EdgeInsets.fromLTRB(
                    wide ? 33 : 16,
                    wide ? 32 : 14,
                    wide ? 33 : 16,
                    27,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1080),
                      child: child,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        bottomNavigationBar: wide
            ? null
            : NavigationBar(
                selectedIndex: page,
                onDestinationSelected: change,
                destinations: [
                  for (var i = 0; i < labels.length; i++)
                    NavigationDestination(
                      icon: Icon(icons[i]),
                      label: labels[i],
                    ),
                ],
              ),
      );
    },
  );
}
