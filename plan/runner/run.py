#!/usr/bin/env python3
"""PlanB build runner: runs the agy prompts back to back and stops at gates.

Usage (from the repo root):
  caffeinate -i python3 plan/runner/run.py            run prompts until a gate stops it
  python3 plan/runner/run.py status                   what's done, running, and why it stopped
  python3 plan/runner/run.py approve P03              you reviewed P03 (and everything built before it)
  python3 plan/runner/run.py decide D01 "app.planb"   record a decision
  python3 plan/runner/run.py answer Q02 "..."         answer a product question agy raised
  python3 plan/runner/run.py retry P04                put a failed or interrupted prompt back in the queue
  python3 plan/runner/run.py run --dry-run            show what would run next and what would stop it
  python3 plan/runner/run.py builder claude           build with Claude Code instead of agy (or back: builder agy)
  python3 plan/runner/run.py add plan/prompts/queue-revamp.json   queue new prompts (skips ids already there)

The runner owns plan/runner/build.json. agy never edits it: agy writes a report to
plan/runner/reports/<ID>.json and the runner copies what matters into build.json.
The PlanB planning project reads build.json to update the tracker artifact.
Standard library only. Python 3.9+.
"""
import argparse, datetime as dt, json, os, re, shutil, signal, subprocess, sys, time
from pathlib import Path

RUNNER = Path(__file__).resolve().parent
ROOT = RUNNER.parent.parent
BUILD = RUNNER / "build.json"
LOGS = RUNNER / "logs"
REPORTS = RUNNER / "reports"
LOCK = RUNNER / ".lock"
ENV_FILE = ROOT / "env" / "staging.json"
DONE_STATES = {"built", "review", "done"}
STOP = {"flag": False}


# ---------- small helpers ----------
def now():
    return dt.datetime.now(dt.timezone.utc).astimezone().isoformat(timespec="seconds")


def load():
    return json.loads(BUILD.read_text())


def save(b):
    b["updated"] = now()
    tmp = BUILD.with_suffix(".tmp")
    tmp.write_text(json.dumps(b, indent=2, ensure_ascii=False) + "\n")
    os.replace(tmp, BUILD)


def sh(cmd, check=False, timeout=None, cwd=ROOT):
    try:
        r = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True, timeout=timeout)
    except subprocess.TimeoutExpired as e:
        out = e.stdout.decode() if isinstance(e.stdout, bytes) else (e.stdout or "")
        err = e.stderr.decode() if isinstance(e.stderr, bytes) else (e.stderr or "")
        r = subprocess.CompletedProcess(cmd, 124, out, err + f"\n[runner] {' '.join(cmd[:3])} timed out after {timeout}s (a test probably hangs)")
    if check and r.returncode != 0:
        raise RuntimeError(f"{' '.join(cmd)} failed:\n{r.stdout}\n{r.stderr}")
    return r


def git(*args, check=True):
    return sh(["git", *args], check=check).stdout.strip()


def notify(title, msg, priority="high", b=None):
    """Mac notification plus an ntfy push. Topic: PLANB_NTFY_TOPIC env var or settings.ntfy_topic in build.json."""
    print(f"\n== {title}: {msg}\n")
    if sys.platform == "darwin":
        m = msg.replace('"', "'")[:200]
        sh(["osascript", "-e", f'display notification "{m}" with title "PlanB runner" subtitle "{title}" sound name "Glass"'])
    s = (b or {}).get("settings", {}) if b else (load().get("settings", {}) if BUILD.exists() else {})
    topic = os.environ.get("PLANB_NTFY_TOPIC") or s.get("ntfy_topic")
    if not topic:
        return
    server = (os.environ.get("PLANB_NTFY_SERVER") or s.get("ntfy_server") or "https://ntfy.sh").rstrip("/")
    import urllib.request
    req = urllib.request.Request(f"{server}/{topic}", data=msg.encode("utf-8"), method="POST")
    req.add_header("Title", f"PlanB: {title}")
    req.add_header("Priority", priority)
    req.add_header("Tags", "warning" if priority == "high" else "white_check_mark")
    if s.get("tracker_url"):
        req.add_header("Click", s["tracker_url"])
    token = os.environ.get("NTFY_TOKEN")
    if token:
        req.add_header("Authorization", f"Bearer {token}")
    try:
        urllib.request.urlopen(req, timeout=10).read()
    except Exception as e:
        print(f"(ntfy failed: {e})")


