"""Checks for tools/roadmap_close.py (run: python3 tools/test_roadmap_close.py)."""
import pathlib
import tempfile
import unittest

from roadmap_close import PART, check, close_rows, main, note_log, order_names, parse_ids, resolve

DOC = ("\ufeff# TODO\n\n| Row | Item |\n|---|---|\n| 54 | a |\n| 541 | b |\n"
       "| T5.Q24 | c |\n| 6.44 | d |\n| 35, 36 | e |\ntext 54 stays\r\n")


class ParseTests(unittest.TestCase):
    def test_forms(self):
        self.assertEqual(parse_ids("Fixes it.\nCloses row 54\n"), [["54"]])
        self.assertEqual(parse_ids("closes rows 22, 27."), [["22", "27"]])
        self.assertEqual(parse_ids("- Closes row T5.Q24\nCloses row 6.44"), [["T5.Q24"], ["6.44"]])
        self.assertEqual(parse_ids("Closes rows 1 and 2"), [["1", "2"]])
        self.assertEqual(parse_ids("This closes row 5 mid-sentence"), [])
        self.assertEqual(parse_ids(None), [])

    def test_stops_at_first_non_id(self):
        self.assertEqual(parse_ids("Closes row 54 for the ruck"), [["54"]])
        self.assertEqual(parse_ids("Closes row 25 (see Id column)"), [["25"]])
        self.assertEqual(parse_ids("Closes row 5 (partly, see 12)"), [["5"]])
        self.assertEqual(parse_ids("Closes rows 22 and 27 except T5"), [["22", "27"]])
        self.assertEqual(parse_ids("Closes row Id"), [])


class CloseTests(unittest.TestCase):
    def test_exact_first_cell_only(self):
        new, closed = close_rows(DOC, ["54", "T5.Q24"])
        self.assertEqual(closed, ["54", "T5.Q24"])
        self.assertIn("| 541 | b |", new)
        self.assertIn("text 54 stays", new)
        self.assertNotIn("| 54 | a |", new)
        self.assertTrue(new.startswith("\ufeff# TODO\n"))

    def test_other_bytes_unchanged(self):
        new, _ = close_rows(DOC, ["6.44"])
        self.assertEqual(new, DOC.replace("| 6.44 | d |\n", ""))

    def test_combined_cell_only(self):
        doc = DOC + "| 35 | x |\n| 36 | y |\n"
        new, closed = close_rows(doc, resolve(doc, parse_ids("Closes rows 35, 36")))
        self.assertEqual(closed, ["35, 36"])
        self.assertIn("| 35 | x |", new)
        self.assertIn("| 36 | y |", new)

    def test_singles_without_combined_row(self):
        self.assertEqual(resolve(DOC, parse_ids("Closes rows 54, 6.44")), ["54", "6.44"])

    def test_header_never_closed(self):
        self.assertEqual(resolve(DOC, parse_ids("Closes row Row")), [])

    def test_no_match(self):
        self.assertEqual(close_rows(DOC, ["999"]), (DOC, []))

    def test_main_writes_and_dry_run(self):
        with tempfile.TemporaryDirectory() as d:
            todo, body = pathlib.Path(d, "TODO.md"), pathlib.Path(d, "body.txt")
            todo.write_bytes(DOC.encode("utf-8"))
            body.write_text("Closes row 54", encoding="utf-8")
            main(["--body-file", str(body), "--todo", str(todo), "--dry-run"])
            self.assertEqual(todo.read_bytes(), DOC.encode("utf-8"))
            main(["--body-file", str(body), "--todo", str(todo)])
            self.assertEqual(todo.read_bytes(), DOC.replace("| 54 | a |\n", "").encode("utf-8"))

    def test_main_closes_across_files(self):
        # Section V rows (V2, V3, V5 to V9) live in TODO_RULINGS.md, not TODO.md.
        with tempfile.TemporaryDirectory() as d:
            todo, rul = pathlib.Path(d, "TODO.md"), pathlib.Path(d, "TODO_RULINGS.md")
            body = pathlib.Path(d, "body.txt")
            rules = "# Rulings\n\n| Id | What |\n|---|---|\n| V2 | streamers |\n| V3 | sparkles |\n"
            todo.write_bytes(DOC.encode("utf-8"))
            rul.write_bytes(rules.encode("utf-8"))
            body.write_text("Closes row V2", encoding="utf-8")
            both = ["--todo", str(todo), "--todo", str(rul)]
            self.assertEqual(main(["--check", "--body-file", str(body), "--todo", str(todo)]), 1)
            self.assertEqual(main(["--check", "--body-file", str(body)] + both), 0)
            main(["--body-file", str(body)] + both)
            self.assertEqual(todo.read_bytes(), DOC.encode("utf-8"))
            self.assertEqual(rul.read_bytes(), rules.replace("| V2 | streamers |\n", "").encode("utf-8"))


