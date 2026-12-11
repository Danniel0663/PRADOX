const storageKey = 'pradox-public-v1';
const categories = ['wellness', 'learning', 'movement', 'routine'];
const everyDay = [1, 2, 3, 4, 5, 6, 7];

function clock(zone) {
  const parts = new Intl.DateTimeFormat('en-CA', {
    timeZone: zone, year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', hourCycle: 'h23',
  }).formatToParts(new Date());
  const { year, month, day, hour, minute } = Object.fromEntries(parts.map(({type, value}) => [type, value]));
  return { day: [year, month, day].join('-'), minute: [hour, minute].join(':') };
}

function shift(day, delta) {
  const date = new Date(day);
  date.setUTCDate(date.getUTCDate() + delta);
  return date.toISOString().slice(0, 10);
}

function scheduled(habit, day) {
  const weekday = new Date(day).getUTCDay() || 7;
  return day >= habit.starts && (!habit.archived || day <= habit.archived) && habit.weekdays.includes(weekday);
}

function seed() {
  const zone = 'America/Bogota';
  const today = clock(zone).day;
  const starts = shift(today, -9);
  const habits = [
    ['Tomar agua al despertar', 'wellness', everyDay, '07:30'],
    ['Leer diez páginas', 'learning', everyDay, '20:00'],
    ['Caminar veinte minutos', 'movement', [1, 3, 5, 6], null],
  ].map(([title, category, weekdays, reminder]) => ({
    id: crypto.randomUUID(), title, category, weekdays, reminder, starts, archived: null,
  }));
  const completed = Object.fromEntries(habits.map((habit, index) => [
    habit.id,
    [[0, -1, -2, -3, -5, -6, -7], [-1, -3, -4], [-1, -2, -4, -6, -8]][index]
      .map(offset => shift(today, offset)).filter(day => scheduled(habit, day)),
  ]));
  return { zone, habits, completed, reminders: [] };
}

function summarize(state, today, length) {
  const days = Array.from({length}, (_, index) => ({day: shift(today, index - length + 1), planned: 0, done: 0}));
  const habits = state.habits.map(habit => {
    const history = state.completed[habit.id];
    let planned = 0;
    let done = 0;
    let streak = 0;
    for (const count of days) {
      if (!scheduled(habit, count.day)) continue;
      planned++;
      count.planned++;
      if (history.includes(count.day)) {
        done++;
        count.done++;
      }
    }
    let day = scheduled(habit, today) && !history.includes(today) ? shift(today, -1) : today;
    while (day >= habit.starts) {
      if (scheduled(habit, day)) {
        if (!history.includes(day)) break;
        streak++;
      }
      day = shift(day, -1);
    }
    return {id: habit.id, title: habit.title, planned, done, streak, active: !habit.archived};
  });
  return {days, habits, planned: days.reduce((sum, day) => sum + day.planned, 0),
    done: days.reduce((sum, day) => sum + day.done, 0)};
}

function advice(report) {
  const active = report.habits.filter(habit => habit.active);
  if (!active.length) return [{title: 'Empieza por un hábito', text: 'Elige una acción que puedas terminar en dos minutos.'}];
  const difficult = active.filter(habit => habit.planned >= 3 && habit.done * 2 < habit.planned)
    .sort((a, b) => a.done / a.planned - b.done / b.planned || a.title.localeCompare(b.title))[0];
  if (difficult) return [{title: 'Hazlo más fácil', text: `Completaste ${difficult.done} de ${difficult.planned} sesiones de «${difficult.title}» en 7 días. Prueba una versión de dos minutos.`}];
  const strongest = active.reduce((best, habit) => habit.streak > best.streak ? habit : best);
  if (strongest.streak >= 3) return [{title: 'Repite lo que funciona', text: `«${strongest.title}» lleva ${strongest.streak} sesiones seguidas. Conserva el mismo horario o contexto.`}];
  return [{title: 'Asocia el hábito a una rutina', text: 'Elige un momento concreto, por ejemplo justo después de desayunar, y programa un recordatorio.'}];
}