def event(b, text):
    b["runner"]["last_event"] = f"{now()} {text}"
    print(f"[{dt.datetime.now():%H:%M:%S}] {text}")
    save(b)


def flutter_cmd():
    if shutil.which("fvm") and (ROOT / ".fvmrc").exists():
        return ["fvm", "flutter"]
    return ["flutter"]


def dart_cmd():
    if shutil.which("fvm") and (ROOT / ".fvmrc").exists():
        return ["fvm", "dart"]
    return ["dart"]


def prompt_by_id(b, pid):
    for p in b["prompts"]:
        if p["id"].lower() == pid.lower():
            return p
    sys.exit(f"Unknown prompt {pid}")


def slug_of(p):
    stem = Path(p["file"]).stem  # P05a-home
    return stem.lower()


# ---------- gates ----------
def next_prompt(b):
    for p in sorted(b["prompts"], key=lambda x: x["order"]):
        if p["status"] not in DONE_STATES:
            return p
    return None


def gate(b, p):
    """Return a reason string if p can't start now, else None."""
    st = {x["id"]: x for x in b["prompts"]}
    if p["status"] == "running-manual":
        return f"{p['id']} is being run by hand. When it's finished: run.py approve {p['id']}"
    if p["status"] == "failed":
        return f"{p['id']} failed verification. Look at plan/runner/logs/{p['id']}.log, then: run.py retry {p['id']}"
    if p["status"] == "needs-you":
        return f"{p['id']} raised a blocking product question. Answer it, then: run.py retry {p['id']}"
    waiting = [x for x in b["prompts"] if x["status"] == "review"]
    if waiting and not b["settings"].get("defer_reviews"):
        w = waiting[0]
        return f"Waiting for your review of {w['id']} ({w.get('review_after') or 'see review items'}). Then: run.py approve {w['id']}"
    for d in p.get("depends", []):
        if d in st and st[d]["status"] not in DONE_STATES:
            return f"{p['id']} needs {d} first (it is {st.get(d, {}).get('status')})"
    open_dec = {d["id"]: d for d in b["decisions"] if d["status"] not in ("decided", "deferred")}
    blocking = [d for d in p.get("decisions", []) if d in open_dec]
    if blocking:
        return f"{p['id']} needs your decision on " + "; ".join(f"{d}: {open_dec[d]['question']}" for d in blocking)
    blocking_q = [q for q in b["questions"] if q.get("blocking") and q["status"] != "answered"]
    if blocking_q:
        return "Blocking product question open: " + "; ".join(f"{q['id']} {q['question']}" for q in blocking_q)
    if p.get("needs_env"):
        try:
            env = json.loads(ENV_FILE.read_text())
        except Exception:
            env = {}
        missing = [k for k in p["needs_env"] if not str(env.get(k, "")).strip()]
        if missing and b["settings"].get("defer_env"):
            p["missing_env"] = missing
        elif missing:
            return f"{p['id']} needs these keys in env/staging.json: {', '.join(missing)}"
    dirty = [l for l in git("status", "--porcelain").splitlines() if "plan/runner/" not in l]
    if dirty and p["status"] != "interrupted":
        return "The working tree has uncommitted changes outside plan/runner. Commit or stash them first:\n  " + "\n  ".join(dirty[:10])
    return None


# ---------- agy ----------
INSTRUCTION = """Run {file}. That file is your task; its acceptance criteria are your checklist.
You are running unattended under the PlanB build runner, so:
- Do not wait for plan approval. First write your implementation plan to plan/runner/reports/{id}-plan.md, then build it.
- Do not stop to ask me anything. Where the docs don't decide something, follow AGENTS.md: pick the simplest option and record a PRODUCT-QUESTION.
- You are on git branch {branch}. Commit in small steps with messages starting "{id}:". Do not merge, push, or switch branches.
- Always run tests with a per-test timeout: `fvm flutter test --timeout 120s` (never a bare `flutter test`), and never `flutter run` without ending it. In widget tests, don't pumpAndSettle on endless streams or timers; pump fixed durations instead.
- Do not edit plan/runner/build.json. Never apply migrations to a hosted Supabase project.
- When the definition of done passes, write plan/runner/reports/{id}.json exactly in this shape:
  {{"summary": "...", "deviations": ["..."], "product_questions": [{{"question": "...", "blocking": false}}],
    "review_items": ["what Saba should look at"], "platforms_run": ["android", "ios", "web"], "left_for_later": ["..."]}}
  Mark a question blocking only if later prompts would be built wrong without an answer.
- Also append your entry to docs/build-log.md, then make a final commit.
"""

