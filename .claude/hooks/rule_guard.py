#!/usr/bin/env python3
"""Claude Code hooks that check the director's standing rules on every message before it is sent.

Written 1 Dec 2026 (thread "Enforce the rules with Claude Code hooks") after sessions kept stating
results they had not checked. A hook can only read words and the session's own record of what it
did, so each check below is a mechanical test of the words against that record. What a hook cannot
judge (whether a claim is true, whether a render looks right) is listed in
docs/RULE_ENFORCEMENT_HOOKS.md, so nobody takes these hooks for more than they are.

  pretool (PreToolUse), on every message to the person, the coordinator or another thread
  (mcp__hearthbot__post_message / edit_message / message_coordinator / message_thread,
  mcp__claude-code-remote__send_message):
    1. "done", "finished", "complete" or "100%" in a message that also says something is still open,
       left for later, pending or outstanding: refused. A named open-items file (OPEN_ITEMS.md or
       similar) that still has open entries: refused.
    2. a result claim (done, fixed, works, passed, merged, verified, installed, live) with no evidence
       in the message (a link, file:line, a project file path, an attachment, a commit sha, a test
       count): refused.
    3. a file named in the message that this session never opened, searched, ran or wrote: refused,
       unless the message says "not checked". An attached file that does not exist: refused.
    4. a report on another thread (a thread link next to done / status / waiting / checked) without
       "read N of N messages" and a read_thread call on that thread, oldest first: refused, unless
       the message says "not checked".
    5. images or video of 3D work (grounds, stadiums, gates, renders, orbits ...) shown without
       "checklist passed" and a real-photo side-by-side in the words: refused.
  pretool, on a decision card (any mcp__hearthbot__ tool with "decision" in its name, except close):
    6. no .md in /mnt/project-files linked to the person earlier in this session: refused.
  Paths may be POSIX (/x/y) or Windows (drive letter with either slash, or a UNC share), so the checks
  also work on the PC.
  pretool, on Bash and the PC's device_bash:
    7. a long run (full test suite, balance run over 1,000 matches, an animation render, a movie
       capture, a CI audit/nightly/capture dispatch, or any run over 5 minutes) without the person's
       go: refused. The go is proven with GO="<the person's exact words>" in front of the command;
       the hook checks those words appear in a message the person wrote in this session.
  stop (Stop), in sessions that reply in plain text (the PC terminal, Remote Control):
    checks 1 to 3 on the final reply, blocked once.
    NOT WIRED IN since 2026-12-10 (director: "remove the hook which causes it"): it made Claude resend
    whole replies. settings.json no longer calls it.

Every check fails open on a hook error: a broken hook must never stop the work.
"""
import json
import os
import re
import sys

# Message tools by their own name (the part after the server), so a renamed or plugin-wrapped
# server is still checked: mcp__hearthbot__post_message, mcp__claude-code-remote__send_message ...
MSG_FIELDS = {"post_message": "text", "edit_message": "text", "message_coordinator": "text",
              "message_thread": "text", "send_message": "message"}


def msg_field(tool):
    """The text field of a message tool, or None for any other tool."""
    return MSG_FIELDS.get(tool.rsplit("__", 1)[-1]) if tool.startswith("mcp__") else None


def is_card(tool):
    """A tool that puts a decision in front of the person (request_decision, ask_decision ...)."""
    own = tool.rsplit("__", 1)[-1]
    return tool.startswith("mcp__") and "decision" in own and own.startswith(("request", "ask", "post"))
LONG_SECONDS = 300
PROJECT_FILES = os.environ.get("RULE_GUARD_PROJECT_FILES", "/mnt/project-files").rstrip("/\\")
ABS_PATH = re.compile(r"^(?:/|\\\\|[A-Za-z]:[\\/])")  # /x, \\server\share, C:\x, C:/x
TAG = "(.claude/hooks/rule_guard.py)"

NEGATION = re.compile(r"\b(not|never|no|nothing|until|unless|once|if|when|before|whether|can't|cannot|"
                      r"won't|isn't|aren't|wasn't|haven't|hasn't|didn't|doesn't|yet to)\b|n't\b", re.I)
