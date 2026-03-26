# Feature Specification: Skill Tree Display & Trick Unlock Flow

## Overview

**Feature ID**: FEAT-002
**Priority**: P0
**Status**: Draft
**Depends On**: FEAT-001 (Project Bootstrap & Data Layer)

### Problem Statement
Users need to see their progression through the trampoline skill tree, upload video proof of landing tricks, and have tricks unlock when prerequisites are met. This is the core product loop — without it, TrampoTree is just an empty shell.

### User Story
As a trampoline athlete, I want to see all available tricks organized by difficulty and category, upload videos of tricks I've landed, and have new tricks unlock as I progress, so that I have a visual roadmap of my skill development.

---

## Requirements

### Functional Requirements

#### FR1: Skill Tree Screen
- **Description**: Display all tricks for the trampoline sport, grouped by category (Front, Back, Twist, Combo) and sorted by difficulty within each category
- **Input**: Authenticated user's ID, sport = trampoline
- **Output**: Scrollable screen showing trick cards with:
  - Trick name
  - Difficulty indicator (1-3 stars or similar)
  - 3-state lock model:
    - Locked: prerequisites not met, dimmed
    - Unlockable: prerequisites met but not yet unlocked, highlighted border
    - Unlocked: already completed, full color
  - Category grouping headers
- **Validation**: Locked tricks are visually dimmed/locked; unlockable tricks are highlighted as ready; unlocked tricks are full color

#### FR2: Trick Detail Screen
- **Description**: Tapping a trick card opens a detail screen showing:
  - Trick name, category, difficulty, description
  - Prerequisites listed (with their lock/unlock status)
  - "Upload Attempt" button (enabled only if trick is unlockable or already unlocked)
  - Locked tricks show a disabled Upload button with tooltip listing missing prereqs
  - List of user's previous attempts for this trick (if any)
- **Input**: Trick ID
- **Output**: Detail view with prerequisite status and attempt history

#### FR3: Video Upload & Attempt Creation
- **Description**: User can upload a video from their device library and attach it to a specific trick:
  - Pick video from device (Expo ImagePicker with video mode)
  - Upload to Supabase Storage bucket `attempt-videos`
  - Create `trick_attempts` record with video URL, trick ID, user ID
  - Show upload progress indicator
- **Notes**:
  - Accepted upload formats for MVP are `mp4` and `mov` only
  - Supabase `upload()` doesn't expose native progress, so progress UI will require `tus-js-client`, XHR, or equivalent client-side upload plumbing
  - Video thumbnails use a play-button placeholder over a static poster frame; no server-side thumbnail generation in MVP
- **Input**: Video file (mp4/mov, max 100MB), trick ID
- **Output**: Attempt record in database, video in storage
- **Validation**: Reject files >100MB or non-video MIME types before upload

#### FR4: Mark Attempt as Landed
- **Description**: After uploading (or on a previous attempt), user can toggle "Landed" status:
  - Sets `landed = true` on the attempt record
  - Triggers unlock check (FR5)
- **Input**: Attempt ID
- **Output**: Updated attempt record; potential unlock

#### FR5: Unlock Logic Execution
- **Description**: When an attempt is marked as landed:
  1. Fetch the trick's prerequisites
  2. Check if all prerequisites are in `user_trick_unlocks`
  3. If yes, create a `user_trick_unlocks` record linking to this attempt
  4. Update the skill tree UI to reflect the new unlock
  5. Show a celebratory unlock confirmation toast
- **Business Rule**: Unlocks are permanent once recorded, even if the user later toggles `landed` off on the triggering attempt
- **Input**: Attempt ID, trick ID, user ID
- **Output**: Unlock record if prerequisites met; UI update
- **Validation**: Duplicate unlock attempts are idempotent (unique constraint)

#### FR6: Progress Summary
- **Description**: Show progress stats on the skill tree screen or profile:
  - Total tricks unlocked / total tricks
  - Progress per category (e.g., "Front: 3/5")
  - Next suggested tricks (unlockable but not yet unlocked)
- **Input**: User's unlock records
- **Output**: Progress breakdown using domain logic from FEAT-001

---

### Non-Functional Requirements

