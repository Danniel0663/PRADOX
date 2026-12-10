from datetime import date, timedelta
import unittest
from uuid import uuid4

from pradox.metrics import active_streak, recommendations, scheduled, summarize


def habit(starts, weekdays=(1, 3, 5), archived=None):
    return {"id": uuid4(), "title": "Leer", "starts": starts, "weekdays": weekdays, "archived": archived}


class MetricsTest(unittest.TestCase):
    def test_weekdays_and_start_are_respected(self):
        monday = date(2026, 12, 7)
        plan = habit(monday)
        self.assertTrue(scheduled(plan, monday))
        self.assertFalse(scheduled(plan, monday + timedelta(days=1)))
        self.assertFalse(scheduled(plan, monday - timedelta(days=3)))

    def test_archiving_preserves_history_without_future_obligations(self):
        monday = date(2026, 12, 7)
        plan = habit(monday, archived=monday + timedelta(days=2))
        report = summarize([plan], {plan["id"]: {monday}}, monday + timedelta(days=5), 7)
        self.assertEqual((report["planned"], report["done"]), (2, 1))
        self.assertFalse(report["habits"][0]["active"])

    def test_incomplete_today_does_not_break_streak_early(self):
        monday = date(2026, 12, 7)
        wednesday = monday + timedelta(days=2)
        friday = monday + timedelta(days=4)
        plan = habit(monday)
        self.assertEqual(active_streak(plan, {monday, wednesday}, friday), 2)
        self.assertEqual(active_streak(plan, {monday}, friday), 0)
        self.assertEqual(active_streak(plan, {monday, wednesday, friday}, friday), 3)

    def test_recommendations_use_recent_counts(self):
        monday = date(2026, 12, 7)
        plan = habit(monday, weekdays=range(1, 8))
        self.assertEqual(recommendations(summarize([], {}, monday, 7))[0]["title"], "Empieza por un hábito")
        today = monday + timedelta(days=6)
        self.assertIn("0 de 7", recommendations(summarize([plan], {}, today, 7))[0]["text"])
        completed = {plan["id"]: {today - timedelta(days=offset) for offset in range(5)}}
        self.assertEqual(recommendations(summarize([plan], completed, today, 7))[0]["title"], "Repite lo que funciona")