function dashboard(state, {day: today, minute}, length) {
  const habits = state.habits.filter(habit => !habit.archived).map(habit => ({
    ...habit, scheduled_today: scheduled(habit, today), done_today: state.completed[habit.id].includes(today),
  }));
  const inbox = state.reminders;
  for (const habit of habits) {
    if (habit.scheduled_today && !habit.done_today && habit.reminder && habit.reminder <= minute &&
      !inbox.some(item => item.habit_id === habit.id && item.day === today)) {
      inbox.push({habit_id: habit.id, day: today, read: false});
    }
  }
  const visible = new Map(habits.filter(habit => habit.reminder).map(habit => [habit.id, habit.title]));
  const reminders = inbox.filter(item => visible.has(item.habit_id))
    .sort((a, b) => b.day.localeCompare(a.day) || a.habit_id.localeCompare(b.habit_id))
    .slice(0, 30).map(item => ({...item, title: visible.get(item.habit_id)}));
  const stats = summarize(state, today, length);
  return {today, zone: state.zone, habits, stats, reminders,
    recommendations: advice(length === 7 ? stats : summarize(state, today, 7))};
}

class DemoError extends Error {
  constructor(status, detail) {
    super(detail);
    this.status = status;
  }
}

function habitFields(body) {
  const title = body.title?.trim();
  const {category, weekdays, reminder} = body;
  if (!title || title.length > 70 || !categories.includes(category) ||
    !Array.isArray(weekdays) || !weekdays.length || new Set(weekdays).size !== weekdays.length ||
    weekdays.some(day => !everyDay.includes(day)) ||
    (reminder != null && !/^(?:[01]\d|2[0-3]):[0-5]\d$/.test(reminder))) {
    throw new DemoError(422, 'Revisa los campos ingresados.');
  }
  return {title, category, weekdays: [...weekdays].sort(), reminder: reminder ?? null};
}

function dispatch(state, method, url, body) {
  const now = clock(state.zone);
  const [resource, id, action, day] = url.pathname.split('/').slice(1);
  if (method === 'GET' && resource === 'dashboard') {
    return dashboard(state, now, url.searchParams.get('window') === '30' ? 30 : 7);
  }
  if (method === 'PUT' && resource === 'profile') {
    try {
      if (typeof body.zone !== 'string' || !body.zone) throw new Error();
      clock(body.zone);
    } catch {
      throw new DemoError(422, 'Usa una zona horaria válida, como America/Bogota.');
    }
    state.zone = body.zone;
    return {zone: state.zone};
  }
  if (method === 'POST' && resource === 'habits' && !id) {
    const habit = {...habitFields(body), id: crypto.randomUUID(), starts: now.day, archived: null};
    state.habits.push(habit);
    state.completed[habit.id] = [];
    return habit;
  }
  const habit = state.habits.find(item => item.id === id);
  if (!habit) throw new DemoError(404, 'El hábito no existe.');
  if (method === 'PUT' && resource === 'habits' && !action) {
    if (habit.archived) throw new DemoError(409, 'El hábito está archivado.');
    const values = habitFields(body);
    if (String(values.weekdays) !== String(habit.weekdays)) {
      throw new DemoError(409, 'Para cambiar los días, archiva el hábito y crea uno nuevo.');
    }
    return Object.assign(habit, values);
  }
  if (method === 'POST' && action === 'archive') {
    habit.archived ??= now.day < habit.starts ? habit.starts : now.day;
    return {archived: true};
  }
  if (method === 'PUT' && action === 'completions') {
    if (typeof body.done !== 'boolean') throw new DemoError(422, 'Revisa los campos ingresados.');
    if (!day || day > now.day || !scheduled(habit, day) || habit.archived) {
      throw new DemoError(409, 'La fecha no está disponible para ese hábito.');
    }
    const history = state.completed[id].filter(value => value !== day);
    if (body.done) {
      history.push(day);
      const reminder = state.reminders.find(item => item.habit_id === id && item.day === day);
      if (reminder) reminder.read = true;
    }
    state.completed[id] = history;
    return {day, done: body.done};
  }
  if (method === 'PUT' && resource === 'reminders' && day === 'read') {
    const item = state.reminders.find(entry => entry.habit_id === id && entry.day === action);
    if (!item) throw new DemoError(404, 'El recordatorio no existe.');
    item.read = true;
    return {read: true};
  }
  throw new DemoError(404, 'La operación no existe.');
}

let fallback;
window.pradoxDemoRequest = (method, path, rawBody) => {
  try {
    let raw;
    try { raw = localStorage.getItem(storageKey); } catch { raw = fallback; }
    const state = raw ? JSON.parse(raw) : seed();
    const data = dispatch(state, method, new URL(path, location.origin), JSON.parse(rawBody));
    fallback = JSON.stringify(state);
    try { localStorage.setItem(storageKey, fallback); } catch { /* Keep the current session. */ }
    return JSON.stringify({status: 200, data});
  } catch (error) {
    return JSON.stringify({status: error.status ?? 503, data: {
      detail: error.status ? error.message : 'Los datos de la demo no están disponibles.',
    }});
  }
};