class PartTests(unittest.TestCase):
    def test_part_forms(self):
        self.assertEqual(parse_ids("Part of row 142\n", PART), [["142"]])
        self.assertEqual(parse_ids("- part of rows 131, 132", PART), [["131", "132"]])
        self.assertEqual(parse_ids("Closes row 54", PART), [])

    def test_note_goes_to_the_log(self):
        log, noted = note_log("", ["54"], "1600", "Legacy: the 2010 start.")
        self.assertEqual(noted, ["54"])
        self.assertTrue(log.startswith("# Merged toward open rows"))
        self.assertTrue(log.endswith("\n- 54: Merged #1600: Legacy: the 2010 start.\n"))

    def test_note_once_per_row_and_pr(self):
        log, _ = note_log("", ["54", "6.44"], "1600", "T")
        again, noted = note_log(log, ["54", "6.44"], "1600", "T")
        self.assertEqual((again, noted), (log, []))
        more, noted = note_log(log, ["54"], "16001", "U")
        self.assertEqual(noted, ["54"])
        self.assertIn("- 54: Merged #16001: U.\n", more)

    def test_main_closes_and_notes(self):
        with tempfile.TemporaryDirectory() as d:
            todo, body = pathlib.Path(d, "TODO.md"), pathlib.Path(d, "body.txt")
            todo.write_bytes(DOC.encode("utf-8"))
            body.write_text("Closes row 54\nPart of row 6.44", encoding="utf-8")
            main(["--body-file", str(body), "--todo", str(todo), "--pr", "9", "--title", "Grounds"])
            out = todo.read_bytes().decode("utf-8")
            self.assertEqual(out, DOC.replace("| 54 | a |\n", ""))
            log_path = pathlib.Path(d, "TODO_MERGED.md")
            log = log_path.read_text(encoding="utf-8")
            self.assertIn("- 6.44: Merged #9: Grounds.\n", log)
            self.assertNotIn("- 54:", log)
            # A rebuild of the same notes PR finds nothing left to change.
            todo.write_bytes(out.encode("utf-8"))
            body.write_text("Part of row 6.44", encoding="utf-8")
            main(["--body-file", str(body), "--todo", str(todo), "--pr", "9", "--title", "Grounds"])
            self.assertEqual(log_path.read_text(encoding="utf-8"), log)


class CheckTests(unittest.TestCase):
    def test_needs_a_row(self):
        self.assertIsNotNone(check("Fixes the ruck.", DOC))
        self.assertIsNone(check("Closes row 54", DOC))
        self.assertIsNone(check("Part of row T5.Q24\nRow T5.Q24 still accurate", DOC))
        self.assertIsNone(check("No row: CI retry for a flaky mirror", DOC))
        self.assertIsNotNone(check("No row:", DOC))

    def test_unknown_row_fails(self):
        self.assertIn("999", check("Part of row 999", DOC))
        self.assertIn("999", check("Closes rows 54, 999", DOC))


