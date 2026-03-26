# TrampoTree - Project Constitution

TrampoTree is a **progression-first social platform for action sports**, starting with trampoline. Users unlock tricks by uploading video proof of execution, following a structured skill tree. The MVP targets trampoline only, with a data model that supports multi-sport expansion without code changes.

## Product Pillars

1. **Progression-First**: The app is built around a skill tree, not a content feed
2. **Video as Proof**: Users unlock skills by uploading clips of themselves landing tricks
3. **Structured Growth**: Tricks exist in a branching prerequisite graph from beginner to advanced
4. **Multi-Sport by Design**: Fully data-driven — new sports require only database inserts
5. **Coaching-Ready**: Architecture anticipates AI form analysis and human coaching marketplace (post-MVP)

## Stack & Versions

| Layer | Technology | Notes |
|-------|-----------|-------|
| **Frontend** | React Native + Expo (SDK 52+) | iOS + Android from single codebase |
| **Language** | TypeScript (strict mode) | No `any` without justification |
| **Navigation** | Expo Router | File-based routing with stack + bottom tabs |
| **Data Fetching** | TanStack Query (React Query) v5 | Cache, retry, optimistic updates |
| **Backend** | Supabase | Auth, Postgres, Storage, RLS |
| **Runtime** | Node.js 18+ | Build tooling |

## MVP Non-Goals

- No AI coaching
- No payments or marketplace
- No real-time 3D rendering
- No multi-sport UI (backend supports it, UI shows trampoline only)
- No peer verification system
- No leaderboards

## Directory Structure

```
project-root/
├── CLAUDE.md                    # This file - project constitution
├── AGENTS.md                    # Codex overnight task list
├── STATUS.md                    # Handoff state between agents
├── .claude/
│   ├── settings.json            # Hooks and local configuration
│   ├── agents/                  # Claude subagent definitions
│   ├── commands/                # Claude slash commands
│   └── specs/                   # Feature specifications
├── scripts/                     # Pipeline scripts
├── app.json                     # Expo config
├── tsconfig.json
├── package.json
└── src/
    ├── app/                     # Expo Router screens (file-based routing)
    │   ├── (auth)/              # Auth screens (sign-in, sign-up)
    │   ├── (tabs)/              # Main tab screens
    │   │   ├── tree.tsx         # Skill tree view
    │   │   ├── feed.tsx         # Social feed
    │   │   └── profile.tsx      # User profile + progress
    │   └── _layout.tsx          # Root layout
    ├── features/                # Feature modules
    │   ├── auth/                # Auth logic, hooks, components
    │   ├── tricks/              # Skill tree, trick data, domain logic
    │   ├── attempts/            # Video upload, attempt tracking
    │   ├── social/              # Follow, feed, likes, comments
    │   └── profile/             # User profile, progress stats
    ├── lib/                     # Shared infrastructure
    │   ├── supabase.ts          # Supabase client singleton
    │   ├── types.ts             # Generated DB types (supabase gen types)
    │   └── errors.ts            # Typed error definitions
    └── components/              # Shared UI components
```

## Database Schema (Supabase)

### Core Tables

| Table | Purpose |
|-------|---------|
| `sports` | Sport definitions (trampoline, future: snowboard, diving) |
| `tricks` | Trick nodes in the skill graph |
| `trick_prereqs` | Directed edges: which tricks must be unlocked first |
| `profiles` | Public user profiles (extends Supabase auth.users) |
| `trick_attempts` | Video uploads linked to user + trick |
| `user_trick_unlocks` | Record of which tricks a user has unlocked |
| `follows` | User follow relationships |
| `comments` | Comments on trick attempts |
| `likes` | Likes on trick attempts |

### Key Constraints

- All tricks reference `sport_id` (multi-sport ready)
- RLS policies on every table (users see own data + public data)
- `trick_prereqs` enforces a DAG (no cycles)
- `user_trick_unlocks` has unique constraint on `(user_id, trick_id)`
- Video files stored in Supabase Storage bucket `attempt-videos`

## Domain Logic

Pure functions with **no UI or DB dependencies** — testable in isolation:

```typescript
canUnlock(trick: Trick, prereqs: TrickPrereq[], userUnlocks: Set<string>): boolean
// Returns true if all prerequisites for the trick are in userUnlocks

calculateCategoryProgress(tricks: Trick[], userUnlocks: Set<string>): CategoryProgress[]
// Returns progress percentage per category (front, back, twist, etc.)

suggestNextTricks(tricks: Trick[], prereqs: TrickPrereq[], userUnlocks: Set<string>): Trick[]
// Returns tricks whose prerequisites are all met but not yet unlocked

buildTrickGraph(tricks: Trick[], prereqs: TrickPrereq[]): TrickGraph
// Builds adjacency list representation of the skill tree
```