FIX = """The runner's verification failed after your work on {id}. Fix the cause (don't skip or delete tests), commit, and update plan/runner/reports/{id}.json if anything in it changed.
Remember: run tests as `fvm flutter test --timeout 120s`. A test that times out usually waits on a stream or timer that never settles.
Output (last lines):
{tail}
"""


def claude_cmd(s, text, conversation=None):
    """Claude Code on the login stored in ~/.claude, with Figma as its only connected tool."""
    cmd = [shutil.which("claude") or str(Path.home() / ".local/bin/claude"), "-p", text,
           "--output-format", "stream-json", "--verbose",
           "--permission-mode", s.get("claude_mode", "auto"),
           "--setting-sources", "project", "--settings", str(RUNNER / "claude-settings.json"),
           "--strict-mcp-config", "--mcp-config", str(RUNNER / "claude-mcp.json")]
    if s.get("claude_model"):
        cmd += ["--model", s["claude_model"]]
    if s.get("claude_effort"):
        cmd += ["--effort", s["claude_effort"]]
    if conversation:
        cmd += ["--resume", conversation]
    # Another Claude session may have started the runner: never pass its login or settings on.
    env = {k: v for k, v in os.environ.items() if not k.startswith(("CLAUDE", "ANTHROPIC"))}
    env.update(CLAUDE_CODE_DISABLE_AUTO_MEMORY="1", BASH_DEFAULT_TIMEOUT_MS="600000", BASH_MAX_TIMEOUT_MS="900000")
    # Builds never push: point origin's push address nowhere for this process and its children.
    env.update(GIT_CONFIG_COUNT="1", GIT_CONFIG_KEY_0="remote.origin.pushurl", GIT_CONFIG_VALUE_0="/dev/null/builds-never-push")
    return cmd, env


def claude_events(ev):
    """Translate one Claude Code stream-json line into the agy-style events the runner reads."""
    kind, cid = ev.get("type"), ev.get("session_id")
    out = []
    if kind == "assistant":
        for c in (ev.get("message") or {}).get("content") or []:
            if isinstance(c, dict) and c.get("type") == "tool_use":
                out.append({"event": "step_update", "step_update": {"conversation_id": cid, "state": "DONE", "step_type": "tool", "tool_name": c.get("name")}})
    elif kind == "result":
        good = ev.get("subtype") == "success" and not ev.get("is_error")
        u = ev.get("usage") or {}
        total = sum(u.get(k) or 0 for k in ("input_tokens", "output_tokens", "cache_creation_input_tokens"))
        out.append({"event": "result", "result": {"conversation_id": cid, "status": "SUCCESS" if good else str(ev.get("subtype") or "error"),
                    "error": None if good else ev.get("result") or ev.get("errors"), "usage": {"total_tokens": total},
                    "denials": [f"{d.get('tool_name')}: {json.dumps(d.get('tool_input'))[:200]}" for d in ev.get("permission_denials") or []]}})
    return out or [{"event": kind or "other", "conversation_id": cid}]


