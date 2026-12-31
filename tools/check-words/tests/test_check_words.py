import contextlib
import io
import pathlib
import tempfile
import unittest

import check_words as cw

HEAD = "Key,Context,Example,Source,es,ru\n"
GOOD = """,,,Play,Jugar,Играть
,,,Need {1},Faltan {1},Нужно {1}
,,,Twice the coins for 30 minutes,2x monedas durante 30 minutos,2x монеты на 30 минут
,,,"12,500 coins",12 500 monedas,12 500 монет
,room 7,,Shop,Tienda,Магазин
,keep,,Run Cup,Copa carrera,Кубок бега
"""
CODE = '''-- "Old text" was here
label.Text = "Play"
other.Text = `Need {if n > 1 then "Shop" else n}`
third.Text = "Twice the coins for " .. minutes .. " minutes"
print(string.format("%s coins", many))
'''


class Words(unittest.TestCase):
    def setUp(self):
        self.folder = tempfile.TemporaryDirectory()
        self.at = pathlib.Path(self.folder.name)
        (self.at / "src").mkdir()
        (self.at / "src/a.luau").write_text(CODE + 'x.Text = "Twice the coins for 30 minutes"\n', encoding="utf-8")

    def tearDown(self):
        self.folder.cleanup()

    def run_it(self, rows, *more):
        (self.at / "Words.csv").write_text(HEAD + rows, encoding="utf-8")
        said = io.StringIO()
        with contextlib.redirect_stdout(said), contextlib.redirect_stderr(said):
            code = cw.main([str(self.at / "Words.csv"), *more])
        return code, said.getvalue()

    def test_a_good_table_is_fine(self):
        code, said = self.run_it(GOOD, "--source", str(self.at / "src"))
        self.assertEqual((code, said), (0, "fine: 6 texts in 2 languages (es, ru)\n"))

    def test_each_planted_fault_is_found_and_only_that(self):
        for row, want in (
            (",,,Play,Jugar,Играть", "the same text as in line 2"),
            (",,,Go home,A casa", "5 cells instead of 6"),
            (",,,Go home,,Домой", "es is missing"),
            (",,,Give {1} to {2},Da {1} a {1},Дай {1} {2}", "es has other parameters"),
            (",room 5,,Home,A la casa,Дом", "es has 9 letters, room for 5"),
            (",,,Go home now,Vete a tu casa ahora mismo,Иди домой", "room for 16"),
            (",,,Go home, A casa,Домой", "es begins or ends with a space"),
            (",,,Go home,A casa,Дoмой", "ru has a Latin letter"),
            (",,,60 gems for you,80 gemas para ti,60 камней тебе", "without 60"),
            (",,,Gems for you,5 gemas para ti,Камни тебе", "5 is not in the English"),
            (",,,{1} {2},{1} {2},{1} {2}", "this row takes every text"),
            (",,,Need help,Pide ayuda,Нужна помощь", "it also takes the text of line 8"),
        ):
            code, said = self.run_it(GOOD + row + "\n")
            self.assertEqual(code, 1, want)
            self.assertIn(want, said)
            self.assertEqual(len(said.strip().splitlines()), 1, said)

    def test_a_text_that_left_the_code_is_found(self):
        code, said = self.run_it(GOOD + ",,,Old text,Texto viejo,Старый текст\n", "--source", str(self.at / "src"))
        self.assertEqual(code, 1)
        self.assertEqual(said, "line 8: no longer in the code: 'Old text'\n")  # it stands only in a comment

    def test_a_text_that_is_put_together_is_not_gone(self):
        (self.at / "src/b.luau").write_text('local verbs = { "Climb", "Swim" }\nx.Text = `{verb} {n}`\ny.Text = "Open: " .. verb\n', encoding="utf-8")
        rows = GOOD + ",,,Climb 3,Trepar 3,Лезть 3\n,,,Open: Swim,Abre: nadar,Открой: плыть\n,,,Fly 3,Volar 3,Лететь 3\n,,,Blue Barn,Granero azul,Синий сарай\n"
        said = self.run_it(rows, "--source", str(self.at / "src"))[1]
        self.assertEqual(said.count("no longer"), 2, said)
        self.assertIn("'Fly 3'", said)
        (self.at / "made.txt").write_text("Blue Barn\nFly 3\n", encoding="utf-8")
        self.assertEqual(self.run_it(rows, "--source", str(self.at / "src"), "--also", str(self.at / "made.txt"))[0], 0)

    def test_what_players_saw_without_a_row(self):
        (self.at / "shown.txt").write_text("Play\nNeed 7\nWelcome back\nLevel 4\nLevel 5\n12 : 30\n", encoding="utf-8")
        code, said = self.run_it(GOOD, "--shown", str(self.at / "shown.txt"))
        self.assertEqual((code, said), (1, "no row: 'Welcome back'\nno row: 'Level 4'\n"))

    def test_not_looked_is_not_fine(self):
        (self.at / "empty").mkdir()
        self.assertEqual(self.run_it(GOOD, "--source", str(self.at / "empty"))[0], 2)
        self.assertEqual(cw.main([str(self.at / "nothing.csv")]), 2)


if __name__ == "__main__":
    unittest.main()
