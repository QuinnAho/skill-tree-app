# Feature Specification: Project Bootstrap & Data Layer

## Overview

**Feature ID**: FEAT-001
**Priority**: P0
**Status**: Draft

### Problem Statement
No application code exists yet. We need the Expo project scaffolding, Supabase schema, seed data for trampoline tricks, authentication flow, and pure domain logic before any UI features can be built. This is the foundational slice that everything else depends on.

### User Story
As a developer, I want a working project skeleton with database schema, auth, and domain logic so that subsequent feature slices can build on a solid, tested foundation.

---

## Requirements

### Functional Requirements

#### FR1: Expo Project Scaffolding
- **Description**: Initialize a React Native + Expo project with TypeScript, Expo Router (file-based routing), and the feature-based directory structure defined in CLAUDE.md
- **Output**: Runnable Expo app with tab navigation shell (Tree, Feed, Profile tabs — all placeholder screens)
- **Validation**: `npx expo start` launches without errors; TypeScript strict mode passes

#### FR2: Supabase Schema
- **Description**: Create SQL migration files that define all core tables: `sports`, `tricks`, `trick_prereqs`, `profiles`, `trick_attempts`, `user_trick_unlocks`, `follows`, `comments`, `likes`
- **Notes**:
  - Add `CHECK (trick_id != prereq_id)` to `trick_prereqs` to prevent self-referencing prerequisite edges
  - Create the `attempt-videos` Supabase Storage bucket as part of migration or seed setup
- **Output**: Repeatable migration in `supabase/migrations/`
- **Validation**: Migration runs cleanly on a fresh Supabase project; all foreign keys and constraints enforced

#### FR3: Row-Level Security Policies
- **Description**: Define RLS policies for every table:
  - `sports`, `tricks`, `trick_prereqs`: Public read, no user write
  - `profiles`: Public read, owner update
  - `trick_attempts`: Public read, owner insert/update/delete
  - `user_trick_unlocks`: Public read, owner insert
  - `follows`: Public read, authenticated insert/delete (own rows only)
  - `comments`: Public read, authenticated insert, owner update/delete
  - `likes`: Public read, authenticated insert/delete (own rows only)
- **Validation**: Supabase RLS tests confirm unauthorized access is blocked

#### FR4: Trampoline Seed Data
- **Description**: Create seed SQL with a realistic trampoline trick graph:
  - 1 sport record (Trampoline)
  - Exactly 18 tricks across 4 categories: Front (front flip variants), Back (backflip variants), Twist (twist variants), Combo (combined moves)
  - 3 difficulty tiers: Beginner (no prereqs or 1 prereq), Intermediate (1-2 prereqs), Advanced (2+ prereqs)
  - Prerequisite edges forming a valid DAG (no cycles)
- **Output**: `supabase/seed.sql` that can be run after migration
- **Validation**: Seed data loads without constraint violations; prerequisite graph is acyclic; seed process includes a DAG validation query or script that fails on cycles

#### FR5: Supabase Client & Type Generation
- **Description**: Configure Supabase client singleton in `src/lib/supabase.ts` using `@supabase/supabase-js` with Expo-compatible async storage. Generate TypeScript types from the schema.
- **Output**: Typed Supabase client; generated types in `src/lib/types.ts`
- **Validation**: Types match schema; client connects to local Supabase instance

#### FR6: Authentication Flow
- **Description**: Implement email/password auth via Supabase Auth:
  - Sign up with email, password, and username in the form UI
  - Pass username via `options.data.username` during sign-up
  - Create profile row via trigger reading `raw_user_meta_data`
  - Sign in
  - Sign out
  - Persistent session (auto-restore on app restart)
  - Auth state hook (`useCurrentUser`)
- **Output**: Working auth screens behind `(auth)` route group; authenticated users routed to `(tabs)`
- **Validation**: Can sign up, sign out, sign back in; session persists across app restart

#### FR7: Domain Logic (Pure Functions)
- **Description**: Implement pure domain functions with no UI or DB dependencies:
  - `canUnlock(trick, prereqs, userUnlocks)` — returns true if all prereqs satisfied
  - `buildTrickGraph(tricks, prereqs)` — returns adjacency list
  - `suggestNextTricks(tricks, prereqs, userUnlocks)` — returns unlockable-but-not-yet-unlocked tricks
  - `calculateCategoryProgress(tricks, userUnlocks)` — returns percentage per category
