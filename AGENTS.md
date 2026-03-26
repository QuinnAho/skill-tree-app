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

- [ ] Add `CHECK (trick_id != prereq_id)` to `trick_prereqs` table in schema SQL
- [ ] Clarify username collection at sign-up: username field in sign-up form, passed via `options.data.username`, trigger reads from `raw_user_meta_data`
- [ ] Pin exact trick count (e.g., 18) instead of "15-20" range for deterministic AC3
- [ ] Add `attempt-videos` Supabase Storage bucket creation to migration or seed
- [ ] Add DAG validation query/script for seed-time cycle detection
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

1. [ ] **Apply spec revisions (punch list above)**
   - Spec: All three specs in `.claude/specs/`
   - Acceptance criteria:
     - [ ] All revision items above are applied to the respective spec files
     - [ ] CLAUDE.md `canUnlock` signature updated to 3-arg version
     - [ ] No conflicting information between CLAUDE.md and specs
   - Tests required: No (documentation only)
   - Estimated complexity: Low

2. [ ] **FEAT-001 Task 1-3: Expo scaffolding + directory structure + linting**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - Acceptance criteria:
     - [ ] `npx expo start` launches without errors
     - [ ] Directory structure matches CLAUDE.md
     - [ ] ESLint + Prettier configured; `npm run lint` passes
     - [ ] TypeScript strict mode; `npx tsc --noEmit` passes
   - Tests required: Yes (CI smoke test)
   - Estimated complexity: Medium

3. [ ] **FEAT-001 Task 4-8: Supabase schema + RLS + seed data**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - Acceptance criteria:
     - [ ] `supabase db reset` creates all 9 tables + Storage bucket
     - [ ] RLS enabled on all tables; unauthorized access blocked
     - [ ] Seed data loads: 1 sport, 18 tricks, prereq DAG (no cycles)
     - [ ] `CHECK (trick_id != prereq_id)` on `trick_prereqs`
     - [ ] Profile creation trigger works on auth.user insert
   - Tests required: Yes (migration test, RLS tests, DAG validation)
   - Estimated complexity: Medium

4. [ ] **FEAT-001 Task 9-10: Supabase client + type generation**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - Acceptance criteria:
     - [ ] Supabase client singleton in `src/lib/supabase.ts` with SecureStore
     - [ ] Generated types in `src/lib/types.ts` match schema
     - [ ] `.env.example` documents required variables
   - Tests required: Yes (client connection test)
   - Estimated complexity: Low

5. [ ] **FEAT-001 Task 11: Domain logic pure functions (TDD)**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - Acceptance criteria:
     - [ ] `canUnlock(trick, prereqs, userUnlocks)` — correct for all cases
     - [ ] `buildTrickGraph(tricks, prereqs)` — returns valid adjacency list
     - [ ] `suggestNextTricks(tricks, prereqs, userUnlocks)` — correct suggestions
     - [ ] `calculateCategoryProgress(tricks, userUnlocks)` — accurate percentages
     - [ ] 100% branch coverage; mutation score >80%
   - Tests required: Yes (write tests FIRST)
   - Estimated complexity: Medium

6. [ ] **FEAT-001 Task 12-15: Auth flow + tab shell + integration test**
   - Spec: `.claude/specs/feat-001-bootstrap-data-layer.md`
   - Acceptance criteria:
     - [ ] Sign up with email/password/username creates user + profile
     - [ ] Sign in, sign out work; session persists across restart
     - [ ] Tab navigation shell: Tree, Feed, Profile (placeholders)
     - [ ] Full integration: boot → sign up → see tabs → sign out
   - Tests required: Yes (integration tests with Supabase local)
   - Estimated complexity: High

### Priority 2 (If Time Permits)

7. [ ] **FEAT-002 Task 1-5: Skill tree screen + trick detail**
   - Spec: `.claude/specs/feat-002-skill-tree-unlock.md`
   - Acceptance criteria:
     - [ ] Skill tree shows all tricks grouped by category
     - [ ] 3-state visual: Locked / Unlockable / Unlocked
     - [ ] Trick detail shows prereqs with their lock status
     - [ ] TanStack Query hooks for tricks + unlocks
   - Tests required: Yes (component + integration tests)
   - Estimated complexity: Medium

8. [ ] **FEAT-002 Task 6-13: Video upload + unlock flow + progress**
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