# "Finished when", "done looks like", "done means": a definition of done, not a claim (director, 2026-12-05).
DEFINES = r"(?!\s+(?:when|looks like|means|if)\b)"
DONE = re.compile(r"\b(done|finished|complete|completed|fully (?:fixed|working|built))\b"
                  r"(?! with (?:step|part|stage|the first|\d))" + DEFINES + r"|\b100\s?%", re.I)
RESULT = re.compile(r"\b(done|finished|complete|completed|fixed|works|working now|passe[sd]|merged|verified|"
                    r"confirmed|installed|landed|shipped|is live|went green|all green|resolved)\b" + DEFINES
                    + r"|\b100\s?%", re.I)
# "I said it had passed": a report of what was said earlier, not a claim now.
REPORTED = re.compile(r"\b(said|says|saying|claimed|claims|wrote|called it)\b", re.I)
# "The run finished", "tests completed": an event along the way, not the work called complete. The
# done-but-open check skips these; a result claim about them still needs its evidence.
# The event's name is the sentence's subject, in its first five words ("The run that builds it finished").
EVENT = re.compile(r"^\W*(?:[\w'-]+\s+){0,4}?(?:run|runs|check|checks|job|jobs|build|builds|test|tests|suite|"
                   r"suites|watcher|search|download|upload|import|export|render|capture|step|batch|robot|bot)\b",
                   re.I)
LEFTOVER = re.compile(r"\b(still open|left open|open items? (?:left|remain)|remaining (?:items?|work|faults?|issues?)|"
                      r"leftovers?|logged for later|for later|later pass|follow-?ups? (?:left|needed|remain)|"
                      r"not yet|outstanding|pending|parked|deferred|known (?:issues?|faults?)|remain(?:s|ing)?|"
                      r"still (?:to do|needs?|missing|wrong|broken))\b", re.I)
EVIDENCE = re.compile(r"https?://|/mnt/project-files/|\b[\w./-]+\.\w{1,5}:\d+|"
                      r"\b(?=[0-9a-f]*\d)(?=[0-9a-f]*[a-f])[0-9a-f]{7,40}\b|"
                      r"\b\d+ (?:of \d+|passed|failed|tests?|checks?)\b|\bread \d+ of \d+\b", re.I)
URL = re.compile(r"https?://\S+")
PATH = re.compile(r"(/mnt/project-files/[^\s)\]`'\"<>,]+|(?<![\w/])/(?:[\w.-]+/)+[\w.-]+\.\w{1,5}|[A-Za-z]:[\\/][^\s)\]`'\"<>,]+|"
                  r"(?<![\w/])(?:[\w.-]+/)+[\w.-]+\.(?:md|py|gd|gdshader|tscn|tres|json|csv|txt|yml|yaml|sh|"
                  r"png|jpg|jpeg|gif|mp4|glb|blend|html))")
OPEN_LIST = re.compile(r"open[_ -]?items|defects", re.I)
OPEN_ENTRY = re.compile(r"^\s*(?:[-*]\s*\[ \]|[-*]\s*(?:OPEN|TODO)\b|\|.*\|\s*(?:open|todo|not started|"
                        r"in progress)\s*\|)", re.I | re.M)
THREAD_LINK = re.compile(r"#(cmsg_\w+)")
THREAD_STATUS = re.compile(r"\b(done|finished|complete|completed|status|waiting|blocked|stalled|checked|"
                           r"working on|has (?:merged|pushed|finished)|reports?|says|claims?)\b", re.I)
READ_COUNT = re.compile(r"\bread (\d+) of (\d+) messages", re.I)
MEDIA = re.compile(r"\.(png|jpe?g|gif|webp|mp4|webm|mov)\b", re.I)
THREE_D = re.compile(r"\b(3d|stadium|ground|grandstand|stand|gate|render|orbit|backdrop|tree|sign|roof|"
                     r"pre-?game|camera|turntable|aerial|seats?|oval|marvel|mcg|optus|gabba|scg)\b", re.I)