ORDERED = ("# TODO\n\n## Order of work (2026-11-10)\n\n0. Now: row 54, then 6.44 (rule 2.76, #1707).\n"
           "1. Then 49/50 and T5.Q24's look.\n\n## A. Build now\n\n| Row | Item |\n|---|---|\n"
           "| 54 | a |\n| 541 | b |\n| T5.Q24 | c |\n| 6.44 | d |\n| 49 | e |\n| 77 | f |\n| 35, 36 | g |\n")


class StaleTests(unittest.TestCase):
    """Director 2026-12-04: "we just have to make sure the todo.md never goes stale"."""

    def test_part_needs_edit_or_still_accurate(self):
        err = check("Part of row 541", DOC)
        self.assertIn("Row 541 still accurate", err)
        self.assertIsNone(check("Part of row 541\nRow 541 still accurate", DOC))
        self.assertIsNone(check("Part of row 541\n- Row 541 is still accurate.", DOC))
        self.assertIsNotNone(check("Part of row 541\nRow 54 still accurate", DOC))
        self.assertIsNotNone(check("Part of row 541\nThe row 541 still accurate mid-line", DOC))

    def test_part_with_row_edited(self):
        head = DOC.replace("| 541 | b |", "| 541 | b, left: one thing |")
        self.assertIsNone(check("Part of row 541", head, DOC))
        self.assertIsNotNone(check("Part of row 541", DOC, DOC))
        # Editing another row does not count.
        self.assertIsNotNone(check("Part of row 541", DOC.replace("| 54 | a |", "| 54 | a2 |"), DOC))

    def test_part_of_several_rows_each_needs_its_line(self):
        self.assertIn("6.44", check("Part of rows 541, 6.44\nRow 541 still accurate", DOC))
        self.assertIsNone(check("Part of rows 541, 6.44\nRows 541, 6.44 still accurate", DOC))

    def test_part_and_closes_same_row(self):
        self.assertIsNone(check("Closes row 541\nPart of row 541", DOC))

    def test_closes_needs_order_list_clear(self):
        self.assertIn("Order of work", check("Closes row 54", ORDERED))
        self.assertIn("6.44", check("Closes row 6.44", ORDERED))
        self.assertIn("49", check("Closes row 49", ORDERED))
        self.assertIn("T5.Q24", check("Closes row T5.Q24", ORDERED))
        self.assertIsNone(check("Closes row 541", ORDERED))
        self.assertIsNone(check("Closes row 77", ORDERED))
        self.assertIsNone(check("Closes row 54", ORDERED.replace("row 54, then ", "")))

    def test_order_words_do_not_overmatch(self):
        words = order_names(ORDERED)
        self.assertIn("2.76", words)
        self.assertNotIn("2", words)
        self.assertNotIn("76", words)
        self.assertNotIn("a", order_names("## A. Build now\n| 54 | a |\n"))
        self.assertEqual(order_names("no heading\n0. Row 54\n"), set())

    def test_roadmap_label_may_name_no_row(self):
        self.assertIsNotNone(check("Adds row 230.", DOC))
        self.assertIsNone(check("Adds row 230.", DOC, roadmap=True))
        self.assertIsNotNone(check("Part of row 541", DOC, DOC, roadmap=True))

    def test_main_base_todo(self):
        with tempfile.TemporaryDirectory() as d:
            todo, base, body = pathlib.Path(d, "TODO.md"), pathlib.Path(d, "base.md"), pathlib.Path(d, "b.txt")
            base.write_bytes(DOC.encode("utf-8"))
            todo.write_bytes(DOC.replace("| 541 | b |", "| 541 | b2 |").encode("utf-8"))
            body.write_text("Part of row 541", encoding="utf-8")
            args = ["--check", "--body-file", str(body), "--todo", str(todo)]
            self.assertEqual(main(args + ["--base-todo", str(base)]), 0)
            self.assertEqual(main(args), 1)
            self.assertEqual(main(args + ["--base-todo", str(todo)]), 1)
            self.assertEqual(main(args + ["--base-todo", str(pathlib.Path(d, "missing.md"))]), 0)


if __name__ == "__main__":
    unittest.main()
