const fs = require('fs');
const path = require('path');

const projectRoot = path.resolve(__dirname, '..', '..');
const supabaseDir = path.join(projectRoot, 'supabase');
const migrationsDir = path.join(supabaseDir, 'migrations');
const seedPath = path.join(supabaseDir, 'seed.sql');
const dagValidatorPath = path.join(projectRoot, 'scripts', 'validate-seed-dag.cjs');

function readFile(filePath) {
  return fs.readFileSync(filePath, 'utf8');
}

function getMigrationFiles() {
  return fs
    .readdirSync(migrationsDir)
    .filter((fileName) => fileName.endsWith('.sql'))
    .sort();
}

describe('Supabase schema task', () => {
  test('defines the schema migration, seed, and DAG validator files', () => {
    expect(fs.existsSync(path.join(supabaseDir, 'config.toml'))).toBe(true);
    expect(fs.existsSync(migrationsDir)).toBe(true);
    expect(fs.existsSync(seedPath)).toBe(true);
    expect(fs.existsSync(dagValidatorPath)).toBe(true);
    expect(getMigrationFiles().length).toBeGreaterThan(0);
  });

  test('creates all required tables, constraints, RLS, and profile trigger', () => {
    const migrationFile = path.join(migrationsDir, getMigrationFiles()[0]);
    const sql = readFile(migrationFile);

    [
      'create table public.sports',
      'create table public.tricks',
      'create table public.trick_prereqs',
      'create table public.profiles',
      'create table public.trick_attempts',
      'create table public.user_trick_unlocks',
      'create table public.follows',
      'create table public.comments',
      'create table public.likes',
      'check (trick_id <> prereq_id)',
      "insert into storage.buckets (id, name, public)\nvalues ('attempt-videos', 'attempt-videos', false)",
      'alter table public.sports enable row level security',
      'alter table public.tricks enable row level security',
      'alter table public.trick_prereqs enable row level security',
      'alter table public.profiles enable row level security',
      'alter table public.trick_attempts enable row level security',
      'alter table public.user_trick_unlocks enable row level security',
      'alter table public.follows enable row level security',
      'alter table public.comments enable row level security',
      'alter table public.likes enable row level security',
      'create function public.handle_new_user()',
      'create trigger on_auth_user_created',
      "raw_user_meta_data ->> 'username'",
    ].forEach((fragment) => {
      expect(sql.toLowerCase()).toContain(fragment);
    });
  });

  test('defines policies for every table described in the spec', () => {
    const migrationFile = path.join(migrationsDir, getMigrationFiles()[0]);
    const sql = readFile(migrationFile).toLowerCase();

    [
      'policy "sports are readable by everyone"',
      'policy "tricks are readable by everyone"',
      'policy "trick prereqs are readable by everyone"',
      'policy "profiles are readable by everyone"',
      'policy "profile owners can update themselves"',
      'policy "attempts are readable by everyone"',
      'policy "attempt owners can insert"',
      'policy "attempt owners can update"',
      'policy "attempt owners can delete"',
      'policy "unlocks are readable by everyone"',
      'policy "unlock owners can insert"',
      'policy "follows are readable by everyone"',
      'policy "users can follow from their own profile"',
      'policy "users can unfollow from their own profile"',
      'policy "comments are readable by everyone"',
      'policy "comment owners can insert"',
      'policy "comment owners can update"',
      'policy "comment owners can delete"',
      'policy "likes are readable by everyone"',
      'policy "users can like from their own profile"',
      'policy "users can unlike from their own profile"',
    ].forEach((policyName) => {
      expect(sql).toContain(policyName);
    });
  });

  test('seeds one sport, exactly 18 tricks, and prerequisite edges', () => {
    const seedSql = readFile(seedPath);
    const sportRows = (seedSql.match(/\('trampoline', 'trampoline'\)/g) ?? []).length;
    const prereqRows = (seedSql.match(/\('[^']+', '[^']+'\)/g) ?? []).length;

    expect(sportRows).toBe(1);
    expect(prereqRows).toBeGreaterThan(0);

    const validator = require(dagValidatorPath);
    const result = validator.validateSeedDag(seedPath);

    expect(result.trickCount).toBe(18);
    expect(result.hasCycle).toBe(false);
    expect(result.errors).toEqual([]);
  });
});