GO = re.compile(r"\bGO=(?:\"([^\"]+)\"|'([^']+)')")
LONG_CMDS = [
    # run (at a command's start, or by bash/sh) with no suite named: the whole suite
    (re.compile(r"(?:^|[;&|(]\s*|\b(?:bash|sh|exec|time|nohup)\s+)"
                r"(?:\w+=(?:\"[^\"]*\"|'[^']*'|\S*)\s+)*(?:\./)?tools/run_tests\.sh"
                r"(?=\s*(?:$|[;&|)<>]|\d?>))", re.M), "the full test suite"),
    (re.compile(r"tools/balance\.sh(?:\s+(?!\d+\b)[^\s;&|]+)*\s+(\d+)\b"), None),  # judged by its count
    (re.compile(r"--write-movie"), "a movie capture"),
    (re.compile(r"\bblender\b[^\n;&|]*\s(?:-a|--render-anim)\b"), "an animation render"),
    (re.compile(r"\bgh\s+workflow\s+run\s+(?:audit|nightly|capture|ground-shots|fault-scan|run_on_github)"),
     "a long CI run"),
    (re.compile(r"actions/workflows/(?:audit|nightly|capture|ground-shots|fault-scan|run_on_github)\.yml/dispatches"),
     "a long CI run"),
    (re.compile(r"tools/export_builds\.sh"), "a full export build"),
]
HEAVY = re.compile(r"\b(godot|blender|run_tests|balance\.sh|comfy)", re.I)


def read_transcript(path):
    """(tool_uses, human_texts): every tool call as (name, input) in order, and the person's own words."""
    calls, human = [], []
    try:
        with open(path, encoding="utf-8") as f:
            lines = f.readlines()
    except (OSError, TypeError):
        return calls, human
    for line in lines:
        try:
            entry = json.loads(line)
        except ValueError:
            continue
        msg = entry.get("message") or {}
        content = msg.get("content")
        if entry.get("type") == "assistant" and isinstance(content, list):
            for c in content:
                if isinstance(c, dict) and c.get("type") == "tool_use":
                    calls.append((c.get("name", ""), c.get("input") or {}))
        elif entry.get("type") == "user" and not (entry.get("isMeta") or entry.get("isCompactSummary")
                                                  or entry.get("isSidechain")):
            texts = [content] if isinstance(content, str) else [
                c.get("text", "") for c in content or [] if isinstance(c, dict) and c.get("type") == "text"]
            for t in texts:
                human.extend(person_words(t))
            if isinstance(content, list):  # tool results: what searches and listings showed
                for c in content:
                    if isinstance(c, dict) and c.get("type") == "tool_result":
                        calls.append(("(result)", {"r": json.dumps(c.get("content"), ensure_ascii=False)}))
    return calls, human


def person_words(text):
    """The person's words in one user turn. In a project thread they sit in <message from="human">
    or server-copied <cited author="user"> tags; in a terminal session the typed prompt is the turn."""
    found = re.findall(r"<message\b[^>]*\bfrom=\"human\"[^>]*>(.*?)</message>", text, re.S)
    found += re.findall(r"<cited\b[^>]*\bauthor=\"user\"[^>]*>(.*?)</cited>", text, re.S)
    if found:
        return found
    if "<wake" in text or "<coordinator-relay" in text or text.lstrip().startswith("<"):
        return []
    return [text]


def sentences(text):
    return [s for s in re.split(r"(?<=[.!?])\s+|\n+", text) if s.strip()]


def claims(text, pattern, events=False):
    """Sentences that state `pattern` as a fact: not negated, not conditional, not a question, not a
    report of what someone said. With events=True, "the run finished" (an event) is not counted."""
    out = []
    for s in sentences(text):
        if s.rstrip().endswith("?"):
            continue
        for m in pattern.finditer(s):
            clause = re.split(r"[,;:()]", s[:m.start()])[-1]
            if NEGATION.search(clause[-40:]) or REPORTED.search(clause[-60:]):
                continue
            if events and m.group(0).lower() in ("finished", "completed") and EVENT.search(s):
                continue
            out.append(s.strip())
            break
    return out


def norm(s):
    return re.sub(r"\s+", " ", s).strip().lower()


