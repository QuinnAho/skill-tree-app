# Feature Specification: Social Feed & Interactions

## Overview

**Feature ID**: FEAT-003
**Priority**: P1
**Status**: Draft
**Depends On**: FEAT-001 (Data Layer), FEAT-002 (Attempts exist to interact with)

### Problem Statement
Users want to see what other athletes are working on, celebrate each other's progress, and build a community around skill development. Without a social layer, TrampoTree is a solo tool — the social feed transforms it into a platform.

### User Story
As a trampoline athlete, I want to follow other athletes, see their recent trick attempts in a feed, and interact with likes and comments, so that I feel part of a community and stay motivated.

---

## Requirements

### Functional Requirements

#### FR1: Follow / Unfollow Users
- **Description**: Authenticated users can follow and unfollow other users:
  - Follow button on user profile pages
  - Unfollow button (toggle) on already-followed users
  - Follow count visible on profiles (followers / following)
- **Input**: Current user ID, target user ID
- **Output**: Row in `follows` table; updated counts
- **Validation**: Cannot follow yourself; duplicate follows are idempotent

#### FR2: User Search / Discovery
- **Description**: Basic user discovery to find people to follow:
  - Search bar at top of Feed tab
  - Search by username (prefix match)
  - Show search results with username, avatar, follow status
- **Input**: Search query string (min 2 characters)
- **Output**: List of matching profiles with follow state
- **Validation**: Debounce search input (300ms); limit results to 20

#### FR3: Social Feed
- **Description**: Feed tab shows recent trick attempts from followed users:
  - Ordered by `created_at` DESC
  - Each feed item shows: username, avatar, trick name, video thumbnail, landed status, timestamp
  - Video thumbnails use a play-button placeholder over a static poster frame; no server-side thumbnail generation in MVP
  - Paginated (20 items per page, infinite scroll)
  - Pull-to-refresh
- **Input**: Current user's follow list
- **Output**: Paginated list of attempts from followed users
- **Validation**: Empty state when following nobody ("Find athletes to follow")

#### FR4: Like Attempts
- **Description**: Users can like/unlike trick attempts in the feed or detail view:
  - Tap heart icon to like
  - Tap again to unlike
  - Show like count on each attempt
  - Optimistic UI update is instant, with mutation calls debounced by 500ms and revert on failure
- **Input**: User ID, attempt ID
- **Output**: Row in `likes` table; updated count
- **Validation**: One like per user per attempt (primary key constraint)

#### FR5: Comment on Attempts
- **Description**: Users can leave comments on trick attempts:
  - Text input at bottom of attempt detail or feed item expansion
  - Show existing comments (newest first, paginated)
  - Author can delete their own comments
- **Input**: User ID, attempt ID, comment body (1-500 characters)
- **Output**: Row in `comments` table
- **Validation**: Non-empty body; max 500 characters; React Native `Text` auto-escapes on render and body length is validated server-side via RLS or check constraint

#### FR6: User Profile Page
- **Description**: Tapping a username anywhere navigates to their profile:
  - Username, avatar, join date
  - Follower / following counts
  - Follow/unfollow button (hidden when viewing your own profile)
  - Grid of their latest 9 attempts (3x3 grid) with a "See all" affordance for the full list
  - Their unlock progress summary (total unlocks / total tricks)
- **Notes**:
  - Profile tab reuses `profile/[id].tsx` with `id = currentUser`
- **Input**: Profile user ID
- **Output**: Profile screen with public data

---

### Non-Functional Requirements

#### Performance
- Feed load: <1s for first page on 4G
- Like toggle: <100ms perceived (optimistic update)
- Search results: <500ms after debounce

#### Security
- RLS ensures users can only create/delete their own follows, likes, comments
- Comment body rendered through React Native `Text`, which auto-escapes on render; server-side validation enforces length bounds before storage
- Profile data is public read (username, avatar, stats)
- Private data (email) never exposed via API

#### Reliability
- Optimistic updates revert gracefully on failure
- Feed shows cached data when offline
- Failed follow/like retries automatically via TanStack Query

---

## Acceptance Criteria

### AC1: Follow a User
**Given** user A is viewing user B's profile
**When** user A taps "Follow"
**Then** a follow record is created; the button changes to "Following"; user B's follower count increments by 1