- **Input**: Plain TypeScript objects (not Supabase rows)
- **Output**: Deterministic results
- **Validation**: 100% branch coverage; mutation score >80%

---

### Non-Functional Requirements

#### Performance
- `npx expo start` to first screen: <10 seconds (dev mode)
- Supabase migration: <5 seconds
- Domain logic functions: <1ms per call

#### Security
- Supabase URL and anon key in `.env` (not committed)
- RLS enabled on every table
- Auth tokens stored via Expo SecureStore

#### Reliability
- Auth session auto-refresh before expiry
- Graceful handling of Supabase connection failures

---

## Acceptance Criteria

### AC1: Expo App Boots
**Given** the project is freshly cloned and dependencies installed
**When** I run `npx expo start`
**Then** the app launches with 3 bottom tabs (Tree, Feed, Profile) showing placeholder content

**Test Method**: Manual + CI smoke test via `npx expo export --platform web`

### AC2: Database Schema Applies Cleanly
**Given** a fresh Supabase project (local via `supabase start`)
**When** I run `supabase db reset`
**Then** all 9 tables are created with correct columns, foreign keys, and constraints; RLS is enabled on all tables

**Test Method**: Automated migration test

### AC3: Seed Data Loads
**Given** schema has been applied
**When** I run the seed SQL
**Then** 1 sport, 18 tricks, and prerequisite edges are inserted; no constraint violations; the prerequisite graph is a valid DAG

**Test Method**: Automated seed verification + DAG validation query

### AC4: RLS Blocks Unauthorized Access
**Given** RLS policies are applied
**When** an unauthenticated user tries to insert into `trick_attempts`
**Then** the request is denied

**Given** an authenticated user tries to delete another user's attempt
**Then** the request is denied

**Test Method**: Automated Supabase RLS tests

### AC5: Sign Up → Sign In → Sign Out Works
**Given** the app is running
**When** a user signs up with email/password
**Then** a profile row is created, the user is redirected to the main tabs

**Given** a signed-in user
**When** they sign out and relaunch the app
**Then** they see the sign-in screen

**Given** a user who previously signed in
**When** the app restarts without signing out
**Then** the session is restored and user sees the main tabs

**Test Method**: Integration test with Supabase local

### AC6: Domain Logic Is Correct
**Given** a trick with prerequisites [A, B]
**When** `canUnlock` is called with userUnlocks containing {A, B}
**Then** it returns true

**Given** userUnlocks containing only {A}
**When** `canUnlock` is called
**Then** it returns false

**Given** a set of tricks and unlocks
**When** `suggestNextTricks` is called
**Then** it returns only tricks where all prereqs are met but the trick itself is not yet unlocked

**Test Method**: Unit tests with 100% branch coverage

### AC7: TypeScript Strict Mode Passes
**Given** the full codebase
**When** `npx tsc --noEmit` is run
**Then** zero errors

**Test Method**: CI type check

---

## Technical Details

### Affected Components
- **Project root**: Expo config, tsconfig, package.json
- **`src/app/`**: Expo Router layout and placeholder screens
- **`src/lib/`**: Supabase client, types, errors
- **`src/features/auth/`**: Auth screens, hooks, Supabase trigger
- **`src/features/tricks/`**: Domain logic (pure functions)
- **`supabase/`**: Migrations, seed, config

### Dependencies
- **External**: `expo`, `expo-router`, `@supabase/supabase-js`, `expo-secure-store`, `@tanstack/react-query`
- **Dev**: `typescript`, `jest`, `@testing-library/react-native`, `supabase` CLI