def run_agent(b, p, text, conversation=None):
    s = b["settings"]
    builder = s.get("builder", "agy")
    env = None
    if builder == "claude":
        cmd, env = claude_cmd(s, text, conversation)
    else:
        cmd = ["agy", "-p", text, "--output-format", "stream-json"]
        if s.get("agy_mode"):
            cmd += ["--mode", s["agy_mode"]]
        if s.get("model"):
            cmd += ["--model", s["model"]]
        if s.get("effort"):
            cmd += ["--effort", s["effort"]]
        if s.get("skip_permissions"):
            cmd += ["--dangerously-skip-permissions"]
        if conversation:
            cmd += ["--conversation", conversation]
    LOGS.mkdir(exist_ok=True)
    log = open(LOGS / f"{p['id']}.log", "a")
    log.write(f"\n===== {now()} {builder} {'(resume ' + conversation + ')' if conversation else ''}\n")
    proc = subprocess.Popen(cmd, cwd=ROOT, stdin=subprocess.DEVNULL if env else None, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True, bufsize=1, env=env)
    result, steps, denied, last_beat = None, 0, [], 0
    import threading

    def read_err():
        for line in proc.stderr:
            log.write("[stderr] " + line)
            if builder == "agy" and re.search(r"denied|not allowed|permission", line, re.I):
                denied.append(line.strip()[:300])

    t = threading.Thread(target=read_err, daemon=True)
    t.start()
    last_out = {"t": time.time()}

    def watchdog():
        # A test that never finishes leaves agy waiting forever. After stall_minutes of
        # silence, kill hung flutter test processes started under this agy process.
        limit = s.get("stall_minutes", 15) * 60
        while proc.poll() is None:
            time.sleep(30)
            if time.time() - last_out["t"] < limit:
                continue
            killed = kill_hung_tests(proc.pid)
            log.write(f"\n[runner] no output for {limit // 60} min; killed hung test processes: {killed or 'none found'}\n")
            log.flush()
            if not killed:
                notify(f"{builder} looks stuck", f"{p['id']}: no output for {limit // 60} min and no hung test to stop.", "high", b)
            last_out["t"] = time.time()

    threading.Thread(target=watchdog, daemon=True).start()
    for line in proc.stdout:
        last_out["t"] = time.time()
        log.write(line)
        if STOP["flag"]:
            proc.send_signal(signal.SIGINT)
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        for ev in claude_events(ev) if builder == "claude" else [ev]:
            kind = ev.get("event")
            body = ev.get(kind) if isinstance(ev.get(kind), dict) else ev
            cid = body.get("conversation_id") or ev.get("conversation_id")
            if cid and not p.get("conversation"):
                p["conversation"] = cid
                save(b)
            if kind == "step_update" and body.get("state") == "DONE":
                steps += 1
                if body.get("step_type") == "tool":
                    b["runner"]["current_step"] = f"step {steps}: {body.get('tool_name')}"
            if kind == "result":
                result = body
                denied += body.get("denials") or []
        if time.time() - last_beat > 20:
            b["runner"]["heartbeat"] = now()
            save(b)
            last_beat = time.time()
    proc.wait()
    t.join(timeout=5)
    log.close()
    return proc.returncode, result or {}, steps, denied


def kill_hung_tests(root_pid):
    """Kill flutter/dart test processes that descend from root_pid. Returns their pids."""
    ps = sh(["ps", "-axo", "pid=,ppid=,command="]).stdout.splitlines()
    kids, cmds = {}, {}
    for line in ps:
        parts = line.strip().split(None, 2)
        if len(parts) < 3:
            continue
        pid, ppid, cmd = int(parts[0]), int(parts[1]), parts[2]
        kids.setdefault(ppid, []).append(pid)
        cmds[pid] = cmd
    desc, stack = [], [root_pid]
    while stack:
        for c in kids.get(stack.pop(), []):
            desc.append(c)
            stack.append(c)
    hung = [x for x in desc if re.search(r"flutter_tester|flutter(_tools)?\S*\s+test\b|flutter\s+test\b|dart\s+test\b", cmds.get(x, ""))]
    for x in hung:
        try:
            os.kill(x, signal.SIGTERM)
        except OSError:
            pass
    return hung


# ---------- verification ----------
def verify(p):
    """verify_code plus the report: an agent that stopped early can leave passing but unfinished work."""
    ok, m, tail = verify_code(p)
    if ok and not (REPORTS / f"{p['id']}.json").exists():
        return False, m, (f"The checks pass, but plan/runner/reports/{p['id']}.json is missing, so the task looks unfinished. "
                          f"Go through every acceptance criterion in {p['file']}, finish what is missing, then write the report.")
    return ok, m, tail