**Test Method**: Integration test

### AC2: Unfollow a User
**Given** user A follows user B
**When** user A taps "Following" (unfollow toggle)
**Then** the follow record is deleted; button reverts to "Follow"; follower count decrements

**Test Method**: Integration test

### AC3: Cannot Follow Yourself
**Given** user A is viewing their own profile
**When** they look for a Follow button
**Then** no Follow button is shown

**Test Method**: Component test

### AC4: Feed Shows Followed Users' Attempts
**Given** user A follows user B and user C; user B has 3 attempts, user C has 2
**When** user A opens the Feed tab
**Then** they see 5 attempt items ordered by most recent first

**Test Method**: Integration test with seed data

### AC5: Feed Empty State
**Given** user A follows nobody
**When** they open the Feed tab
**Then** they see an empty state message with a prompt to find athletes to follow

**Test Method**: Component test

### AC6: Feed Pagination
**Given** user A's feed has 50 items
**When** they scroll to the bottom of the first page (20 items)
**Then** the next 20 items load automatically

**Test Method**: Integration test

### AC7: Like an Attempt
**Given** user A sees an attempt in the feed
**When** they tap the heart icon
**Then** the icon fills/animates immediately (optimistic); like count increments; a like record is created in the database

**Test Method**: Component test (optimistic) + integration test (persistence)

### AC8: Unlike an Attempt
**Given** user A has liked an attempt
**When** they tap the filled heart icon
**Then** the icon unfills immediately; like count decrements; the like record is deleted

**Test Method**: Component test + integration test

### AC9: Comment on an Attempt
**Given** user A is viewing an attempt
**When** they type "Nice landing!" and submit
**Then** the comment appears in the comment list; comment count increments

**Test Method**: Integration test

### AC10: Delete Own Comment
**Given** user A wrote a comment on an attempt
**When** they long-press and tap "Delete"
**Then** the comment is removed; comment count decrements

**Test Method**: Integration test

### AC11: Cannot Delete Others' Comments
**Given** user B wrote a comment
**When** user A tries to delete it
**Then** the delete option is not shown (UI); RLS blocks the request (API)

**Test Method**: RLS policy test + component test

### AC12: Search Users by Username
**Given** users "alex_flips", "alexia_twists", "bob_bounce" exist
**When** user searches for "alex"
**Then** results show "alex_flips" and "alexia_twists" with follow status for each

**Test Method**: Integration test

### AC13: User Profile Shows Stats
**Given** user B has 10 unlocks out of 20 tricks, 5 followers, follows 3
**When** user A views user B's profile
**Then** they see "10/20 tricks unlocked", "5 followers", "3 following", and a grid of recent attempts

**Test Method**: Component test with mocked data

---

## Technical Details

### Affected Components
- **`src/app/(tabs)/feed.tsx`**: Social feed screen (replace placeholder)
- **`src/app/profile/[id].tsx`**: User profile screen (new)
- **`src/app/attempt/[id].tsx`**: Attempt detail with comments (new, or extend from FEAT-002)
- **`src/features/social/`**: Follow hooks, feed hook, like/comment hooks, components
- **`src/features/profile/`**: Profile hooks, profile components
- **`src/components/`**: FeedItem, CommentList, LikeButton, UserSearchBar, FollowButton

### Dependencies
- **Internal**: FEAT-001 (schema, auth), FEAT-002 (attempts, video playback)
- **External**: No new external dependencies beyond FEAT-001/002

