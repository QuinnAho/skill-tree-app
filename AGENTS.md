# AGENTS.md - Codex Instruction File

This file is read by OpenAI Codex at the start of each overnight session. It contains the project constitution, current task list, and completion signals.

## Project Constitution

See `CLAUDE.md` for full architectural principles. Key rules for Codex:

### DO
- Follow specs exactly as written
- Write tests BEFORE implementation (TDD)
- Commit after each passing task
- Update STATUS.md after each task
- Run quality gates before committing
- Use GPT-5.4-mini for simple tasks to save rate limits

### DO NOT
- Make architectural decisions (flag for Claude)
- Deviate from spec without explicit instruction
- Skip tests to move faster
- Commit failing code
- Ignore linter errors
- Add features not in the spec

## Completion Signals

- `TASK_COMPLETE` - Current task finished, move to next
- `BLOCKED` - Cannot proceed, needs human/Claude intervention
- `ALL_TASKS_DONE` - All tasks in current list completed
- `RATE_LIMITED` - Hit rate limits, pause and retry

## Spec Revision Punch List (Pre-Implementation)

Before starting implementation, apply these revisions identified during spec analysis.

### Cross-Cutting

- [ ] **Video thumbnail strategy**: Decide and document in both FEAT-002 and FEAT-003. Recommendation: use a play-button placeholder over a static poster frame (no server-side thumbnail generation for MVP).
- [ ] **`canUnlock` signature mismatch**: CLAUDE.md says `canUnlock(trick, userProgress)` but FEAT-001 says `canUnlock(trick, prereqs, userUnlocks)`. Align to the 3-arg version in both files.

### FEAT-001 Revisions

- [x] Add `CHECK (trick_id != prereq_id)` to `trick_prereqs` table in schema SQL — DONE (03d8803)
- [x] Clarify username collection at sign-up — DONE (trigger reads `raw_user_meta_data ->> 'username'`)
- [x] Pin exact trick count (18) — DONE (seed has exactly 18 tricks)
- [x] Add `attempt-videos` Supabase Storage bucket creation to migration — DONE (03d8803)
- [x] Add DAG validation script for seed-time cycle detection — DONE (`scripts/validate-seed-dag.cjs`)
- [ ] Add CI smoke test for AC1 (e.g., `npx expo export --platform web`) instead of manual-only

### FEAT-002 Revisions

- [ ] Define 3-state lock model explicitly in FR1: **Locked** (prereqs not met, dimmed), **Unlockable** (prereqs met but not yet unlocked, highlighted border), **Unlocked** (completed, full color)
- [ ] Promote "unlocks are permanent" from Open Questions to explicit business rule in FR5
- [ ] Clarify upload progress approach: Supabase `upload()` doesn't expose native progress — note that `tus-js-client` or XHR may be needed
- [ ] Narrow accepted video formats: mp4 and mov (native iOS/Android); drop webm
- [ ] Specify unlock confirmation as toast (not modal) for consistency
- [ ] Add note: locked tricks show disabled Upload button with tooltip listing missing prereqs

### FEAT-003 Revisions

- [ ] Specify where user search UI lives: search bar at top of Feed tab
- [ ] Clarify own-profile vs other-profile: Profile tab reuses `profile/[id].tsx` with `id = currentUser`, hides Follow button
- [ ] Add `text_pattern_ops` index on `profiles.username` for prefix search performance
- [ ] Pin profile attempt grid: show latest 9 attempts (3x3 grid), "See all" for full list
- [ ] Specify like debounce interval: 500ms on mutation, optimistic UI is instant
- [ ] Specify XSS sanitization: React Native `Text` auto-escapes on render; validate body length server-side via RLS/check constraint
- [ ] Note feed query scaling concern: correlated subqueries for counts are fine for MVP, consider denormalized counts later

---

## Current Task List

### Priority 1 (Must Complete Tonight)

1. [x] **Apply spec revisions (punch list above)** — DONE (Codex session 20260326_021340)

2. [x] **FEAT-001 Task 4-8: Supabase schema + RLS + seed data** — DONE (03d8803)
   - Schema, RLS, seed, trigger, DAG validation all verified by morning review
   - Live `supabase db reset` verification deferred until Docker is available

3. [ ] **Scaffolding cleanup (morning review finding)**
   - **Context**: Expo template was used as-is. Morning review found AC1 not met and directory structure diverged from CLAUDE.md. This task fixes it.
   - **Directory structure decision**: Keep `app/` at project root (Expo Router convention). Use `src/` for non-routing code (`features/`, `lib/`, `components/`). This overrides CLAUDE.md's `src/app/` — Expo Router expects `app/` at root.
   - Acceptance criteria:
     - [ ] Delete Expo template boilerplate files:
       - `components/EditScreenInfo.tsx`
       - `components/StyledText.tsx`
       - `components/Themed.tsx`
       - `components/useClientOnlyValue.ts`
       - `components/useClientOnlyValue.web.ts`
       - `components/useColorScheme.ts`
       - `components/useColorScheme.web.ts`
       - `components/ExternalLink.tsx`
       - `constants/Colors.ts`
       - `app/modal.tsx`
       - `app/+html.tsx`
       - `app/+not-found.tsx`
     - [ ] Rename tabs to match spec: `app/(tabs)/index.tsx` → `tree.tsx`, `app/(tabs)/two.tsx` → `feed.tsx`, add `profile.tsx`
     - [ ] Update `app/(tabs)/_layout.tsx`: 3 tabs (Tree, Feed, Profile) with appropriate icons, remove template imports (`Colors`, `useColorScheme`, `useClientOnlyValue`, modal link)
     - [ ] Update `app/_layout.tsx`: remove modal route, remove SpaceMono font loading (not needed), remove template `useColorScheme` import
     - [ ] Create empty directory stubs: `src/features/auth/`, `src/features/tricks/`, `src/features/attempts/`, `src/features/social/`, `src/features/profile/`, `src/lib/`, `src/components/`
     - [ ] Delete duplicate DAG validator: `scripts/validate-seed-dag.mjs` (keep `.cjs` which tests use)
     - [ ] All existing tests still pass
   - Tests required: Existing tests must pass
   - Estimated complexity: Low