def verify_code(p):
    """Returns (ok, metrics, tail)."""
    m = {"tests_total": None, "tests_failed": None, "analyze_warnings": None, "coverage_core": None}
    if not (ROOT / "pubspec.yaml").exists():
        return True, m, "no pubspec.yaml yet, skipped"
    out = []
    dirs = [d for d in ("lib", "test", "integration_test") if (ROOT / d).exists()]
    f = sh(dart_cmd() + ["format", "--output=none", "--set-exit-if-changed", *dirs], timeout=600)
    out.append(f.stdout[-1500:])
    a = sh(flutter_cmd() + ["analyze", "--no-fatal-infos"], timeout=1200)
    m["analyze_warnings"] = len(re.findall(r"^\s*(warning|error) •", a.stdout, re.M))
    out.append(a.stdout[-3000:])
    passed = failed = 0
    if (ROOT / "test").exists():
        tr = sh(flutter_cmd() + ["test", "--coverage", "--reporter", "json", "--timeout", "120s"], timeout=2400)
        for line in tr.stdout.splitlines():
            try:
                e = json.loads(line)
            except ValueError:
                continue
            if e.get("type") == "testDone" and not e.get("hidden"):
                if e.get("result") == "success":
                    passed += 1
                else:
                    failed += 1
        m["tests_total"], m["tests_failed"] = passed + failed, failed
        out.append(tr.stderr[-2000:] if failed or tr.returncode else "")
        m["coverage_core"] = core_coverage()
        tests_ok = tr.returncode == 0
    else:
        tests_ok = True
    ok = f.returncode == 0 and a.returncode == 0 and tests_ok
    return ok, m, "\n".join(x for x in out if x)[-6000:]


def core_coverage():
    lcov = ROOT / "coverage" / "lcov.info"
    if not lcov.exists():
        return None
    hit = total = 0
    cur = None
    for line in lcov.read_text().splitlines():
        if line.startswith("SF:"):
            cur = "lib/core/" in line
        elif line.startswith("LF:") and cur:
            total += int(line[3:])
        elif line.startswith("LH:") and cur:
            hit += int(line[3:])
    return round(100 * hit / total, 1) if total else None


