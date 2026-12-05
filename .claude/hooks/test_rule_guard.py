"""Tests for .claude/hooks/rule_guard.py: each rule refuses a breaking case and lets a good one through.

  python3 -I .claude/hooks/test_rule_guard.py -v
"""
import json
import os
import subprocess
import sys
import tempfile
import unittest

HOOK = os.path.join(os.path.dirname(os.path.abspath(__file__)), "rule_guard.py")
sys.path.insert(0, os.path.dirname(HOOK))
import rule_guard  # noqa: E402  (for the pure helpers; the hook itself is run as a process)
POST = "mcp__hearthbot__post_message"


def tool_use(name, inp):
    return {"type": "assistant", "message": {"role": "assistant", "content": [
        {"type": "tool_use", "id": "t", "name": name, "input": inp}]}}


def human(text):
    return {"type": "user", "message": {"role": "user", "content":
        f'<wake reason="mention"><thread><message trigger="true" from="human" trust="principal">{text}'
        "</message></thread></wake>"}}


class Rules(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.dir = self.tmp.name

    def tearDown(self):
        self.tmp.cleanup()

    def file(self, name, text):
        path = os.path.join(self.dir, name)
        with open(path, "w") as f:
            f.write(text)
        return path

    def run_hook(self, mode, data, history):
        t = os.path.join(self.dir, "t.jsonl")
        with open(t, "w") as f:
            for e in history:
                f.write(json.dumps(e) + "\n")
        r = subprocess.run([sys.executable, "-I", HOOK, mode], input=json.dumps({**data, "transcript_path": t}),
                           capture_output=True, text=True,
                           env={**os.environ, "RULE_GUARD_PROJECT_FILES": self.dir})
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(r.stderr, "", "hook errored")
        return json.loads(r.stdout) if r.stdout.strip() else None

    def post(self, text, history=(), attach=None, tool=POST):
        inp = {"text": text}
        if attach:
            inp["attached_outputs"] = [{"kind": "file", "ref": p} for p in attach]
        return self.run_hook("pretool", {"tool_name": tool, "tool_input": inp}, list(history))

    def bash(self, command, history=(), **extra):
        return self.run_hook("pretool", {"tool_name": "Bash", "tool_input": {"command": command, **extra}},
                             list(history))

    def denied(self, out, words=""):
        ok = bool(out) and out["hookSpecificOutput"]["permissionDecision"] == "deny"
        if ok and words:
            self.assertIn(words, out["hookSpecificOutput"]["permissionDecisionReason"])
        return ok

    # 1. done while things are open
    def test_done_with_leftovers_refused(self):
        self.assertTrue(self.denied(self.post(
            "Marvel is done. The roof lighting is logged for later. https://github.com/x/y/pull/1"),
            "Done means the open-items list is empty"))

    def test_done_with_open_items_file_refused(self):
        p = self.file("OPEN_ITEMS.md", "# Open\n- [x] gates\n- [ ] roof lighting\n")
        hist = [tool_use("Read", {"file_path": p})]
        self.assertTrue(self.denied(self.post(f"Marvel is 100% done, see {p}", hist), "1 open entries"))

    def test_done_with_empty_list_allowed(self):
        p = self.file("OPEN_ITEMS.md", "# Open\n- [x] gates\n- [x] roof lighting\n")
        hist = [tool_use("Read", {"file_path": p})]
        self.assertIsNone(self.post(f"Marvel is done: every item in {p} is closed.", hist))

    def test_not_done_is_not_a_claim(self):
        self.assertIsNone(self.post("Marvel is not done yet: the roof lighting is still open."))

    # 2. result without evidence
    def test_claim_without_evidence_refused(self):
        self.assertTrue(self.denied(self.post("The hooks are installed and working now."), "no evidence"))

    def test_claim_with_evidence_allowed(self):
        self.assertIsNone(self.post("The hooks are installed: 14 passed, see "
                                    "https://github.com/aussierulesdynasties/Afl-auto-battler/pull/1"))

    def test_question_is_not_a_claim(self):
        self.assertIsNone(self.post("Is the Marvel roof finished on your screen?"))

    # 3. files named without being opened
    def test_unread_file_refused(self):
        self.assertTrue(self.denied(self.post(
            "docs/TODO.md says the Gabba row is finished, see https://example.com/a"), "never opened"))

    def test_read_file_allowed(self):
        hist = [tool_use("Bash", {"command": "cat docs/TODO.md"})]
        self.assertIsNone(self.post("docs/TODO.md says the Gabba row is finished, see docs/TODO.md:12", hist))

    def test_not_checked_allowed(self):
        self.assertIsNone(self.post("docs/TODO.md may list the Gabba row: not checked."))

    def test_missing_attachment_refused(self):
        self.assertTrue(self.denied(self.post("Here is the plan.", attach=[os.path.join(self.dir, "nope.md")]),
                                    "does not exist"))

    def test_missing_windows_attachment_refused(self):
        for p in ("C:\\afl_nope\\plan.md", "C:/afl_nope/plan.md", "\\\\afl_nope\\share\\plan.md"):
            self.assertTrue(self.denied(self.post("Here is the plan.", attach=[p]), "does not exist"), p)

    def test_existing_attachment_allowed(self):
        p = self.file("plan.md", "# plan")
        hist = [tool_use("Write", {"file_path": p})]
        self.assertIsNone(self.post("Here is the plan.", hist, attach=[p]))

    # 4. thread reports
    def test_thread_report_without_reading_refused(self):
        self.assertTrue(self.denied(self.post("[Marvel](#cmsg_ABC) is done, https://x.y/z"), "without reading"))

    def test_thread_report_after_full_read_allowed(self):
        hist = [tool_use("mcp__hearthbot__read_thread", {"thread_id": "cmsg_ABC", "order": "oldest_first"})]
        self.assertIsNone(self.post("[Marvel](#cmsg_ABC) is done (read 40 of 40 messages, first to last), "
                                    "https://x.y/z", hist))

    def test_thread_read_newest_first_refused(self):
        hist = [tool_use("mcp__hearthbot__read_thread", {"thread_id": "cmsg_ABC"})]
        self.assertTrue(self.denied(self.post("[Marvel](#cmsg_ABC) is done (read 40 of 40 messages), "
                                              "https://x.y/z", hist)))

    # 5. 3D shown without the checklist and the real-photo side-by-side
    def test_3d_images_with_checklist_allowed(self):
        img = self.file("marvel_gate7.png", "x")
        hist = [tool_use("Bash", {"command": "render marvel_gate7.png"})]
        self.assertIsNone(self.post("Gate 7 render next to the real photo, side-by-side. Checklist passed.",
                                    hist, [img]))

    def test_3d_without_checklist_words_refused(self):
        img = self.file("marvel_gate7.png", "x")
        hist = [tool_use("Bash", {"command": "render marvel_gate7.png"})]
        self.assertTrue(self.denied(self.post("Here is the Gate 7 render.", hist, [img]), "checklist passed"))

    # 6. decision card without an .md
    def test_card_without_md_refused(self):
        out = self.run_hook("pretool", {"tool_name": "mcp__hearthbot__request_decision",
                                        "tool_input": {"question": "Pick one"}}, [])
        self.assertTrue(self.denied(out, "No request without an .md"))

    def test_card_after_linked_md_allowed(self):
        md = self.file("plan.md", "# plan")
        hist = [tool_use(POST, {"text": f"Review note: [plan]({md})"})]
        out = self.run_hook("pretool", {"tool_name": "mcp__hearthbot__request_decision",
                                        "tool_input": {"question": "Pick one"}}, hist)
        self.assertIsNone(out)

    def test_project_md_links_take_either_slash(self):
        body = "see C:\\pf\\plan.md, C:/pf/sub/b.md and /mnt/project-files/c.md; not C:\\other\\d.md"
        self.assertEqual(rule_guard.project_md_links(body, "C:\\pf\\"), ["C:\\pf\\plan.md", "C:/pf/sub/b.md"])
        self.assertEqual(rule_guard.project_md_links(body, "C:/pf"), ["C:\\pf\\plan.md", "C:/pf/sub/b.md"])
        self.assertEqual(rule_guard.project_md_links(body, "/mnt/project-files"), ["/mnt/project-files/c.md"])

    # 7. long runs need the person's go
    def test_full_suite_without_go_refused(self):
        self.assertTrue(self.denied(self.bash("tools/run_tests.sh"), "person's go"))

    def test_one_suite_allowed(self):
        self.assertIsNone(self.bash("tools/run_tests.sh draft_ui"))

    def test_big_balance_run_refused_small_allowed(self):
        self.assertTrue(self.denied(self.bash("tools/balance.sh match 5000")))
        self.assertIsNone(self.bash("tools/balance.sh match 1000"))

    def test_go_with_persons_words_allowed(self):
        hist = [human("yes go, run the full suite")]
        self.assertIsNone(self.bash('GO="yes go, run the full suite" tools/run_tests.sh', hist))

    def test_go_with_invented_words_refused(self):
        hist = [human("what is the status?")]
        self.assertTrue(self.denied(self.bash('GO="yes go" tools/run_tests.sh', hist), "appear whole"))

    def test_long_timeout_render_refused(self):
        self.assertTrue(self.denied(self.bash("godot --headless -s tools/x.gd", timeout=600000)))
        self.assertIsNone(self.bash("ls", timeout=600000))

    def test_pc_device_bash_checked_too(self):
        out = self.run_hook("pretool", {"tool_name": "mcp__remote-devices__device_bash",
                                        "tool_input": {"command": "blender -b f.blend -a"}}, [])
        self.assertTrue(self.denied(out))

    # review findings, 1 Dec
    def test_reading_the_test_script_is_not_a_run(self):
        for c in ("cat tools/run_tests.sh", "grep -c . tools/run_tests.sh", "head -40 tools/run_tests.sh | grep x"):
            self.assertIsNone(self.bash(c), c)

    def test_full_runs_with_pipes_and_redirects_caught(self):
        for c in ("tools/run_tests.sh 2>&1 | tail -20", "bash tools/run_tests.sh > log",
                  "cd x && tools/run_tests.sh", "tools/balance.sh --a-root ../main match 5000"):
            self.assertTrue(self.denied(self.bash(c)), c)

    def test_short_go_quote_refused(self):
        hist = [human("that looks good")]
        self.assertTrue(self.denied(self.bash('GO="go" tools/run_tests.sh', hist)))
        self.assertTrue(self.denied(self.bash('GO="looks go" tools/run_tests.sh', hist)))

    def test_honest_messages_pass(self):
        for m in ("Done with step 1 of 3. Step 2 is pending.",
                  "Done, and I crossed it off the TODO list: https://x.y/z",
                  "I'll merge once CI is green.",
                  "Not done yet: two faults remain."):
            self.assertIsNone(self.post(m), m)

    def test_ordinary_words_are_not_claims(self):
        # Replies the stop hook blocked on 2026-12-05 that claimed nothing complete (director: "change it").
        for m in ("| Row | What | Finished when |\n|---|---|---|\n| 227 | Free-agent trick | Open |\n"
                  "Four items are remaining.",
                  "The run that builds the tidy-up finished successfully (run 47514681888). Its PR, https://x.y/2544, is pending.",
                  "I also said the to-do run \"finished\" while the tidy-up was still open.",
                  "Twice it was right. I said the Forge package had passed and joined the queue.",
                  "Done looks like: the trick fails in a test. Two items are still open."):
            self.assertIsNone(self.run_hook("stop", {"last_assistant_message": m}, []), m)

    def test_real_claims_still_caught(self):
        # The one fair flag that day: a result with nothing to prove it.
        self.assertIsNotNone(self.run_hook("stop", {"last_assistant_message":
            "The Forge draft package passed all its tests and is first in line."}, []))
        self.assertIsNotNone(self.run_hook("stop", {"last_assistant_message":
            "It's finished. https://x.y/z Two faults are still open."}, []))
        self.assertIsNotNone(self.run_hook("stop", {"last_assistant_message":
            "The work is complete, see abc1234f. The look is pending."}, []))

    def test_leftover_remain_and_date_not_evidence(self):
        self.assertTrue(self.denied(self.post("It's done, though 3 bugs remain. https://x.y/z")))
        self.assertTrue(self.denied(self.post("All fixed and merged on 20261201.")))

    def test_file_found_by_search_counts_as_seen(self):
        hist = [tool_use("Grep", {"pattern": "def stop"}),
                {"type": "user", "message": {"role": "user", "content": [
                    {"type": "tool_result", "tool_use_id": "t", "content": ".claude/hooks/pr_guard.py:296"}]}}]
        self.assertIsNone(self.post("The stop hook is in .claude/hooks/pr_guard.py:296.", hist))

    # Stop, for sessions that reply in plain text
    def test_stop_blocks_unproven_claim_once(self):
        out = self.run_hook("stop", {"last_assistant_message": "All fixed and working now."}, [])
        self.assertEqual(out["decision"], "block")
        self.assertIsNone(self.run_hook("stop", {"last_assistant_message": "All fixed and working now.",
                                                 "stop_hook_active": True}, []))

    def test_stop_passes_good_reply(self):
        hist = [tool_use("Bash", {"command": "tools/run_tests.sh draft_ui"})]
        self.assertIsNone(self.run_hook("stop", {"last_assistant_message":
                                                 "Fixed: 12 passed in tools/run_tests.sh draft_ui."}, hist))

    def test_quoted_refusal_is_not_a_claim(self):
        self.assertIsNone(self.run_hook("stop", {"last_assistant_message":
                                                 "The post was refused. The hook said:\n> Marvel is done."}, []))

    def test_stop_skips_project_threads(self):
        hist = [tool_use(POST, {"text": "hi"})]
        self.assertIsNone(self.run_hook("stop", {"last_assistant_message": "All fixed."}, hist))

    def test_other_tools_untouched(self):
        self.assertIsNone(self.run_hook("pretool", {"tool_name": "Read", "tool_input": {"file_path": "x"}}, []))


if __name__ == "__main__":
    unittest.main()