## Naming Conventions

- **Files**: kebab-case (`trick-card.tsx`, `use-auth.ts`)
- **Components**: PascalCase (`TrickCard`, `SkillTreeView`)
- **Functions/Hooks**: camelCase (`canUnlock`, `useCurrentUser`)
- **Constants**: SCREAMING_SNAKE_CASE (`MAX_VIDEO_SIZE_MB`, `TRAMPOLINE_SPORT_ID`)
- **Types/Interfaces**: PascalCase (`Trick`, `TrickAttempt`, `UserProfile`)
- **Supabase tables**: snake_case (`trick_attempts`, `user_trick_unlocks`)
- **Test files**: Co-located (`domain-logic.test.ts` next to `domain-logic.ts`)

## Architectural Rules

1. **Three-layer separation**: Presentation (UI) → Domain (pure logic) → Data (Supabase)
2. **No business logic in components**: Components call hooks; hooks call domain functions
3. **Feature-based modules**: Each feature owns its components, hooks, types, and API calls
4. **Shared lib is infrastructure only**: Supabase client, types, errors — no feature logic
5. **TanStack Query for all server state**: No manual `useEffect` + `useState` for data fetching
6. **Supabase client is a singleton**: One instance created in `lib/supabase.ts`

## Error Handling

- Use typed errors with error codes (`AuthError`, `UploadError`, `UnlockError`)
- All Supabase calls must check `.error` before using `.data`
- User-facing errors must be actionable ("Video too large — max 100MB" not "Upload failed")
- Network errors: show retry option, not generic error

## Performance Constraints

- Skill tree screen load: <1s on 4G connection
- Video upload: show progress indicator, support background upload
- Feed pagination: 20 items per page, infinite scroll
- Image/video thumbnails: use a play-button placeholder over a static poster frame for MVP; no server-side thumbnail generation

## Security Requirements

- RLS policies on every Supabase table
- Validate video MIME type before upload (mp4, mov only)
- Video size limit: 100MB
- Rate limit: max 10 uploads per hour per user (Supabase edge function)
- No direct storage URL exposure — use signed URLs with expiry

## Testing Requirements

1. **All features require tests before implementation** (TDD)
2. **Minimum coverage**: 80% line coverage
3. **Domain logic**: 100% branch coverage, 80%+ mutation score
4. **Test stack**: Jest + React Native Testing Library
5. **Test location**: Co-located with source (`*.test.ts`, `*.test.tsx`)
6. **Supabase in tests**: Use Supabase local dev (Docker) for integration tests

## Forbidden Patterns

- **DO NOT** commit secrets, API keys, or `.env` files
- **DO NOT** use `any` type without a `// justified: reason` comment
- **DO NOT** skip tests with `.skip()` in committed code
- **DO NOT** put business logic in React components
- **DO NOT** use `--force` flags without explicit approval
- **DO NOT** introduce circular dependencies between feature modules
- **DO NOT** add dependencies without security review
- **DO NOT** store video files in git

---

## Dual-Agent Pipeline

### Architecture

```
EVENING: Write specs, update AGENTS.md with task list
    ↓
OVERNIGHT: Codex loop (./scripts/overnight-codex.sh)
    ↓
MORNING: Claude Code review session (/review)
```

### Agent Roles
- **Codex (Overnight)**: Sustained spec-following, mechanical quality gates
- **Claude (Morning)**: Architecture review, judgment gates, complex reasoning
- **Local Qwen Models**: 70-80% of token volume for routine work

### Quality Gates

**Mechanical Gates (Codex Enforces Overnight)**
- Tests pass
- Linter clean (`eslint` + `prettier`)
- TypeScript strict mode passes
- Coverage thresholds met
- No secrets in code

**Judgment Gates (Claude Enforces Morning)**
- Architectural coherence (3-layer separation maintained)
- No spec drift
- No accumulated technical debt
- Domain logic remains pure (no side effects)
- RLS policies cover all tables
- Simplification opportunities addressed

### Model Routing

| Task Type | Model | Notes |
|-----------|-------|-------|
| Architecture decisions | Claude Opus 4.6 | Complex reasoning |
| Code review subagents | Claude Sonnet 4.6 | Parallel review |
| Feature implementation (overnight) | GPT-5.4-Codex | Sustained coherence |
| Routine implementation | Qwen 3.5 27B (local) | 70-80% of volume |
| Autocomplete | Qwen 2.5 Coder 32B (local) | Fast completions |

### Overnight Codex Configuration

- **Script**: `./scripts/overnight-codex.sh`
- **Max tasks per night**: 10
- **Timeout per task**: 60 minutes
- **Commit on**: Each passing task
- **Update**: STATUS.md after each task
- **Circuit breaker**: Stop after 3 consecutive failures