# ---------- one prompt ----------
def run_prompt(b, p):
    s = b["settings"]
    resume = p["status"] == "interrupted" and p.get("conversation")
    if not (resume and p.get("branch") and git("branch", "--show-current") == p["branch"]):
        git("checkout", "main")
    base = git("rev-parse", "main")
    branch = p.get("branch") or slug_of(p)
    if branch in git("branch", "--list", branch):
        git("checkout", branch)
    else:
        git("checkout", "-b", branch)
    p.update(branch=branch, status="running", started=p.get("started") or now(), note="")
    b["runner"].update(state="running", current=p["id"], reason=None)
    run = {"prompt": p["id"], "conversation": None, "started": now(), "base_commit": base, "fix_rounds": 0}
    b["runs"].append(run)
    event(b, f"{p['id']} started on {branch}" + (" (resuming)" if resume else ""))

    text = INSTRUCTION.format(id=p["id"], file=p["file"], branch=branch)
    deferred = [d for d in b["decisions"] if d["status"] == "deferred" and d["id"] in p.get("decisions", [])]
    if deferred:
        text += "\nThese decisions are deferred until after the end-to-end build; use the stated default and don't build anything that depends on them beyond it:\n" + "\n".join(f"- {d['id']} {d['question']}: {d.get('answer') or 'build the approved main design only'}" for d in deferred)
    if p.get("missing_env"):
        text += ("\nThese keys are not available yet: " + ", ".join(p["missing_env"]) + ". Build and test against local Supabase (supabase start) and placeholders read from env/staging.json; "
                 "keep the code ready for the real keys, mark anything that only works with real keys as a review item, and don't block on them.")
    if resume:
        text = "You were interrupted. Continue where you stopped; don't redo finished steps.\n" + text
    t0 = time.time()
    run["builder"] = s.get("builder", "agy")
    code, res, steps, denied = run_agent(b, p, text, p.get("conversation") if resume else None)
    run["conversation"] = p.get("conversation")
    if STOP["flag"]:
        p["status"] = "interrupted"
        run["result"] = "interrupted"
        event(b, f"{p['id']} interrupted. Run again to resume it.")
        return False
    blocked = [d for d in denied if "auto-denied" in d or "no output produced" in d]
    if blocked:
        p["status"] = "failed"
        p["note"] = "agy was blocked by a permission it can't ask for headless. Add the allow rule (see log), then retry. " + blocked[0][:200]
        run["result"] = "permission-denied"
        event(b, f"{p['id']} blocked by agy permissions: {blocked[0][:160]}")
        return False
    if res.get("error") == "interrupted" and p.get("auto_resumes", 0) < 2:
        # agy sometimes stops itself mid-run; resume the same conversation instead of stopping.
        p["auto_resumes"] = p.get("auto_resumes", 0) + 1
        p["status"] = "interrupted"
        run["result"] = "interrupted"
        event(b, f"{p['id']} agy stopped itself; resuming (try {p['auto_resumes']})")
        return run_prompt(b, p)
    if code != 0 or res.get("status") not in (None, "SUCCESS"):
        p["status"] = "failed"
        p["note"] = f"{run['builder']} ended with {res.get('status') or code}: {str(res.get('error'))[:200]}"
        run["result"] = "agy-error"
        event(b, f"{p['id']} {run['builder']} error: {p['note']}")
        return False

    ok, metrics, tail = (True, {}, "")
    if s.get("verify", True):
        ok, metrics, tail = verify(p)
        while not ok and run["fix_rounds"] < s.get("max_fix_rounds", 2) and not STOP["flag"]:
            run["fix_rounds"] += 1
            event(b, f"{p['id']} verification failed, fix round {run['fix_rounds']}")
            run_agent(b, p, FIX.format(id=p["id"], tail=tail), p.get("conversation"))
            ok, metrics, tail = verify(p)

    if git("status", "--porcelain"):
        git("add", "-A")  # build.json is gitignored
        git("commit", "-m", f"{p['id']}: runner commit of remaining changes", check=False)
    stat = git("diff", "--shortstat", f"{base}..HEAD", check=False)
    nums = {k: int(v) for v, k in re.findall(r"(\d+) (file|insertion|deletion)", stat)}
    usage = res.get("usage") or {}
    run.update(
        finished=now(), minutes=round((time.time() - t0) / 60, 1), steps=steps,
        files_changed=nums.get("file", 0), lines_added=nums.get("insertion", 0), lines_removed=nums.get("deletion", 0),
        tokens=usage.get("total_tokens"), denied=denied[:10], commit=git("rev-parse", "--short", "HEAD"), **metrics,
    )
    p["commit"] = run["commit"]
    report = read_report(b, p)
    if ok and not report and run["files_changed"] == 0:
        ok = False
        tail = "agy changed no files and wrote no report"
        p["note"] = "agy changed no files and wrote no report. See the log."
    if not ok:
        p["status"] = "failed"
        p["note"] = p.get("note") or "Verification still failing after fix rounds. See the log."
        run["result"] = "verify-failed"
        event(b, f"{p['id']} failed verification")
        return False
    run["result"] = "ok"
    blocking = [q for q in b["questions"] if q.get("from") == p["id"] and q.get("blocking") and q["status"] != "answered"]
    if blocking and s.get("stop_on_blocking_question", True):
        p["status"] = "needs-you"
        p["finished"] = now()
        event(b, f"{p['id']} built but raised a blocking question; not merged")
        return False
    merge(b, p)
    p["finished"] = now()
    p["status"] = "review" if p.get("review_after") and not s.get("defer_reviews") else "built"
    if p.get("review_after"):
        add_review(b, p, p["review_after"])
    for k in p.pop("missing_env", None) or []:
        add_review(b, p, f"Built without {k}: add it to env/staging.json and test with the real service")
    event(b, f"{p['id']} {p['status']} in {run['minutes']} min ({run.get('tests_total')} tests)")
    if s.get("notify_each_prompt", True) and p["status"] == "built":
        notify(f"{p['id']} built", f"{p['title']}: {run['minutes']} min, {run.get('tests_total')} tests. Moving on.", "low", b)
    return p["status"] == "built"


