from datetime import timedelta


def scheduled(habit, day):
    return (day >= habit["starts"] and (habit["archived"] is None or day <= habit["archived"])
            and day.isoweekday() in habit["weekdays"])


def active_streak(habit, completed, today):
    streak = 0
    day = today
    if scheduled(habit, day) and day not in completed:
        day -= timedelta(days=1)
    while day >= habit["starts"]:
        if scheduled(habit, day):
            if day not in completed:
                break
            streak += 1
        day -= timedelta(days=1)
    return streak


def summarize(habits, completions, today, days):
    window = [today - timedelta(days=offset) for offset in reversed(range(days))]
    counts = [{"day": day, "planned": 0, "done": 0} for day in window]
    by_habit = []
    for habit in habits:
        history = completions.get(habit["id"], set())
        planned = done = 0
        for day, count in zip(window, counts):
            if scheduled(habit, day):
                planned += 1
                count["planned"] += 1
                if day in history:
                    done += 1
                    count["done"] += 1
        by_habit.append({"id": habit["id"], "title": habit["title"], "planned": planned,
                         "done": done, "streak": active_streak(habit, history, today),
                         "active": habit["archived"] is None})
    return {"days": counts, "habits": by_habit, "planned": sum(d["planned"] for d in counts),
            "done": sum(d["done"] for d in counts)}


def recommendations(report):
    habits = [habit for habit in report["habits"] if habit["active"]]
    if not habits:
        return [{"title": "Empieza por un hábito", "text": "Elige una acción que puedas terminar en dos minutos."}]
    for habit in sorted(habits, key=lambda item: (item["done"] / max(1, item["planned"]), item["title"])):
        if habit["planned"] >= 3 and habit["done"] * 2 < habit["planned"]:
            return [{"title": "Hazlo más fácil",
                     "text": f"Completaste {habit['done']} de {habit['planned']} sesiones de «{habit['title']}» en 7 días. Prueba una versión de dos minutos."}]
    strongest = max(habits, key=lambda habit: habit["streak"])
    if strongest["streak"] >= 3:
        return [{"title": "Repite lo que funciona",
                 "text": f"«{strongest['title']}» lleva {strongest['streak']} sesiones seguidas. Conserva el mismo horario o contexto."}]
    return [{"title": "Asocia el hábito a una rutina",
             "text": "Elige un momento concreto, por ejemplo justo después de desayunar, y programa un recordatorio."}]