4. [ ] **Schema minor fixes (morning review finding)**
   - Acceptance criteria:
     - [ ] Add `CHECK (follower_id <> following_id)` to `follows` table (prevent self-follow, same pattern as `trick_prereqs`)
     - [ ] Add Supabase Storage RLS policies for `attempt-videos` bucket:
       - Authenticated users can INSERT to path `{user_id}/*`
       - Authenticated users can SELECT their own files
       - Public read not allowed (use signed URLs)
     - [ ] All existing tests still pass
   - Tests required: Update `schema.test.js` to verify new constraint and storage policies
   - Estimated complexity: Low

5. [ ] **FEAT-001 Task 9-10: Supabase client + type generation**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - **Important path note**: Put files in `src/lib/supabase.ts` and `src/lib/types.ts` (under `src/`, not project root)
   - Acceptance criteria:
     - [ ] Supabase client singleton in `src/lib/supabase.ts` with `expo-secure-store` for token storage
     - [ ] Generated types in `src/lib/types.ts` match schema
     - [ ] `.env.example` already exists — verify it documents all required variables
   - Tests required: Yes (client instantiation test)
   - Estimated complexity: Low

6. [ ] **FEAT-001 Task 11: Domain logic pure functions (TDD)**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - **Important path note**: Put files in `src/features/tricks/domain-logic.ts` and `src/features/tricks/domain-logic.test.ts`
   - Acceptance criteria:
     - [ ] `canUnlock(trick, prereqs, userUnlocks)` — correct for all cases
     - [ ] `buildTrickGraph(tricks, prereqs)` — returns valid adjacency list
     - [ ] `suggestNextTricks(tricks, prereqs, userUnlocks)` — correct suggestions
     - [ ] `calculateCategoryProgress(tricks, userUnlocks)` — accurate percentages
     - [ ] 100% branch coverage; mutation score >80%
   - Tests required: Yes (write tests FIRST)
   - Estimated complexity: Medium

7. [ ] **FEAT-001 Task 12-15: Auth flow + tab shell + integration test**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - **Important path note**: Auth code goes in `src/features/auth/`. Auth screens go in `app/(auth)/`.
   - Acceptance criteria:
     - [ ] Sign up with email/password/username creates user + profile
     - [ ] Sign in, sign out work; session persists across restart
     - [ ] Tab navigation shell: Tree, Feed, Profile (placeholder content)
     - [ ] Full integration: boot → sign up → see tabs → sign out
   - Tests required: Yes (integration tests with Supabase local — if Docker unavailable, write static tests and flag for live verification)
   - Estimated complexity: High

### Priority 2 (If Time Permits)

8. [ ] **FEAT-002 Task 1-5: Skill tree screen + trick detail**
   - Spec: `.claude/specs/feat-002-skill-tree-unlock.md`
   - Acceptance criteria:
     - [ ] Skill tree shows all tricks grouped by category
     - [ ] 3-state visual: Locked / Unlockable / Unlocked
     - [ ] Trick detail shows prereqs with their lock status
     - [ ] TanStack Query hooks for tricks + unlocks
   - Tests required: Yes (component + integration tests)
   - Estimated complexity: Medium

9. [ ] **FEAT-002 Task 6-13: Video upload + unlock flow + progress**
   - Spec: `.claude/specs/feat-002-skill-tree-unlock.md`
   - Acceptance criteria:
     - [ ] Video picker selects mp4/mov from device library
     - [ ] Upload to Supabase Storage with progress indicator
     - [ ] Mark as landed → unlock check → unlock record created
     - [ ] Duplicate unlock is idempotent
     - [ ] Progress summary shows per-category stats
     - [ ] Video playback via signed URLs
   - Tests required: Yes (integration tests for full flow)
   - Estimated complexity: High

## Task Execution Protocol

For each task:

1. **Read** the spec file completely
2. **Write** failing tests for acceptance criteria
3. **Run** tests to confirm they fail
4. **Implement** minimum code to pass tests
5. **Run** full test suite + linter
6. **Run** `./scripts/quality-gate.sh`
7. **If pass**: Commit with descriptive message, update STATUS.md
8. **If fail**: Fix issues, repeat from step 5
9. **If blocked**: Update STATUS.md with blocker details, move to next task

## Blocker Handling

If you encounter a blocker:

1. Do NOT spend more than 15 minutes on a single issue
2. Document the blocker in STATUS.md:
   - What you tried
   - Error messages
   - Your hypothesis about the cause
3. Mark task as BLOCKED
4. Move to next task
5. Claude will review blockers in the morning

## Rate Limit Management

- Track remaining requests via response headers
- When below 20% capacity:
  - Switch to GPT-5.4-mini for simple tasks
  - Increase delay between requests
  - If below 5%, pause for 30 minutes

## Context Management

Codex has automatic context compaction. To help it work effectively:

- Keep each task focused and independent
- Reference file paths explicitly
- Don't assume context from previous tasks
- Each task should be completable in isolation

---

## Notes for Human

Update the "Current Task List" section each evening before running `./scripts/overnight-codex.sh`. Be specific:

- Link to spec files
- List concrete acceptance criteria
- Estimate complexity honestly
- Order by dependency (independent tasks first)

The more precise the task list, the more Codex can accomplish overnight.