def read_report(b, p):
    f = REPORTS / f"{p['id']}.json"
    if not f.exists():
        p["note"] = "agy wrote no report"
        return {}
    try:
        r = json.loads(f.read_text())
    except ValueError:
        p["note"] = "report is not valid JSON"
        return {}
    p["summary"] = r.get("summary", "")[:500]
    p["platforms"] = r.get("platforms_run", [])
    p["deviations"] = r.get("deviations", [])[:20]
    p["left_for_later"] = r.get("left_for_later", [])[:20]
    for q in r.get("product_questions", []):
        text = q if isinstance(q, str) else q.get("question", "")
        if text and not any(x["question"] == text for x in b["questions"]):
            b["questions"].append({"id": f"Q{len(b['questions']) + 1:02d}", "from": p["id"], "question": text,
                                   "blocking": bool(isinstance(q, dict) and q.get("blocking")), "status": "open", "answer": ""})
    for item in r.get("review_items", []):
        add_review(b, p, item)
    return r


def add_review(b, p, item):
    if any(x["prompt"] == p["id"] and x["item"] == item for x in b["reviews"]):
        return
    b["reviews"].append({"id": f"R{len(b['reviews']) + 1:02d}", "prompt": p["id"], "item": item, "status": "open"})


def merge(b, p):
    if not b["settings"].get("merge_to_main", True):
        return
    git("checkout", "main")
    git("merge", "--no-ff", p["branch"], "-m", f"Merge {p['id']}: {p['title']}")
    if b["settings"].get("push"):
        r = sh(["git", "push", "origin", "main", p["branch"]])
        if r.returncode != 0:
            p["note"] = (p.get("note", "") + " push failed").strip()


# ---------- commands ----------
def cmd_run(args):
    b = load()
    if LOCK.exists():
        pid = LOCK.read_text().strip()
        try:
            os.kill(int(pid), 0)
            sys.exit(f"The runner is already running (pid {pid}).")
        except (OSError, ValueError):
            pass
    if args.dry_run:
        p = next_prompt(b)
        print("Next:", p and f"{p['id']} {p['title']}")
        print("Gate:", (gate(b, p) if p else "all prompts built") or "none, it would start now")
        return
    for x in b["prompts"]:
        if x["status"] == "running":  # left over from a crash or a closed terminal
            x["status"] = "interrupted"
    LOCK.write_text(str(os.getpid()))
    signal.signal(signal.SIGINT, lambda *_: STOP.update(flag=True))
    signal.signal(signal.SIGTERM, lambda *_: STOP.update(flag=True))
    ran = 0
    try:
        while not STOP["flag"]:
            p = next_prompt(b)
            if not p:
                b["runner"].update(state="finished", current=None, reason="Every prompt is built.")
                event(b, "All prompts built")
                notify("Finished", "Every prompt is built.", "high", b)
                break
            if args.only and p["id"].lower() != args.only.lower():
                break
            reason = gate(b, p)
            if reason:
                b["runner"].update(state="waiting", current=None, reason=reason)
                event(b, "Stopped: " + reason)
                notify("Needs you", reason, "high", b)
                break
            cont = run_prompt(b, p)
            ran += 1
            if not cont:
                if p["status"] == "review":
                    reason = f"{p['id']} is ready for your review: {p['review_after']}. Then: run.py approve {p['id']}"
                else:
                    reason = f"{p['id']} is {p['status']}. {p.get('note', '')}"
                b["runner"].update(state="waiting", current=None, reason=reason)
                event(b, "Stopped: " + reason)
                notify("Needs you", reason, "high", b)
                break
            if args.max and ran >= args.max:
                b["runner"].update(state="stopped", current=None, reason=f"Stopped after {ran} prompts (--max).")
                save(b)
                break
        if STOP["flag"]:
            b["runner"].update(state="stopped", current=None, reason="Stopped by you. Run again to continue.")
            save(b)
    finally:
        LOCK.unlink(missing_ok=True)
        try:
            git("checkout", "main", check=False)
        except Exception:
            pass


def cmd_status(_):
    b = load()
    r = b["runner"]
    print(f"Runner: {r['state']}  current: {r.get('current')}\n{r.get('reason') or ''}\nLast: {r.get('last_event')}\n")
    for p in sorted(b["prompts"], key=lambda x: x["order"]):
        print(f"  {p['id']:5} {p['status']:15} {p['title']}")
    od = [d for d in b["decisions"] if d["status"] != "decided"]
    oq = [q for q in b["questions"] if q["status"] != "answered"]
    orv = [x for x in b["reviews"] if x["status"] != "done"]
    print(f"\nOpen: {len(od)} decisions, {len(oq)} questions, {len(orv)} review items")
    p = next_prompt(b)
    if p:
        print(f"Next: {p['id']}. Gate: {gate(b, p) or 'none'}")


