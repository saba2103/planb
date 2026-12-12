// PlanB build tracker data. Edited by agy and Claude. Everything after 'window.PLANB_TRACKER =' must stay valid JSON. Check with: python3 plan/tracker/validate.py
window.PLANB_TRACKER = {
  "project": "PlanB",
  "updated": "2026-12-10",
  "columns": [
    "Backlog",
    "Ready",
    "In progress",
    "Review",
    "Done",
    "Blocked"
  ],
  "phases": [
    "Setup",
    "Foundation",
    "Backend",
    "Auth and sync",
    "Domain core",
    "Home and tasks",
    "Calendar",
    "Capture",
    "First run",
    "Insight",
    "Ship"
  ],
  "cards": [
    {
      "id": "S01",
      "title": "Create private GitHub repo and push this folder",
      "type": "setup",
      "phase": 0,
      "column": "Ready",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "S02",
      "title": "Install toolchain: FVM/Flutter 3.50, Xcode + CocoaPods, Android SDK + emulator, Chrome, Docker, Supabase CLI",
      "type": "setup",
      "phase": 0,
      "column": "Ready",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "S03",
      "title": "agy: sign in, add Figma MCP and Dart MCP servers",
      "type": "setup",
      "phase": 0,
      "column": "Ready",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "S04",
      "title": "Supabase staging project + keys in env/staging.json and GitHub secrets",
      "type": "setup",
      "phase": 0,
      "column": "Backlog",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "S05",
      "title": "Google OAuth clients (web, iOS, Android) and Apple Sign In setup",
      "type": "setup",
      "phase": 0,
      "column": "Backlog",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "S06",
      "title": "PowerSync instance connected to Supabase staging",
      "type": "setup",
      "phase": 0,
      "column": "Backlog",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "S07",
      "title": "Sentry project (DSN)",
      "type": "setup",
      "phase": 0,
      "column": "Backlog",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "S08",
      "title": "Store and deploy accounts: Play Console, Codemagic, Cloudflare Pages, PostHog, Supabase prod",
      "type": "setup",
      "phase": 0,
      "column": "Backlog",
      "owner": "Saba",
      "depends": [],
      "decisions": [],
      "prompt": null,
      "platforms": {},
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P00",
      "title": "Repo scaffold and CI skeleton",
      "type": "prompt",
      "phase": 0,
      "column": "Ready",
      "owner": "agy",
      "depends": [
        "S01",
        "S02",
        "S03"
      ],
      "decisions": [],
      "prompt": "plan/prompts/P00-repo-scaffold.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P01",
      "title": "Design tokens, theme and 5-tab shell",
      "type": "prompt",
      "phase": 1,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P00"
      ],
      "decisions": [],
      "prompt": "plan/prompts/P01-foundation-theme-shell.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P02",
      "title": "Supabase schema, RLS, tests, backup",
      "type": "prompt",
      "phase": 2,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P00"
      ],
      "decisions": [
        "D02"
      ],
      "prompt": "plan/prompts/P02-backend-schema.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P03",
      "title": "Sign in (Google + Apple) and PowerSync offline sync",
      "type": "prompt",
      "phase": 3,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P01",
        "P02"
      ],
      "decisions": [
        "D01"
      ],
      "prompt": "plan/prompts/P03-auth-sync.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P04",
      "title": "Domain core: time maths and repeats",
      "type": "prompt",
      "phase": 4,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P02"
      ],
      "decisions": [],
      "prompt": "plan/prompts/P04-domain-core.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P05a",
      "title": "Home: daily time console",
      "type": "prompt",
      "phase": 5,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P01",
        "P03",
        "P04"
      ],
      "decisions": [
        "D03"
      ],
      "prompt": "plan/prompts/P05a-home.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P05b",
      "title": "Create / Edit Task",
      "type": "prompt",
      "phase": 5,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P05a"
      ],
      "decisions": [
        "D04"
      ],
      "prompt": "plan/prompts/P05b-create-edit-task.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P06",
      "title": "Calendar, Task Detail, repeat edit/delete",
      "type": "prompt",
      "phase": 6,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P05b"
      ],
      "decisions": [
        "D04"
      ],
      "prompt": "plan/prompts/P06-calendar-detail.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P07a",
      "title": "Todo",
      "type": "prompt",
      "phase": 7,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P03",
        "P04"
      ],
      "decisions": [
        "D05"
      ],
      "prompt": "plan/prompts/P07a-todo.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P07b",
      "title": "Task Dump and Voice Dump",
      "type": "prompt",
      "phase": 7,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P05b"
      ],
      "decisions": [
        "D06"
      ],
      "prompt": "plan/prompts/P07b-task-dump-voice.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P08a",
      "title": "Onboarding",
      "type": "prompt",
      "phase": 8,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P05b"
      ],
      "decisions": [
        "D07"
      ],
      "prompt": "plan/prompts/P08a-onboarding.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P08b",
      "title": "Local notifications",
      "type": "prompt",
      "phase": 8,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P05b",
        "P07a"
      ],
      "decisions": [
        "D07"
      ],
      "prompt": "plan/prompts/P08b-notifications.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P09a",
      "title": "Charts",
      "type": "prompt",
      "phase": 9,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P04",
        "P06"
      ],
      "decisions": [
        "D08"
      ],
      "prompt": "plan/prompts/P09a-charts.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P09b",
      "title": "Profile and Settings",
      "type": "prompt",
      "phase": 9,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P08a",
        "P08b"
      ],
      "decisions": [
        "D09"
      ],
      "prompt": "plan/prompts/P09b-settings.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P10a",
      "title": "Tablet and desktop/web layouts",
      "type": "prompt",
      "phase": 10,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P07b",
        "P09a",
        "P09b"
      ],
      "decisions": [],
      "prompt": "plan/prompts/P10a-responsive.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    },
    {
      "id": "P10b",
      "title": "Analytics, hardening, release pipeline",
      "type": "prompt",
      "phase": 10,
      "column": "Backlog",
      "owner": "agy",
      "depends": [
        "P10a"
      ],
      "decisions": [
        "D10"
      ],
      "prompt": "plan/prompts/P10b-release.md",
      "platforms": {
        "android": false,
        "ios": false,
        "web": false
      },
      "started": null,
      "finished": null,
      "notes": ""
    }
  ],
  "decisions": [
    {
      "id": "D01",
      "question": "Real app bundle ID / application ID and display name (placeholder app.planb)",
      "needed_by": "P03",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D02",
      "question": "Revamp R2 'How did it go' check-in and R4 'by when': add DB fields now?",
      "needed_by": "P02",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D03",
      "question": "Revamp R1 Home (countdown payoff, slack warning, wind-down, past-task check-in, Monday fresh start)",
      "needed_by": "P05a",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D04",
      "question": "Revamp R2 Create Task (Fixed time nudge, Leisure = Anytime) and Task Detail check-in",
      "needed_by": "P05b",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D05",
      "question": "Revamp R3 Todo (progress, when chips)",
      "needed_by": "P07a",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D06",
      "question": "Revamp R4 Task Dump and Voice (review card, when + by when, evening voice dump)",
      "needed_by": "P07b",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D07",
      "question": "Revamp R5 Onboarding (head start, why this works, notifications permission screen)",
      "needed_by": "P08a",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D08",
      "question": "Revamp R6 Charts (day radial, week intensity, weekly review)",
      "needed_by": "P09a",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D09",
      "question": "Revamp R7 Settings (science settings)",
      "needed_by": "P09b",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D10",
      "question": "Terms and Privacy page URLs; PostHog 'share usage data' default",
      "needed_by": "P10b",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    },
    {
      "id": "D11",
      "question": "Sync status indicator look (not in Figma)",
      "needed_by": "P03",
      "status": "open",
      "owner": "Saba",
      "answer": ""
    }
  ],
  "questions": [],
  "reviews": [],
  "runs": []
};