#### Performance
- Skill tree screen load: <1s on 4G (tricks + unlock status)
- Video upload: show progress bar, complete within 30s for 50MB on WiFi
- Unlock check: <200ms (single DB round-trip)

#### Security
- Video uploads authenticated via Supabase Storage RLS
- Signed URLs for video playback (1-hour expiry)
- Validate video MIME type server-side (Supabase edge function or storage policy)
- Rate limit: max 10 uploads per hour per user

#### Reliability
- Failed uploads: retain local state, allow retry
- Offline: show cached trick list (TanStack Query cache)
- Unlock check failure: show error, do not mark as unlocked

---

## Acceptance Criteria

### AC1: Skill Tree Displays All Tricks
**Given** an authenticated user with the trampoline seed data loaded
**When** they navigate to the Tree tab
**Then** they see all 15-20 tricks grouped by category with difficulty indicators; beginner tricks with no prerequisites show as unlockable

**Test Method**: Integration test with seed data

### AC2: Locked vs Unlocked Visual State
**Given** a user who has unlocked "Front Tuck"
**When** they view the skill tree
**Then** "Front Tuck" appears as unlocked (highlighted); "Front Pike" (which requires Front Tuck) appears as unlockable; "Front Full" (which requires Front Pike) appears as locked

**Test Method**: Component test with mocked unlock data

### AC3: Trick Detail Shows Prerequisites
**Given** "Front Layout" requires "Front Pike"
**When** the user opens "Front Layout" detail
**Then** they see "Front Pike" listed as a prerequisite with its current unlock status

**Test Method**: Component test

### AC4: Video Upload Succeeds
**Given** an authenticated user on a trick detail screen
**When** they tap "Upload Attempt", select a 20MB mp4 video
**Then** they see a progress bar; the video uploads to Supabase Storage; an attempt record is created in the database

**Test Method**: Integration test with Supabase local

### AC5: Video Upload Rejected for Invalid File
**Given** a user selects a file >100MB or a non-video file
**When** they try to upload
**Then** they see an actionable error message ("Video must be under 100MB" or "Only video files accepted") and no upload occurs

**Test Method**: Unit test for validation + component test

### AC6: Landing a Trick Triggers Unlock
**Given** a user has unlocked all prerequisites for "Back Pike"
**When** they upload a video for "Back Pike" and mark it as "Landed"
**Then** a `user_trick_unlocks` record is created; the skill tree updates to show "Back Pike" as unlocked; a confirmation appears

**Test Method**: Integration test with unlock flow

### AC7: Prerequisites Not Met — No Unlock
**Given** a user has NOT unlocked "Back Tuck" (prerequisite for "Back Pike")
**When** they upload a video for "Back Pike" and mark it as "Landed"
**Then** the attempt is saved but no unlock occurs; the UI explains "Unlock Back Tuck first"

**Test Method**: Integration test

### AC8: Duplicate Unlock Is Idempotent
**Given** a user has already unlocked "Front Tuck"
**When** they land another attempt on "Front Tuck"
**Then** the attempt is saved but no duplicate unlock record is created; no error shown

**Test Method**: Integration test

### AC9: Progress Stats Are Accurate
**Given** a user has unlocked 3 of 5 Front tricks and 1 of 4 Back tricks
**When** they view the progress summary
**Then** they see "Front: 3/5 (60%)", "Back: 1/4 (25%)", total "4/20 (20%)"

**Test Method**: Unit test on domain logic + component test

### AC10: Video Playback Works
**Given** a user has uploaded an attempt video
**When** they view the attempt in the trick detail screen
**Then** the video plays using a signed URL

**Test Method**: Manual verification + integration test for URL generation

---

## Technical Details

### Affected Components
- **`src/app/(tabs)/tree.tsx`**: Skill tree screen (replace placeholder)
- **`src/app/trick/[id].tsx`**: Trick detail screen (new)
- **`src/features/tricks/`**: Trick list hook, trick detail hook, components
- **`src/features/attempts/`**: Upload hook, attempt list, video player
- **`src/features/tricks/domain-logic.ts`**: Already built in FEAT-001 (consumed here)
- **`src/components/`**: TrickCard, ProgressBar, VideoPlayer shared components

