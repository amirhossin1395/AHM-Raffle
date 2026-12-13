# AHM Raffle Ultra 1.00 — Product & UI Design

## Product identity
- Product name: AHM Raffle
- Positioning: Persian-first, offline-first tool for transparent, free random selection.
- Supported targets: Windows 10/11 x64 and Android 11–17.
- Default language: Persian (RTL). No account or network connection required for core use.
- No paid entry, wagering, betting, or payment flow.

## Visual direction
A polished Material 3 interface with a calm dark-violet identity, warm gold accent, generous spacing, rounded 20–24 px surfaces, clear typography, and restrained motion. The interface must adapt to narrow phones, tablets, and wide desktop windows.

### Design tokens
- Primary: #6046A5
- Primary deep: #38266F
- Accent: #E5A93D
- Success: #268C83
- Surface: #FFFFFF / dark theme surface
- Background: #F6F4FA / dark theme background
- Card radius: 20 px
- Control radius: 14 px
- Base spacing: 4, 8, 12, 16, 24, 32 px
- Motion: 180–320 ms; respect reduced-motion settings.

## Navigation
1. خانه: overview, active list, quick actions, recent activity.
2. فهرست‌ها: create, rename, duplicate, archive, delete, import, export.
3. شرکت‌کنندگان: add/edit/remove, bulk paste, search, filters, duplicate handling, tags and notes.
4. انتخاب: random draw, wheel presentation, number of selected entries, exclusions, no-repeat mode.
5. نتایج و تاریخچه: result details, timestamps, list snapshot, export and clear-history confirmation.
6. تنظیمات: theme, sound, animation, language-ready structure, backup/restore, privacy and about.

## Core workflows
### Create a list
Create a named list, optionally add a description, then add people one by one, paste multiple lines, or import CSV/TXT. Show a preview and validation summary before import. Never silently discard malformed rows.

### Run a draw
Choose an active list, eligible entries, selection count, and whether selected entries remain eligible for later rounds. Show a pre-draw summary. Use a cryptographically secure random source for selection. The animation is presentation only and must not affect the random result. Store a reproducible audit record of the input snapshot, selected entry IDs, timestamp, and settings. Do not claim that a public verifiable proof exists unless one is actually implemented.

### Review results
Display selected names clearly, preserve duplicate names as distinct records, allow copying/exporting results, and show the source list and draw settings. Undo/removal must be explicit and reversible where possible.

## Data model
- RaffleList: id, name, description, createdAt, updatedAt, archivedAt.
- Participant: id, listId, displayName, normalizedName, tags, note, createdAt, isActive.
- DrawSession: id, listId, createdAt, eligibleCount, selectedCount, settingsSnapshot, selectedParticipantIds.
- AppSettings: themeMode, soundEnabled, animationEnabled, removeSelectedByDefault, locale.
Use stable IDs; never use display names as unique keys. Store dates in ISO-8601 UTC and format locally in UI.

## Data integrity and privacy
- Local-first storage; no analytics or network requests in the core app.
- Versioned backup format with schemaVersion, exportedAt, appVersion, lists, participants, sessions, and settings.
- Validate a backup completely before replacing current data.
- Use atomic writes or transactional database operations.
- Provide a clear-data flow with confirmation and a fresh backup reminder.
- Import preview must report accepted rows, skipped rows, duplicates, and reasons.

## Accessibility and quality
- RTL layout and Persian number/date formatting throughout.
- Keyboard navigation and shortcuts on Windows.
- Semantic labels, scalable text, sufficient contrast, and large touch targets.
- Loading, empty, error, and success states for every major screen.
- No animation-only information; all state changes must be conveyed in text.
- Tests for random selection, duplicate identities, import parsing, backup migration, and persistence.

## Release gates for 1.00
1. Multi-list database model and migration tests.
2. Complete list/participant management.
3. Draw engine tests and audited result records.
4. Wheel animation that does not alter selection outcome.
5. CSV/TXT import and CSV export with preview and validation.
6. Versioned backup/restore with corruption tests.
7. Settings, light/dark theme, accessibility and responsive layouts.
8. CI green for Flutter analyze and tests on every commit.
9. Android release APK and Windows x64 package built and smoke-tested.
10. Release notes, privacy policy, license, checksums, and signed production builds where signing credentials are available.

A feature is not considered complete until its implementation, tests, and platform behavior are verified.

---

©️2026 AHM