def touched(calls, name, exclude_msgs=True):
    """True when a tool call (other than a message) or a tool's result names this file: it was read,
    searched, found, run or written in this session."""
    base = re.split(r"[\\/]", name.rstrip("/\\"))[-1] or name
    for tool, inp in calls:
        if exclude_msgs and (msg_field(tool) or is_card(tool)):
            continue
        if base in json.dumps(inp, ensure_ascii=False).replace("\\\\", "\\"):
            return True
    return False


def open_entries(path):
    try:
        with open(path, encoding="utf-8", errors="replace") as f:
            return len(OPEN_ENTRY.findall(f.read()))
    except OSError:
        return None


def check_message(text, attachments, calls, pretool=True):
    """Problems with one outgoing message, in plain words; [] when it passes."""
    problems = []
    # Quoted material (blockquotes, code) is someone else's words, not this session's claim.
    text = re.sub(r"```.*?```|`[^`\n]*`", " ", text, flags=re.S)
    # So are short double-quoted phrases: the word "finished" named in a sentence is not a claim.
    text = re.sub(r"\"[^\"\n]{1,120}\"|\u201c[^\u201d\n]{1,120}\u201d", " ", text)
    text = "\n".join(l for l in text.splitlines() if not l.lstrip().startswith(">"))
    lower = text.lower()
    not_checked = "not checked" in lower
    att_paths = [a.get("ref", "") for a in attachments if isinstance(a, dict)]
    no_urls = URL.sub(" ", text)
    named = set(PATH.findall(no_urls))
    words_only = PATH.sub(" ", no_urls)

    done = claims(text, DONE, events=True)
    if done:
        left = [m.group(0) for m in LEFTOVER.finditer(words_only)
                if not NEGATION.search(words_only[:m.start()][-25:])]
        if left:
            problems.append(f"It calls the work done (\"{done[0][:80]}\") but also says \"{left[0]}\". "
                            "Done means the open-items list is empty. Either finish those items or say "
                            "plainly that it is not done and list what is open.")
        for p in named | set(att_paths):
            if OPEN_LIST.search(os.path.basename(p)) and os.path.exists(p):
                n = open_entries(p)
                if n:
                    problems.append(f"It calls the work done but {p} still has {n} open entries. "
                                    "Close them first or say it is not done.")

    result = claims(text, RESULT)
    if result and not (EVIDENCE.search(text) or att_paths or named):
        problems.append(f"It states a result (\"{result[0][:80]}\") with no evidence in the message. "
                        "Add what proves it: a link, file:line, the test result, a commit, or attach the "
                        "file or image. If you did not check it, say \"not checked\" instead.")

    if not not_checked:
        unseen = sorted(p for p in named if not touched(calls, p))
        if unseen:
            problems.append("It names files this session never opened, searched, ran or wrote: "
                            f"{', '.join(unseen[:6])}. Read each one before you say what it holds or "
                            "whether it is finished, or write \"not checked\".")
    for p in att_paths:
        if ABS_PATH.match(p) and not os.path.exists(p):
            problems.append(f"The attached file {p} does not exist.")

    for s in sentences(text):
        ids = THREAD_LINK.findall(s)
        if not ids or not THREAD_STATUS.search(s) or "not checked" in s.lower():
            continue
        counts = READ_COUNT.findall(text)
        for tid in ids:
            read = [i for n, i in calls if n.endswith("read_thread") and i.get("thread_id") == tid
                    and i.get("order") == "oldest_first"]
            if not read or not counts or any(a != b for a, b in counts):
                problems.append(f"It reports on thread {tid} without reading it whole. Read it with "
                                "read_thread order oldest_first, every page, and state \"read N of N "
                                "messages, first to last\", or say \"not checked\".")
                break

    media = [p for p in att_paths + sorted(named) if MEDIA.search(p)]
    if pretool and media and (THREE_D.search(text) or any(THREE_D.search(os.path.basename(p)) for p in media)):
        if not re.search(r"checklist (?:passed|pass)", lower) or not re.search(
                r"side[- ]by[- ]side|real photo|google earth|street view", lower):
            problems.append("A 3D showing must say the pre-show checklist passed and include the "
                            "real-photo side-by-side.")
    return problems