### Dependencies
- **Internal**: FEAT-001 (schema, auth, domain logic, Supabase client)
- **External**: `expo-image-picker` (video selection), `expo-av` or `expo-video` (playback), `@supabase/storage-js` (upload)

### API Calls (Supabase)
```
-- Fetch tricks for skill tree
SELECT t.*, (SELECT count(*) FROM trick_prereqs WHERE trick_id = t.id) as prereq_count
FROM tricks t WHERE t.sport_id = :trampolineId ORDER BY t.difficulty, t.category;

-- Fetch user unlocks
SELECT trick_id FROM user_trick_unlocks WHERE user_id = :userId;

-- Fetch trick detail with prereqs
SELECT t.*, array_agg(tp.prereq_id) as prereq_ids FROM tricks t
LEFT JOIN trick_prereqs tp ON tp.trick_id = t.id WHERE t.id = :trickId GROUP BY t.id;

-- Fetch attempts for a trick
SELECT * FROM trick_attempts WHERE user_id = :userId AND trick_id = :trickId ORDER BY created_at DESC;

-- Create attempt
INSERT INTO trick_attempts (user_id, trick_id, video_url, landed) VALUES (:userId, :trickId, :videoUrl, :landed);

-- Mark landed
UPDATE trick_attempts SET landed = true WHERE id = :attemptId AND user_id = :userId;

-- Create unlock
INSERT INTO user_trick_unlocks (user_id, trick_id, attempt_id) VALUES (:userId, :trickId, :attemptId) ON CONFLICT DO NOTHING;
```

---

## Negative Requirements (What NOT to do)

1. **DO NOT** build a force-directed graph or complex visualization — use grouped list/grid for MVP
2. **DO NOT** implement video recording (camera) — only device library selection
3. **DO NOT** build video trimming or editing
4. **DO NOT** implement peer verification — user self-reports "landed"
5. **DO NOT** allow uploading without selecting a specific trick
6. **DO NOT** auto-play videos in the skill tree list (only in detail view)

---

## Edge Cases

| Scenario | Expected Behavior |
|----------|-------------------|
| Trick with no prerequisites | Always unlockable — show "Upload to unlock" |
| User has no unlocks yet | All prerequisite-free tricks show as unlockable; others locked |
| Upload interrupted (network loss) | Retain local state, show retry button |
| Video file is corrupt | Supabase Storage may accept it; playback error handled gracefully |
| Two attempts on same trick, one landed | Unlock triggers on the landed one only |
| Trick already unlocked, new attempt uploaded | Attempt saved normally, no duplicate unlock |
| All tricks unlocked | Show completion celebration, suggest practice mode |

---

## Out of Scope

- Complex graph visualization (force-directed, 3D tree)
- Video recording from camera
- Video trimming/editing
- AI form analysis
- Peer verification
- Social sharing of unlocks
- Animations for unlock transitions (keep simple for MVP)

---

## Task Breakdown

1. [ ] Create `TrickCard` component (name, difficulty, lock/unlock state)
2. [ ] Build skill tree screen with category-grouped trick list
3. [ ] Add TanStack Query hook for fetching tricks + user unlocks
4. [ ] Create trick detail screen with prerequisite display
5. [ ] Add TanStack Query hook for trick detail + attempt history
6. [ ] Implement video picker integration (expo-image-picker)
7. [ ] Implement video upload to Supabase Storage with progress
8. [ ] Create attempt record on successful upload
9. [ ] Implement "Mark as Landed" toggle on attempts
10. [ ] Wire unlock check: landed → prerequisites met → create unlock record
11. [ ] Add unlock confirmation UI (toast or simple modal)
12. [ ] Build progress summary component (per-category, total)
13. [ ] Add video playback in trick detail (signed URLs)
14. [ ] Write integration tests for full upload → land → unlock flow
15. [ ] Write component tests for skill tree and trick detail screens

---

## Open Questions

1. Should the skill tree be a flat grouped list or a grid?
   - Answer: Start with grouped list (simpler); can enhance to grid later

2. Should we show other users' attempts on a trick detail page?
   - Answer: No for FEAT-002 — only the user's own attempts. Community viewing is FEAT-003+

3. Should marking "landed" be reversible?
   - Answer: Yes — user can toggle landed off. If an unlock was created, it remains (unlocks are permanent).