### API Calls (Supabase)
```sql
-- Prefix-search index
CREATE INDEX profiles_username_prefix_idx ON profiles (username text_pattern_ops);

-- Follow
INSERT INTO follows (follower_id, following_id) VALUES (:me, :them) ON CONFLICT DO NOTHING;

-- Unfollow
DELETE FROM follows WHERE follower_id = :me AND following_id = :them;

-- Get followers/following counts
SELECT
  (SELECT count(*) FROM follows WHERE following_id = :userId) as followers,
  (SELECT count(*) FROM follows WHERE follower_id = :userId) as following;

-- Feed: attempts from followed users
SELECT a.*, p.username, p.avatar_url, t.name as trick_name, t.category,
  (SELECT count(*) FROM likes WHERE attempt_id = a.id) as like_count,
  (SELECT count(*) FROM comments WHERE attempt_id = a.id) as comment_count,
  EXISTS(SELECT 1 FROM likes WHERE attempt_id = a.id AND user_id = :me) as liked_by_me
FROM trick_attempts a
JOIN profiles p ON p.id = a.user_id
JOIN tricks t ON t.id = a.trick_id
WHERE a.user_id IN (SELECT following_id FROM follows WHERE follower_id = :me)
ORDER BY a.created_at DESC
LIMIT 20 OFFSET :offset;

-- Like
INSERT INTO likes (user_id, attempt_id) VALUES (:me, :attemptId) ON CONFLICT DO NOTHING;

-- Unlike
DELETE FROM likes WHERE user_id = :me AND attempt_id = :attemptId;

-- Add comment
INSERT INTO comments (user_id, attempt_id, body) VALUES (:me, :attemptId, :body) RETURNING *;

-- Delete comment
DELETE FROM comments WHERE id = :commentId AND user_id = :me;

-- Search users
SELECT id, username, avatar_url,
  EXISTS(SELECT 1 FROM follows WHERE follower_id = :me AND following_id = profiles.id) as is_followed
FROM profiles WHERE username ILIKE :query || '%' LIMIT 20;
```

**Scaling Note**: The correlated subqueries for counts are fine for MVP. If feed load becomes a bottleneck, consider denormalized count columns or precomputed aggregates later.

---

## Negative Requirements (What NOT to do)

1. **DO NOT** build real-time updates (live feed via websockets) — pull-to-refresh is sufficient for MVP
2. **DO NOT** implement push notifications for likes/comments/follows
3. **DO NOT** build direct messaging
4. **DO NOT** implement content moderation (post-MVP)
5. **DO NOT** add share-to-external-platform functionality
6. **DO NOT** build an algorithmic feed — chronological only

---

## Edge Cases

| Scenario | Expected Behavior |
|----------|-------------------|
| Follow someone who blocks you (future) | Not applicable in MVP — no blocking feature |
| Like attempt that gets deleted | Like silently removed; feed refreshes |
| Comment on deleted attempt | Error toast "This attempt no longer exists" |
| Very long username in search | Truncate display with ellipsis |
| User with no attempts on profile | Show empty state "No attempts yet" |
| User with 0 followers/following | Show "0 followers · 0 following" (not hidden) |
| Rapid like/unlike toggling | Debounce API calls; optimistic UI handles intermediate states |
| Feed with mixed landed/not-landed | Show both; landed attempts get a checkmark badge |

---

## Out of Scope

- Real-time feed updates (websockets/subscriptions)
- Push notifications
- Direct messaging
- Content moderation / reporting
- Algorithmic feed ranking
- Sharing to external platforms
- Blocking users
- Activity notifications (likes, comments, follows)

---

## Task Breakdown

1. [ ] Create `FollowButton` component with toggle behavior
2. [ ] Implement follow/unfollow hooks with TanStack Query mutations
3. [ ] Build user profile screen (stats, attempt grid, follow button)
4. [ ] Create `UserSearchBar` component with debounced search
5. [ ] Implement user search hook (prefix match query)
6. [ ] Build feed screen with `FeedItem` component
7. [ ] Implement feed query hook (paginated, infinite scroll)
8. [ ] Add pull-to-refresh to feed
9. [ ] Create `LikeButton` with optimistic updates
10. [ ] Implement like/unlike mutation hooks
11. [ ] Build comment list component
12. [ ] Implement comment creation + deletion hooks
13. [ ] Add empty states (no followers feed, no attempts profile)
14. [ ] Write integration tests for follow/unfollow flow
15. [ ] Write integration tests for feed pagination
16. [ ] Write integration tests for like/comment CRUD
17. [ ] Write component tests for FeedItem, LikeButton, FollowButton
18. [ ] Verify RLS: users cannot delete others' comments or likes

---

## Open Questions

1. Should the feed show attempts from ALL users (global feed) or only followed users?
   - Answer: Only followed users for MVP. A "Discover" tab with global feed can be added later.

2. Should comments support @mentions?
   - Answer: No — plain text only for MVP.

3. Should we show a notification badge on the Feed tab for new items?
   - Answer: No — pull-to-refresh is sufficient for MVP.