### Data Model Changes
```sql
-- Core tables (see FR2 for full schema)
CREATE TABLE sports (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), name text NOT NULL UNIQUE, slug text NOT NULL UNIQUE);
CREATE TABLE tricks (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), sport_id uuid REFERENCES sports(id), name text NOT NULL, slug text NOT NULL, category text NOT NULL, difficulty int NOT NULL CHECK (difficulty BETWEEN 1 AND 3), description text);
CREATE TABLE trick_prereqs (trick_id uuid REFERENCES tricks(id), prereq_id uuid REFERENCES tricks(id), PRIMARY KEY (trick_id, prereq_id), CHECK (trick_id != prereq_id));
CREATE TABLE profiles (id uuid PRIMARY KEY REFERENCES auth.users(id), username text UNIQUE NOT NULL, avatar_url text, created_at timestamptz DEFAULT now());
CREATE TABLE trick_attempts (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES profiles(id), trick_id uuid REFERENCES tricks(id), video_url text NOT NULL, landed boolean NOT NULL DEFAULT false, notes text, created_at timestamptz DEFAULT now());
CREATE TABLE user_trick_unlocks (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES profiles(id), trick_id uuid REFERENCES tricks(id), unlocked_at timestamptz DEFAULT now(), attempt_id uuid REFERENCES trick_attempts(id), UNIQUE(user_id, trick_id));
CREATE TABLE follows (follower_id uuid REFERENCES profiles(id), following_id uuid REFERENCES profiles(id), created_at timestamptz DEFAULT now(), PRIMARY KEY (follower_id, following_id));
CREATE TABLE comments (id uuid PRIMARY KEY DEFAULT gen_random_uuid(), user_id uuid REFERENCES profiles(id), attempt_id uuid REFERENCES trick_attempts(id), body text NOT NULL, created_at timestamptz DEFAULT now());
CREATE TABLE likes (user_id uuid REFERENCES profiles(id), attempt_id uuid REFERENCES trick_attempts(id), created_at timestamptz DEFAULT now(), PRIMARY KEY (user_id, attempt_id));
INSERT INTO storage.buckets (id, name, public) VALUES ('attempt-videos', 'attempt-videos', false);
```

---

## Negative Requirements (What NOT to do)

1. **DO NOT** build any skill tree UI beyond placeholder — that is FEAT-002
2. **DO NOT** implement video upload — that is FEAT-002
3. **DO NOT** build social features — that is FEAT-003
4. **DO NOT** hardcode Supabase URL/keys in source code
5. **DO NOT** use Supabase Management API — use migrations only
6. **DO NOT** create circular prerequisites in seed data

---

## Edge Cases

| Scenario | Expected Behavior |
|----------|-------------------|
| Duplicate username on sign up | Return actionable error "Username taken" |
| Empty trick graph (no seed data) | App boots with empty skill tree placeholder |
| Supabase unreachable | Show "Connection error, tap to retry" |
| Trick with no prerequisites | `canUnlock` returns true (always unlockable) |
| Self-referencing prerequisite | Schema constraint prevents (`trick_id != prereq_id`) |
| User signs up twice with same email | Supabase returns existing user error |

---

## Out of Scope

- Video upload UI and storage (FEAT-002)
- Skill tree visualization (FEAT-002)
- Social feed, follows, likes, comments UI (FEAT-003)
- Push notifications
- Onboarding tutorial
- Password reset flow (can be added later)

---

## Task Breakdown

1. [ ] Initialize Expo project with TypeScript + Expo Router
2. [ ] Set up directory structure per CLAUDE.md
3. [ ] Configure ESLint + Prettier
4. [ ] Create Supabase project config (`supabase/config.toml`)
5. [ ] Write SQL migration for all 9 tables + constraints
6. [ ] Write RLS policies for all tables
7. [ ] Create database trigger: auto-create profile on auth.user creation
8. [ ] Write trampoline seed data (18 tricks, prerequisite DAG) and add DAG validation query/script
9. [ ] Set up Supabase client singleton with Expo SecureStore
10. [ ] Generate TypeScript types from schema
11. [ ] Implement domain logic pure functions + unit tests (TDD)
12. [ ] Build auth screens (sign up, sign in) + `useCurrentUser` hook
13. [ ] Create tab navigation shell with placeholder screens
14. [ ] Add `.env.example` with required variables documented
15. [ ] Verify full integration: boot → sign up → see tabs → sign out

---

## Open Questions

1. Should we use Expo Router v4 (file-based) or React Navigation directly?
   - Answer: Expo Router (file-based routing is standard for new Expo projects)

2. Should profiles use `auth.users.id` as PK or generate a separate ID?
   - Answer: Use `auth.users.id` as PK — simpler, one-to-one relationship

3. What trampoline tricks to include in seed data?
   - Answer: Standard progression — tuck jump → front tuck → front pike → front layout → front full; same pattern for back; twist variants; combos at top

---

## Approval

| Role | Name | Date | Status |
|------|------|------|--------|
| Product Owner | | | Pending |
| Tech Lead | | | Pending |
| Security | | | Pending |
