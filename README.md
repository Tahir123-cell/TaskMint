# TaskMint — Student-First Academic Planner

TaskMint is a **local-first, hybrid-AI Flutter academic planner** built for university and college students. It unifies tasks, courses, class timetables, calendar views, academic events, Pomodoro focus sessions, course-linked notes, a dynamic GPA calculator, honest progress tracking, and an AI-powered study planner inside a calm **Material 3 ("Forest Focus")** interface.

---

## Key Features

### 1. Local-First Persistence & Cloud Auth
- **SQLite Storage (Drift v2):** Works offline out of the box in **Guest Mode** with zero login friction.
- **Firebase Auth & Google Sign-In:** Supports Email/Password sign-up, sign-in, password reset, Google Sign-In, and smooth guest-to-account migration.
- **Profile & Customization:** Persistent custom profile avatar, Light/Dark/System Material 3 themes, and sample semester data loader for quick testing.

### 2. Hybrid AI Study Planner (Online AI + Offline Fallback)
- **Serverless Online AI:** Connects to a **Cloudflare Worker** backend proxy (keeping secret AI API keys off the client APK) to generate tailored study schedules using your open tasks, priorities, weekly timetable, upcoming exams, daily available time, preferred start time, and custom focus notes.
- **Smart Scheduling & Formatting:** Displays clear **Start – End time ranges** (e.g., `8:30 PM – 9:40 PM (70 min)`) on both draft and saved plans, and automatically inserts a **10-minute break** between back-to-back study blocks.
- **Smart Offline Fallback:** Automatically switches to a deterministic, rule-based local scheduler when offline or if the cloud service is unreachable.
- **Human-in-the-Loop Control:** Includes a privacy consent gate and lets you edit time/duration or remove blocks before approving and saving them to your Calendar.

### 3. Dynamic GPA & Grade Calculator
- **Default Unsynced Mode:** Keeps your GPA workspace clean by default; selectively bring in courses using the **Import Subjects** sheet or add courses manually with **+ Add Course**.
- **Custom Component Weightages (%):** Configure Midterm, Final, Quiz, and Assignment weightages per course (with quick presets like `30/50/10/10`, `40/40/10/10`, and *Apply to all courses*).
- **Multi-Quiz & Multi-Assignment Averaging:** Add multiple quizzes and assignments per course with automatic percentage averaging, optional *Drop Lowest*, live **4.0 GPA scale** calculation, and Final Exam target score estimation.

### 4. Home Dashboard & Honest Progress Tracking
- **Home Dashboard:** Displays greeting + persistent profile avatar, overdue alerts, **Next Class** card, Today's tasks with check-off + Undo, upcoming deadlines with live **Countdown Pills**, an interactive **Daily Focus Progress Bar** (tap to edit your daily goal directly), and a Quick-Add Task FAB.
- **Progress Analytics:** Tracks real timestamp-derived study minutes, focus streaks, course-wise focus breakdown, and live **Daily & Weekly (`× 7`) Focus Goals** synced across Home, Progress, and Profile (`15–360 min` slider + custom target dialog).

### 5. Tasks, Subjects, Timetable & Academic Events
- **Tasks:** Full CRUD with Today / Upcoming / Overdue / All / Completed tabs, live search, priority & subject filters, subtask checklists with completion progress, and delete confirmation.
- **Subjects & Courses:** Manage courses with course codes, semesters, instructor info, color tags, and archive/unarchive support.
- **Class Timetable & Calendar:** Day / Week / Agenda calendar views, weekly lecture schedule, overlap detection, and automatic **Free Study Gap Detection**.
- **Academic Events:** Track Assignments, Quizzes, and Exams with rooms/halls, live **Countdown Pills**, and interactive syllabus checklists.

### 6. Focus Timer, Notes, Reminders & Backup
- **Focus Timer (Pomodoro):** Classic `25/5`, Deep Flow `50/10`, and Continuous modes with audio cues and real-time session logging.
- **Academic Notes:** Course-linked and task-linked Markdown notes with a Write/Preview toggle.
- **Reminders:** Configurable Android notifications for upcoming classes and deadlines.
- **Export & Backup:** RFC-4180 CSV task export, PDF export, versioned JSON full-data backup, and validated JSON restore (Merge or Replace).

---

## Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter (Material 3) · Dart SDK `^3.13.5` |
| **State Management** | `flutter_riverpod` (`^3.5.0`) |
| **Navigation** | `go_router` (`^18.1.4`) |
| **Local Database** | `drift` (`^2.35.4`) + `drift_flutter` (SQLite v2) |
| **Authentication** | `firebase_core` (`^5.2.0`), `firebase_auth` (`^7.1.0`), `google_sign_in` (`^7.2.0`) |
| **AI Backend** | Cloudflare Workers (Serverless Proxy) + Local Deterministic Fallback |
| **Utilities & Media** | `pdf`, `audioplayers`, `file_picker`, `path_provider` |

---

## Project Structure

```text
lib/
├── main.dart
├── app/
│   ├── providers/        # Riverpod providers (session, planner, preferences)
│   ├── router/           # GoRouter routes & session redirects
│   └── theme/            # Material 3 "Forest Focus" light & dark themes
├── data/
│   ├── local/database/   # Drift AppDatabase (SQLite schema v2)
│   └── repositories/     # Drift repositories for session & planner data
├── domain/
│   ├── models/           # Tasks, Subjects, Events, Timetable, Notes, Preferences
│   └── services/         # Hybrid AI Planner, Firebase Auth, Notifications, Deterministic Planner
├── features/
│   ├── home/             # Dashboard & Guest Home
│   ├── tasks/            # Task list, filters & detail view
│   ├── calendar/         # Day/Week/Agenda calendar
│   ├── timetable/        # Weekly classes & free gap detection
│   ├── academic_events/  # Assignments, Quizzes & Exams
│   ├── focus/            # Pomodoro timer & audio cues
│   ├── progress/         # Streaks, daily/weekly goals & course breakdown
│   ├── gpa/              # Dynamic GPA & custom weightage calculator
│   ├── ai_planning/      # Hybrid AI Study Planner UI
│   ├── notes/            # Course-linked Markdown notes
│   ├── subjects/         # Course management
│   ├── export_backup/    # CSV, PDF & JSON backup/restore
│   ├── auth/             # Sign in, Sign up, Password reset & Guest migration
│   ├── onboarding/       # Splash & Onboarding flow
│   └── profile/          # Settings, Avatar, Theme, Focus Goal & Reminders
└── shared/widgets/       # AppShell, CountdownPill, NextClassCard, PriorityBadge
## Developers
- **Muhammad Tahir** (`@Tahir123-cell`)
- **Raja Muhammad Ismail** (`@rajaismail3792-tech`)