def project_md_links(body, root=None):
    """The .md paths under the project-files folder named in a message, with either slash as separator."""
    root = (PROJECT_FILES if root is None else root).rstrip("/\\")
    sep = r"[\\/]"
    pattern = sep.join(re.escape(part) for part in re.split(r"[\\/]", root)) + sep + r"[^\s)\]\"'<>,]+\.md"
    return re.findall(pattern, body)


def deny(reason):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse", "permissionDecision": "deny",
        "permissionDecisionReason": reason}}))


def long_run(tool, inp):
    """What makes this command a long run, or None."""
    cmd = inp.get("command", "")
    for pat, what in LONG_CMDS:
        m = pat.search(cmd)
        if m and what:
            return what
        if m and not what and int(m.group(1)) > 1000:
            return f"a balance run of {m.group(1)} matches"
    timeout_s = (inp.get("timeout") or inp.get("timeout_ms") or 0) / 1000
    if timeout_s > LONG_SECONDS and HEAVY.search(cmd):
        return f"a run allowed {int(timeout_s / 60)} minutes"
    if inp.get("run_in_background") and HEAVY.search(cmd):
        return "a background test or render run"
    return None


def pretool(data):
    tool = data.get("tool_name", "")
    inp = data.get("tool_input") or {}
    calls, human = read_transcript(data.get("transcript_path"))
    if msg_field(tool):
        problems = check_message(inp.get(msg_field(tool), "") or "", inp.get("attached_outputs") or [], calls)
        if problems:
            deny("This message breaks the director's standing rules, so it was not sent:\n- "
                 + "\n- ".join(problems) + "\nFix the message and send it again; if the hook misread it, "
                 "reword it plainly. " + TAG)
        return
    if is_card(tool):
        mds = set()
        for n, i in calls:
            if msg_field(n):
                body = (i.get("text") or i.get("message") or "") + json.dumps(i.get("attached_outputs") or [])
                mds |= {p for p in project_md_links(body) if os.path.exists(p)}
        if not mds and os.path.isdir(PROJECT_FILES):
            deny("No request without an .md: before a decision card, write the self-contained review .md "
                 "for the outside reviewer (Gemini) in /mnt/project-files/, have it reviewed, and link it "
                 "to the person in a message. Then post the card. " + TAG)
        return
    if tool == "Bash" or tool.endswith("device_bash"):
        what = long_run(tool, inp)
        if not what:
            return
        m = GO.search(inp.get("command", ""))
        quote = norm(m.group(1) or m.group(2)) if m else ""
        if len(quote) >= 8 and any(re.search(r"(?<!\w)" + re.escape(quote) + r"(?!\w)", norm(h)) for h in human):
            return
        deny(f"This is {what}, and no long test or render runs without the person's go. Ask them with the "
             "time it takes and why. Once they say go, put GO=\"<their exact words>\" in front of the "
             "command; the hook checks those words are in a message they wrote. "
             + ("The quoted words must be at least 8 characters and appear whole in a message from "
                "the person. " if quote else "") + TAG)


def stop(data):
    if data.get("stop_hook_active"):
        return
    calls, _ = read_transcript(data.get("transcript_path"))
    if any(n.startswith("mcp__hearthbot__") for n, _ in calls):
        return  # project threads reply through tools, which pretool already checked
    text = data.get("last_assistant_message")
    if not isinstance(text, str):
        return
    problems = check_message(text, [], calls, pretool=False)
    if problems:
        print(json.dumps({"decision": "block", "reason":
            "Your reply breaks the director's standing rules:\n- " + "\n- ".join(problems)
            + "\nCorrect the reply before ending the turn. " + TAG}))


if __name__ == "__main__":
    mode = sys.argv[1] if len(sys.argv) > 1 else ""
    try:
        data = json.load(sys.stdin)
    except ValueError:
        data = {}
    try:
        {"pretool": pretool, "stop": stop}.get(mode, lambda d: None)(data)
    except Exception as e:  # fail open, but say so
        sys.stderr.write(f"rule_guard.py error (allowed the call): {e!r}\n")
