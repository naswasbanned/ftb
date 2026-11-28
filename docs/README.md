# Documentation Index — Feed the Beast

This folder is the **single source of truth** for designing, building, and tracking **Feed the Beast** across sessions and across our 3-person team.

## File Map

| File | Purpose | Update Cadence |
| :--- | :--- | :--- |
| [`PRD.md`](./PRD.md) | Master Product Requirements Document (vision, mechanics, economy, scope) | Whenever core scope or mechanics change |
| [`DESIGN_QUESTIONS.md`](./DESIGN_QUESTIONS.md) | Full 30-question Design & Alignment Questionnaire (confirming current build + filling gaps) | Fill in before Phase 2; archive decisions to `REVISIONS.md` |
| [`FIRST_BUILD.md`](./FIRST_BUILD.md) | Essential Build #1 file tree, step-by-step build order, and tool audit | During Phase 0–1 vertical slice |
| [`PROGRESS.md`](./PROGRESS.md) | High-level phase status, sprint focus, blockers, and completed work log | Every work session |
| [`CHECKLIST.md`](./CHECKLIST.md) | Granular task-by-task checklists for Phases 1–4 (Code, Art, UI, QA) | As tasks are checked off or added |
| [`WHATS_NEXT.md`](./WHATS_NEXT.md) | Exact next actions, open design questions, and next-session startup queue | End of every session |
| [`REVISIONS.md`](./REVISIONS.md) | Version changelog + Decision Log (why choices were made or changed) | On every PRD, architecture, or balance revision |
| [`ARCHITECTURE.md`](./ARCHITECTURE.md) | Rojo structure, Wally packages, Luau schemas, networking, security rules | When systems/remotes/schemas change |
| [`GAME_DATA_SPEC.md`](./GAME_DATA_SPEC.md) | Concrete tables for Beasts, Foods, Moves, Traits, Elements, and Evolutions | During balancing & content additions |

## Session Continuity Protocol (Never Lose Track)

At the **start** of any dev session:
1. Read [`WHATS_NEXT.md`](./WHATS_NEXT.md) and [`PROGRESS.md`](./PROGRESS.md).
2. Confirm any open questions or blockers before writing code.

At the **end** of any dev session:
1. Check off completed items in [`CHECKLIST.md`](./CHECKLIST.md).
2. Update status percentages & session log in [`PROGRESS.md`](./PROGRESS.md).
3. Record any design/tech changes in [`REVISIONS.md`](./REVISIONS.md).
4. Refresh the top 3–5 priorities in [`WHATS_NEXT.md`](./WHATS_NEXT.md).
