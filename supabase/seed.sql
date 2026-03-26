insert into public.sports (name, slug)
values ('trampoline', 'trampoline')
on conflict (slug) do update
set name = excluded.name;

insert into public.tricks (sport_id, name, slug, category, difficulty, description)
values
  ((select id from public.sports where slug = 'trampoline'), 'Front Drop', 'front-drop', 'Front', 1, 'A forward landing used to build front rotation control'),
  ((select id from public.sports where slug = 'trampoline'), 'Front Tuck', 'front-tuck', 'Front', 1, 'A single front somersault in tuck position'),
  ((select id from public.sports where slug = 'trampoline'), 'Front Pike', 'front-pike', 'Front', 2, 'A single front somersault in pike position'),
  ((select id from public.sports where slug = 'trampoline'), 'Front Layout', 'front-layout', 'Front', 2, 'A straight body front somersault'),
  ((select id from public.sports where slug = 'trampoline'), 'Front Full', 'front-full', 'Front', 3, 'A front layout with one full twist'),
  ((select id from public.sports where slug = 'trampoline'), 'Back Drop', 'back-drop', 'Back', 1, 'A backward landing used to build back rotation control'),
  ((select id from public.sports where slug = 'trampoline'), 'Back Tuck', 'back-tuck', 'Back', 1, 'A single back somersault in tuck position'),
  ((select id from public.sports where slug = 'trampoline'), 'Back Pike', 'back-pike', 'Back', 2, 'A single back somersault in pike position'),
  ((select id from public.sports where slug = 'trampoline'), 'Back Layout', 'back-layout', 'Back', 2, 'A straight body back somersault'),
  ((select id from public.sports where slug = 'trampoline'), 'Back Full', 'back-full', 'Back', 3, 'A back layout with one full twist'),
  ((select id from public.sports where slug = 'trampoline'), 'Barani', 'barani', 'Twist', 1, 'A front somersault with a half twist'),
  ((select id from public.sports where slug = 'trampoline'), 'Full Twist', 'full-twist', 'Twist', 2, 'A straight jump with one full twist'),
  ((select id from public.sports where slug = 'trampoline'), 'Rudy', 'rudy', 'Twist', 2, 'A front somersault with one and a half twists'),
  ((select id from public.sports where slug = 'trampoline'), 'Double Full', 'double-full', 'Twist', 3, 'A straight jump with two full twists'),
  ((select id from public.sports where slug = 'trampoline'), 'Ball Out', 'ball-out', 'Combo', 2, 'A back drop rebound into a front somersault'),
  ((select id from public.sports where slug = 'trampoline'), 'Crash Dive', 'crash-dive', 'Combo', 2, 'A front drop rebound into a half twist skill'),
  ((select id from public.sports where slug = 'trampoline'), 'Cody', 'cody', 'Combo', 3, 'A back drop rebound into a back somersault'),
  ((select id from public.sports where slug = 'trampoline'), 'Full In Full Out', 'full-in-full-out', 'Combo', 3, 'A paired combo using front and twist mastery')
on conflict (slug) do update
set name = excluded.name,
    category = excluded.category,
    difficulty = excluded.difficulty,
    description = excluded.description;

insert into public.trick_prereqs (trick_id, prereq_id)
values
  ((select id from public.tricks where slug = 'front-tuck'), (select id from public.tricks where slug = 'front-drop')),
  ((select id from public.tricks where slug = 'front-pike'), (select id from public.tricks where slug = 'front-tuck')),
  ((select id from public.tricks where slug = 'front-layout'), (select id from public.tricks where slug = 'front-pike')),
  ((select id from public.tricks where slug = 'front-full'), (select id from public.tricks where slug = 'front-layout')),
  ((select id from public.tricks where slug = 'front-full'), (select id from public.tricks where slug = 'barani')),
  ((select id from public.tricks where slug = 'back-tuck'), (select id from public.tricks where slug = 'back-drop')),
  ((select id from public.tricks where slug = 'back-pike'), (select id from public.tricks where slug = 'back-tuck')),
  ((select id from public.tricks where slug = 'back-layout'), (select id from public.tricks where slug = 'back-pike')),
  ((select id from public.tricks where slug = 'back-full'), (select id from public.tricks where slug = 'back-layout')),
  ((select id from public.tricks where slug = 'back-full'), (select id from public.tricks where slug = 'full-twist')),
  ((select id from public.tricks where slug = 'barani'), (select id from public.tricks where slug = 'front-tuck')),
  ((select id from public.tricks where slug = 'full-twist'), (select id from public.tricks where slug = 'back-tuck')),
  ((select id from public.tricks where slug = 'rudy'), (select id from public.tricks where slug = 'barani')),
  ((select id from public.tricks where slug = 'rudy'), (select id from public.tricks where slug = 'full-twist')),
  ((select id from public.tricks where slug = 'double-full'), (select id from public.tricks where slug = 'full-twist')),
  ((select id from public.tricks where slug = 'double-full'), (select id from public.tricks where slug = 'rudy')),
  ((select id from public.tricks where slug = 'ball-out'), (select id from public.tricks where slug = 'back-drop')),
  ((select id from public.tricks where slug = 'ball-out'), (select id from public.tricks where slug = 'front-tuck')),
  ((select id from public.tricks where slug = 'crash-dive'), (select id from public.tricks where slug = 'front-drop')),
  ((select id from public.tricks where slug = 'crash-dive'), (select id from public.tricks where slug = 'barani')),
  ((select id from public.tricks where slug = 'cody'), (select id from public.tricks where slug = 'back-drop')),
  ((select id from public.tricks where slug = 'cody'), (select id from public.tricks where slug = 'back-layout')),
  ((select id from public.tricks where slug = 'full-in-full-out'), (select id from public.tricks where slug = 'front-full')),
  ((select id from public.tricks where slug = 'full-in-full-out'), (select id from public.tricks where slug = 'double-full'))
on conflict (trick_id, prereq_id) do nothing;