def cmd_approve(args):
    b = load()
    target = prompt_by_id(b, args.id)
    for p in b["prompts"]:
        if p["order"] <= target["order"] and p["status"] in ("built", "review", "running-manual"):
            p["status"] = "done"
            p["finished"] = p.get("finished") or now()
            p["approved"] = now()
            for x in b["reviews"]:
                if x["prompt"] == p["id"]:
                    x["status"] = "done"
    if args.note:
        target["note"] = args.note
    b["runner"]["reason"] = None
    event(b, f"You approved up to {target['id']}")


def cmd_decide(args):
    b = load()
    for d in b["decisions"]:
        if d["id"].lower() == args.id.lower():
            d.update(status="decided", answer=args.answer, decided=now())
            event(b, f"Decision {d['id']}: {args.answer}")
            print("Also tell the planning project, so docs/decisions.md and the prompts stay in step.")
            return
    sys.exit(f"Unknown decision {args.id}")


def cmd_answer(args):
    b = load()
    for q in b["questions"]:
        if q["id"].lower() == args.id.lower():
            q.update(status="answered", answer=args.answer, answered=now())
            event(b, f"Answered {q['id']}")
            return
    sys.exit(f"Unknown question {args.id}")


def cmd_builder(args):
    b = load()
    b["settings"]["builder"] = args.name
    event(b, f"Builder set to {args.name}")


def cmd_retry(args):
    b = load()
    p = prompt_by_id(b, args.id)
    p["status"] = "interrupted" if p.get("conversation") and not args.fresh else "queued"
    if args.fresh:
        p["conversation"] = None
    event(b, f"{p['id']} queued again")


def cmd_add(args):
    """Queue prompts from a JSON list: [{id, title, phase, file, depends, decisions, review_after, platforms}]."""
    b = load()
    have = {p["id"] for p in b["prompts"]}
    order = max((p["order"] for p in b["prompts"]), default=0)
    added = []
    for e in json.loads(Path(args.file).read_text()):
        if e["id"] in have:
            continue
        if not (ROOT / e["file"]).exists():
            sys.exit(f"{e['id']}: {e['file']} does not exist")
        order += 1
        p = {"status": "queued", "depends": [], "decisions": [], "review_after": None,
             "platforms": ["android", "ios", "web"], "note": ""}
        p.update(e)
        p["order"] = order
        b["prompts"].append(p)
        added.append(e["id"])
    if b["runner"].get("state") == "finished" and added:
        b["runner"].update(state="stopped", reason=f"New prompts queued: {', '.join(added)}. Run again to build them.")
    event(b, f"Queued {', '.join(added) or 'nothing new'}")


def main():
    ap = argparse.ArgumentParser(description="PlanB build runner")
    sub = ap.add_subparsers(dest="cmd")
    r = sub.add_parser("run", help="run prompts until a gate")
    r.add_argument("--dry-run", action="store_true")
    r.add_argument("--only", help="run just this prompt id if it is next")
    r.add_argument("--max", type=int, help="stop after this many prompts")
    sub.add_parser("status")
    a = sub.add_parser("approve"); a.add_argument("id"); a.add_argument("--note")
    d = sub.add_parser("decide"); d.add_argument("id"); d.add_argument("answer")
    q = sub.add_parser("answer"); q.add_argument("id"); q.add_argument("answer")
    n = sub.add_parser("add", help="queue prompts from a JSON file"); n.add_argument("file")
    c = sub.add_parser("builder", help="choose who builds"); c.add_argument("name", choices=["agy", "claude"])
    t = sub.add_parser("retry"); t.add_argument("id"); t.add_argument("--fresh", action="store_true", help="start a new agy conversation")
    args = ap.parse_args()
    if args.cmd in (None, "run"):
        if args.cmd is None:
            args.dry_run, args.only, args.max = False, None, None
        cmd_run(args)
    else:
        {"status": cmd_status, "approve": cmd_approve, "decide": cmd_decide, "answer": cmd_answer, "retry": cmd_retry, "add": cmd_add, "builder": cmd_builder}[args.cmd](args)


if __name__ == "__main__":
    main()
