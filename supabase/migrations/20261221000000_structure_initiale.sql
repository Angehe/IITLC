-- IITLC — Structure initiale de la base (projet fzrkjveajlunyzxhvnif)
-- Reconstituée à partir de l'inventaire du 21/12/2026, AVANT les corrections de sécurité.
-- Déjà en place dans Supabase : ne pas relancer sur la base actuelle.
-- Limite connue : l'inventaire ne donnait pas la précision des colonnes "numeric".

-- ---------------------------------------------------------------- Types
create type public.user_role as enum
  ('student', 'teacher', 'thesis_supervisor', 'jury', 'admin');
create type public.academic_level as enum ('L2', 'L3');
create type public.enrollment_status as enum
  ('pending', 'active', 'completed', 'suspended', 'cancelled');
create type public.thesis_status as enum
  ('draft', 'topic_submitted', 'topic_approved', 'supervisor_assigned', 'in_progress',
   'submitted', 'approved_for_defense', 'defended', 'revisions_required', 'completed');

-- ---------------------------------------------------------------- Personnes
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  first_name text,
  last_name text,
  phone text,
  country text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.user_roles (
  user_id uuid not null references auth.users(id) on delete cascade,
  role public.user_role not null,
  created_at timestamptz not null default now(),
  primary key (user_id, role)
);

-- ---------------------------------------------------------------- Programmes et cours
create table public.programs (
  id uuid primary key default gen_random_uuid(),
  code text not null unique,
  name text not null,
  description text,
  is_active boolean not null default true,
  created_at timestamptz not null default now()
);

