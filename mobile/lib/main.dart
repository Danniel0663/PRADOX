import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import 'client.dart';
import 'views.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SemanticsBinding.instance.ensureSemantics();
  runApp(const Pradox());
}

class Pradox extends StatelessWidget {
  const Pradox({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'PRADOX',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: moss,
        primary: moss,
        surface: Colors.white,
      ),
      scaffoldBackgroundColor: paper,
      useMaterial3: true,
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    ),
    home: const Workspace(),
  );
}

class Workspace extends StatefulWidget {
  const Workspace({super.key});
  @override
  State<Workspace> createState() => _WorkspaceState();
}

class _WorkspaceState extends State<Workspace> with WidgetsBindingObserver {
  final client = Client();
  final email = TextEditingController();
  final password = TextEditingController();
  Data? data;
  String? account;
  String? problem;
  bool busy = false;
  bool register = false;
  int page = 0;
  int window = 7;
  int revision = 0;
  Timer? timer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (!busy && account != null) unawaited(refreshQuietly());
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && account != null && !busy) {
      unawaited(refreshQuietly());
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> fetch() async {
    final requestRevision = ++revision;
    final result = await client.request('GET', '/dashboard?window=$window');
    if (!mounted || account == null || requestRevision != revision) return;
    setState(() => data = result);
    try {
      await DeviceReminders.sync(result);
    } catch (_) {
      if (mounted) {
        message('No se pudieron sincronizar los avisos del dispositivo.');
      }
    }
  }

  Future<void> refreshQuietly() async {
    try {
      await fetch();
    } on ApiException catch (error) {
      if (error.status == 401 && mounted) await logout(error.message);
    }
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      problem = null;
    });
    try {
      await action();
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.status == 401 && account != null) {
        await logout(error.message);
      } else {
        setState(() => problem = error.message);
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> enter({bool demo = false}) => run(() async {
    if (Client.publicDemoEnabled) {
      setState(() => account = 'Demo pública');
      await fetch();
      return;
    }
    final demoId = List.generate(
      4,
      (_) => Random.secure().nextInt(65536).toRadixString(16).padLeft(4, '0'),
    ).join();
    final address = demo ? 'demo-$demoId@example.test' : email.text.trim();
    await client.enter(
      register || demo ? 'register' : 'login',
      address,
      demo ? 'demo-$demoId' : password.text,
    );
    if (!mounted) return;
    password.clear();
    setState(() => account = demo ? 'Cuenta de demostración' : address);
    if (demo) {
      Data? first;
      for (final (title, category) in [
        ('Tomar agua al despertar', 'wellness'),
        ('Leer diez páginas', 'learning'),
        ('Caminar veinte minutos', 'movement'),
      ]) {
        final habit = await client.request('POST', '/habits', {
          'title': title,
          'category': category,
          'weekdays': [1, 2, 3, 4, 5, 6, 7],
          'reminder': null,
        });
        first ??= habit;
      }
      await client.request(
        'PUT',
        '/habits/${first!['id']}/completions/${first['starts']}',
        {'done': true},
      );
    }
    await fetch();
  });

  Future<void> logout([String? reason]) async {
    if (!mounted) return;
    client.token = null;
    revision++;
    setState(() {
      data = null;
      account = null;
      page = 0;
      window = 7;
      problem = reason;
    });
    if (reason == null) {
      try {
        await DeviceReminders.clear();
      } catch (_) {
        if (mounted) {
          message('No se pudieron cancelar los avisos del dispositivo.');
        }
      }
    }
  }

  void message(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> edit([Data? habit]) async {
    final value = await showDialog<Data>(
      context: context,
      builder: (_) => HabitForm(habit: habit),
    );
    if (value == null || !mounted) return;
    await run(() async {
      await client.request(
        habit == null ? 'POST' : 'PUT',
        habit == null ? '/habits' : '/habits/${habit['id']}',
        value,
      );
      await fetch();
    });
  }

  Future<void> archive(Data habit) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('¿Archivar hábito?'),
        content: Text(
          '«${habit['title']}» dejará de aparecer en Hoy. Su historial se conserva.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Archivar'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await run(() async {
      await client.request('POST', '/habits/${habit['id']}/archive');
      await fetch();
    });
  }

  Future<void> profile() async {
    final value = await showDialog<String>(
      context: context,
      builder: (_) =>
          ZoneForm(initial: data?['zone'] as String? ?? 'America/Bogota'),
    );
    if (value == null) return;
    await run(() async {
      await client.request('PUT', '/profile', {'zone': value});
      await fetch();
    });
  }

  @override
  Widget build(BuildContext context) {
    if (account == null) {
      if (Client.publicDemoEnabled) {
        return Scaffold(
          body: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'PRADOX',
                      style: Theme.of(context).textTheme.displayMedium,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Organiza tus hábitos, registra sesiones y revisa tu progreso. La demo incluye datos de ejemplo y guarda tus cambios en este navegador.',
                    ),
                    const SizedBox(height: 24),
                    if (problem case final text?) Problem(text),
                    FilledButton(
                      onPressed: busy ? null : () => enter(demo: true),
                      child: const Text('Explorar con datos de ejemplo'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      }
      return LoginView(
        email: email,
        password: password,
        register: register,
        busy: busy,
        error: problem,
        onToggle: () => setState(() {
          register = !register;
          problem = null;
        }),
        onSubmit: () => enter(),
        onDemo: () => enter(demo: true),
      );
    }
    final dashboard = data;
    return Shell(
      page: page,
      account: account!,
      change: (value) => setState(() => page = value),
      onLogout: busy ? null : logout,
      onProfile: busy ? null : profile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (busy) const LinearProgressIndicator(minHeight: 2),
          if (problem case final text?) ...[
            Problem(text),
            const SizedBox(height: 16),
          ],
          if (dashboard == null)
            Center(
              child: FilledButton(
                onPressed: busy ? null : () => run(fetch),
                child: const Text('Cargar tablero'),
              ),
            )
          else
            switch (page) {
              1 => ProgressView(
                dashboard: dashboard,
                window: window,
                onWindow: (value) => run(() async {
                  setState(() => window = value);
                  await fetch();
                }),
              ),
              2 => InboxView(
                dashboard: dashboard,
                onEnable: DeviceReminders.available
                    ? () async {
                        final allowed = await DeviceReminders.enable();
                        if (!mounted) return;
                        if (allowed) {
                          await DeviceReminders.sync(dashboard);
                          if (!mounted) return;
                        }
                        message(
                          allowed
                              ? 'Avisos de Android activados.'
                              : 'Puedes habilitar los avisos en Ajustes.',
                        );
                      }
                    : null,
                onRead: (entry) => run(() async {
                  await client.request(
                    'PUT',
                    '/reminders/${entry['habit_id']}/${entry['day']}/read',
                  );
                  await fetch();
                }),
              ),
              _ => TodayView(
                dashboard: dashboard,
                onAdd: busy ? null : () => edit(),
                onEdit: edit,
                onArchive: archive,
                onCheck: (habit) => run(() async {
                  await client.request(
                    'PUT',
                    '/habits/${habit['id']}/completions/${dashboard['today']}',
                    {'done': habit['done_today'] != true},
                  );
                  await fetch();
                }),
              ),
            },
        ],
      ),
    );
  }
}