create table public.courses (
  id uuid primary key default gen_random_uuid(),
  program_id uuid not null references public.programs(id) on delete cascade,
  level public.academic_level not null,
  code text not null unique,
  title text not null,
  description text,
  estimated_hours numeric,
  sort_order integer not null default 0,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.modules (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  description text,
  sort_order integer not null default 0,
  created_at timestamptz not null default now()
);

create table public.lessons (
  id uuid primary key default gen_random_uuid(),
  module_id uuid not null references public.modules(id) on delete cascade,
  title text not null,
  content text,
  video_url text,
  estimated_minutes integer,
  sort_order integer not null default 0,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.course_teachers (
  course_id uuid not null references public.courses(id) on delete cascade,
  teacher_id uuid not null references auth.users(id) on delete cascade,
  is_lead boolean not null default false,
  assigned_at timestamptz not null default now(),
  primary key (course_id, teacher_id)
);

create table public.guest_lectures (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  speaker_name text not null,
  speaker_title text,
  speaker_bio text,
  duration_minutes integer,
  video_url text,
  transcript text,
  sort_order integer not null default 0,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.academic_sources (
  id uuid primary key default gen_random_uuid(),
  course_id uuid not null references public.courses(id) on delete cascade,
  title text not null,
  source_type text not null check (source_type in
    ('book', 'article', 'pdf', 'website', 'video', 'scripture', 'other')),
  citation text,
  url text,
  file_path text,
  is_approved boolean not null default false,
  approved_by uuid references auth.users(id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now()
);

create table public.content_approvals (
  id uuid primary key default gen_random_uuid(),
  course_id uuid references public.courses(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete cascade,
  reviewer_id uuid not null references auth.users(id) on delete cascade,
  decision text not null check (decision in ('approved', 'changes_requested', 'rejected')),
  comments text,
  reviewed_at timestamptz not null default now(),
  check (course_id is not null or lesson_id is not null)
);

-- ---------------------------------------------------------------- Inscriptions et progression
create table public.enrollments (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  program_id uuid not null references public.programs(id) on delete restrict,
  current_level public.academic_level not null default 'L2',
  status public.enrollment_status not null default 'pending',
  enrolled_at timestamptz not null default now(),
  completed_at timestamptz,
  unique (student_id, program_id)
);

create table public.lesson_progress (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  completed boolean not null default false,
  progress_percent integer not null default 0
    check (progress_percent >= 0 and progress_percent <= 100),
  last_position_seconds integer not null default 0,
  completed_at timestamptz,
  updated_at timestamptz not null default now(),
  unique (student_id, lesson_id)
);

-- ---------------------------------------------------------------- Tuteur IA
create table public.ai_course_content (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null unique references public.lessons(id) on delete cascade,
  teaching_objectives text,
  core_content text,
  pastoral_application text,
  study_questions jsonb not null default '[]'::jsonb,
  ai_instructions text,
  version integer not null default 1,
  status text not null default 'draft'
    check (status in ('draft', 'review', 'approved', 'archived')),
  approved_by uuid references auth.users(id) on delete set null,
  approved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.ai_conversations (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references auth.users(id) on delete cascade,
  lesson_id uuid references public.lessons(id) on delete set null,
  started_at timestamptz not null default now(),
  last_message_at timestamptz not null default now()
);

create table public.ai_messages (
  id uuid primary key default gen_random_uuid(),
  conversation_id uuid not null references public.ai_conversations(id) on delete cascade,
  sender text not null check (sender in ('student', 'ai')),
  content text not null,
  created_at timestamptz not null default now()
);

create table public.ai_assessments (
  id uuid primary key default gen_random_uuid(),
  lesson_id uuid not null references public.lessons(id) on delete cascade,
  assessment_type text not null
    check (assessment_type in ('practice', 'revision', 'quiz', 'oral_prep')),
  title text not null,
  instructions text,
  question_bank jsonb not null default '[]'::jsonb,
  is_published boolean not null default false,
  created_at timestamptz not null default now()
);

create table public.ai_assessment_attempts (
  id uuid primary key default gen_random_uuid(),
  assessment_id uuid not null references public.ai_assessments(id) on delete cascade,
  student_id uuid not null references auth.users(id) on delete cascade,
  score numeric,
  answers jsonb not null default '{}'::jsonb,
  feedback jsonb not null default '{}'::jsonb,
  started_at timestamptz not null default now(),
  completed_at timestamptz
);

-- ---------------------------------------------------------------- Mémoires et soutenances
create table public.theses (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null unique references auth.users(id) on delete cascade,
  title text,
  research_question text,
  abstract text,
  status public.thesis_status not null default 'draft',
  supervisor_id uuid references auth.users(id) on delete set null,
  submitted_at timestamptz,
  defense_approved_at timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table public.thesis_submissions (
  id uuid primary key default gen_random_uuid(),
  thesis_id uuid not null references public.theses(id) on delete cascade,
  version_number integer not null,
  file_path text,
  notes text,
  submitted_at timestamptz not null default now(),
  unique (thesis_id, version_number)
);

create table public.defenses (
  id uuid primary key default gen_random_uuid(),
  thesis_id uuid not null unique references public.theses(id) on delete cascade,
  scheduled_at timestamptz,
  meeting_url text,
  final_score numeric,
  result text check (result in ('pending', 'passed', 'failed', 'revisions_required')),
  minutes_file_path text,
  created_at timestamptz not null default now()
);

create table public.defense_jury_members (
  defense_id uuid not null references public.defenses(id) on delete cascade,
  jury_user_id uuid not null references auth.users(id) on delete cascade,
  jury_role text not null check (jury_role in ('president', 'supervisor', 'examiner')),
  score numeric,
  comments text,
  primary key (defense_id, jury_user_id)
);

-- ---------------------------------------------------------------- Index
create index idx_courses_program_level on public.courses (program_id, level);
create index idx_modules_course on public.modules (course_id);
create index idx_lessons_module on public.lessons (module_id);
create index idx_guest_lectures_course on public.guest_lectures (course_id);
create index idx_sources_course on public.academic_sources (course_id);
create index idx_enrollments_student on public.enrollments (student_id);
create index idx_progress_student on public.lesson_progress (student_id);
create index idx_ai_conv_student on public.ai_conversations (student_id);
create index idx_ai_messages_conv on public.ai_messages (conversation_id);
create index idx_ai_assessment_lesson on public.ai_assessments (lesson_id);
create index idx_ai_attempt_student on public.ai_assessment_attempts (student_id);
create index idx_theses_student on public.theses (student_id);

-- ---------------------------------------------------------------- RLS sur toutes les tables
alter table public.profiles enable row level security;
alter table public.user_roles enable row level security;
alter table public.programs enable row level security;
alter table public.courses enable row level security;
alter table public.modules enable row level security;
alter table public.lessons enable row level security;
alter table public.course_teachers enable row level security;
alter table public.guest_lectures enable row level security;
alter table public.academic_sources enable row level security;
alter table public.content_approvals enable row level security;
alter table public.enrollments enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.ai_course_content enable row level security;
alter table public.ai_conversations enable row level security;
alter table public.ai_messages enable row level security;
alter table public.ai_assessments enable row level security;
alter table public.ai_assessment_attempts enable row level security;
alter table public.theses enable row level security;
alter table public.thesis_submissions enable row level security;
alter table public.defenses enable row level security;
alter table public.defense_jury_members enable row level security;

-- ---------------------------------------------------------------- Règles d'accès d'origine
create policy profiles_select_own on public.profiles for select to authenticated
  using ((select auth.uid()) = id);
create policy profiles_insert_own on public.profiles for insert to authenticated
  with check ((select auth.uid()) = id);
create policy profiles_update_own on public.profiles for update to authenticated
  using ((select auth.uid()) = id) with check ((select auth.uid()) = id);

create policy roles_select_own on public.user_roles for select to authenticated
  using ((select auth.uid()) = user_id);

create policy programs_read_authenticated on public.programs for select to authenticated
  using (true);
create policy courses_read_published on public.courses for select to authenticated
  using (is_published = true);
create policy modules_read_for_published_course on public.modules for select to authenticated
  using (exists (select 1 from public.courses c
                 where c.id = modules.course_id and c.is_published = true));
create policy lessons_read_published on public.lessons for select to authenticated
  using (is_published = true
         and exists (select 1 from public.modules m
                     join public.courses c on c.id = m.course_id
                     where m.id = lessons.module_id and c.is_published = true));
create policy guest_lectures_read_published on public.guest_lectures for select to authenticated
  using (is_published = true);
create policy sources_read_approved on public.academic_sources for select to authenticated
  using (is_approved = true);

create policy enrollments_select_own on public.enrollments for select to authenticated
  using ((select auth.uid()) = student_id);

create policy progress_select_own on public.lesson_progress for select to authenticated
  using ((select auth.uid()) = student_id);
create policy progress_insert_own on public.lesson_progress for insert to authenticated
  with check ((select auth.uid()) = student_id);
create policy progress_update_own on public.lesson_progress for update to authenticated
  using ((select auth.uid()) = student_id) with check ((select auth.uid()) = student_id);

create policy ai_content_read_approved on public.ai_course_content for select to authenticated
  using (status = 'approved');
create policy ai_assessments_read_published on public.ai_assessments for select to authenticated
  using (is_published = true);
create policy ai_attempts_select_own on public.ai_assessment_attempts for select to authenticated
  using ((select auth.uid()) = student_id);
create policy ai_attempts_insert_own on public.ai_assessment_attempts for insert to authenticated
  with check ((select auth.uid()) = student_id);

create policy ai_conversations_select_own on public.ai_conversations for select to authenticated
  using ((select auth.uid()) = student_id);
create policy ai_conversations_insert_own on public.ai_conversations for insert to authenticated
  with check ((select auth.uid()) = student_id);
create policy ai_messages_select_own on public.ai_messages for select to authenticated
  using (exists (select 1 from public.ai_conversations c
                 where c.id = ai_messages.conversation_id
                   and c.student_id = (select auth.uid())));
create policy ai_messages_insert_own_student on public.ai_messages for insert to authenticated
  with check (sender = 'student'
              and exists (select 1 from public.ai_conversations c
                          where c.id = ai_messages.conversation_id
                            and c.student_id = (select auth.uid())));

create policy theses_select_own on public.theses for select to authenticated
  using ((select auth.uid()) = student_id);
create policy theses_insert_own on public.theses for insert to authenticated
  with check ((select auth.uid()) = student_id and supervisor_id is null);
create policy theses_update_own_draft on public.theses for update to authenticated
  using ((select auth.uid()) = student_id
         and status in ('draft', 'topic_submitted', 'revisions_required'))
  with check ((select auth.uid()) = student_id);

create policy thesis_submissions_select_own on public.thesis_submissions for select to authenticated
  using (exists (select 1 from public.theses t
                 where t.id = thesis_submissions.thesis_id
                   and t.student_id = (select auth.uid())));
create policy thesis_submissions_insert_own on public.thesis_submissions for insert to authenticated
  with check (exists (select 1 from public.theses t
                      where t.id = thesis_submissions.thesis_id
                        and t.student_id = (select auth.uid())));

create policy defenses_select_own on public.defenses for select to authenticated
  using (exists (select 1 from public.theses t
                 where t.id = defenses.thesis_id
                   and t.student_id = (select auth.uid())));

-- ---------------------------------------------------------------- Droits de base (filtrés par RLS)
grant select, insert, update, delete on all tables in schema public
  to anon, authenticated, service_role;

-- ---------------------------------------------------------------- Création automatique du profil
create or replace function public.handle_new_iitlc_user()
returns trigger
language plpgsql
security definer
set search_path to 'public'
as $function$
declare
  v_program_id uuid;
begin
  insert into public.profiles (id, first_name, last_name)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'first_name',''),
    coalesce(new.raw_user_meta_data->>'last_name','')
  )
  on conflict (id) do nothing;

  insert into public.user_roles (user_id, role)
  values (new.id, 'student')
  on conflict do nothing;

  select id into v_program_id
  from public.programs
  where code = 'TH-L2-L3'
  limit 1;

  if v_program_id is not null then
    insert into public.enrollments (student_id, program_id, current_level, status)
    values (new.id, v_program_id, 'L2', 'pending')
    on conflict (student_id, program_id) do nothing;
  end if;

  return new;
end;
$function$;

create trigger on_auth_user_created_iitlc
after insert on auth.users
for each row execute function public.handle_new_iitlc_user();
