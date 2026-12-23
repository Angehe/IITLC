-- IITLC — Étape 2e : les droits de l'administrateur
begin;

-- 1) "Cette personne est-elle administrateur ?" (fonction non accessible par l'API)
create schema if not exists private;
revoke all on schema private from public;
grant usage on schema private to authenticated;

create or replace function private.est_admin()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.user_roles
    where user_id = (select auth.uid()) and role = 'admin'
  );
$$;

revoke all on function private.est_admin() from public;
grant execute on function private.est_admin() to authenticated;

-- 2) Les droits, table par table. Aucune suppression, aucun accès aux conversations IA.
do $do$
declare
  d record;
  condition text;
begin
  for d in
    select * from (values
      -- Contenus : voir, créer, modifier
      ('programs',             'select insert update', ''),
      ('courses',              'select insert update', ''),
      ('modules',              'select insert update', ''),
      ('lessons',              'select insert update', ''),
      ('ai_course_content',    'select insert update', ''),
      ('ai_assessments',       'select insert update', ''),
      ('academic_sources',     'select insert update', ''),
      ('guest_lectures',       'select insert update', ''),
      ('course_teachers',      'select insert update', ''),
      -- Étudiants
      ('profiles',               'select',        ''),
      ('enrollments',            'select update', ''),
      ('lesson_progress',        'select',        ''),
      ('ai_assessment_attempts', 'select',        ''),
      -- Mémoires et soutenances
      ('theses',             'select update', ''),
      ('thesis_submissions', 'select',        ''),
      -- Un administrateur ne gère pas la soutenance de son propre mémoire
      ('defenses', 'select insert update',
        'not exists (select 1 from public.theses t where t.id = thesis_id and t.student_id = (select auth.uid()))'),
      -- Les notes du jury sont réservées au jury
      ('defense_jury_members', 'select update', ''),
      ('defense_jury_members', 'insert', 'score is null and comments is null'),
      -- Rôles : jamais "admin" depuis le site
      ('user_roles', 'select', ''),
      ('user_roles', 'insert', 'role in (''teacher'', ''thesis_supervisor'', ''jury'')')
    ) as v(nom_table, actions, limite)
  loop
    condition := '(select private.est_admin())'
      || case when d.limite <> '' then ' and ' || d.limite else '' end;

    if d.actions like '%select%' then
      execute format('drop policy if exists admin_select on public.%I', d.nom_table);
      execute format('create policy admin_select on public.%I for select to authenticated using ((select private.est_admin()))', d.nom_table);
    end if;
    if d.actions like '%insert%' then
      execute format('drop policy if exists admin_insert on public.%I', d.nom_table);
      execute format('create policy admin_insert on public.%I for insert to authenticated with check (%s)', d.nom_table, condition);
    end if;
    if d.actions like '%update%' then
      execute format('drop policy if exists admin_update on public.%I', d.nom_table);
      execute format('create policy admin_update on public.%I for update to authenticated using (%s) with check (%s)', d.nom_table, condition, condition);
    end if;
  end loop;
end;
$do$;

-- 3) Inscriptions : seuls le niveau, le statut et la date de fin sont modifiables
revoke update on public.enrollments from anon, authenticated;
grant update (current_level, status, completed_at) on public.enrollments to authenticated;

-- 4) Jury : seule la fonction du membre est modifiable, pas sa note
revoke update on public.defense_jury_members from anon, authenticated;
grant update (jury_role) on public.defense_jury_members to authenticated;

-- 5) Mémoire : l'administrateur gère les étapes, pas le texte de l'étudiant
create or replace function public.controle_memoire_etudiant()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  new.updated_at := now();

  -- Administration (Supabase, serveur) : aucune restriction ici
  if current_user::text not in ('anon', 'authenticated') then
    return new;
  end if;

  if tg_op = 'INSERT' then
    new.created_at := now();
    return new;
  end if;

  -- Une autre personne que l'étudiant ne change ni le texte, ni l'auteur
  if (select auth.uid()) is distinct from old.student_id then
    if new.id is distinct from old.id
       or new.student_id is distinct from old.student_id
       or new.title is distinct from old.title
       or new.research_question is distinct from old.research_question
       or new.abstract is distinct from old.abstract
       or new.submitted_at is distinct from old.submitted_at
       or new.created_at is distinct from old.created_at then
      raise exception 'Le texte du mémoire ne peut être modifié que par l''étudiant.'
        using errcode = '42501';
    end if;
    return new;
  end if;

  if new.id is distinct from old.id
     or new.student_id is distinct from old.student_id
     or new.supervisor_id is distinct from old.supervisor_id
     or new.submitted_at is distinct from old.submitted_at
     or new.defense_approved_at is distinct from old.defense_approved_at
     or new.created_at is distinct from old.created_at then
    raise exception 'Le directeur et les dates officielles sont fixés par l''administration.'
      using errcode = '42501';
  end if;

  if old.status = 'in_progress'
     and new.research_question is distinct from old.research_question then
    raise exception 'Le sujet approuvé ne peut plus être modifié.'
      using errcode = '42501';
  end if;

  if new.status is distinct from old.status then
    if old.status = 'draft' and new.status = 'topic_submitted' then
      null;
    elsif old.status in ('in_progress', 'revisions_required') and new.status = 'submitted' then
      new.submitted_at := now();
    else
      raise exception 'Ce changement d''étape est réservé à l''administration.'
        using errcode = '42501';
    end if;
  end if;

  return new;
end;
$$;

commit;

-- Contrôle : doit afficher 5 lignes avec "true"
select '43 droits administrateur' as regle,
       (select count(*) = 43 from pg_policies
        where schemaname = 'public'
          and policyname in ('admin_select', 'admin_insert', 'admin_update')) as correction_appliquee
union all
select 'aucune suppression depuis le site',
       not exists (select 1 from pg_policies
                   where schemaname = 'public' and cmd in ('DELETE', 'ALL'))
union all
select 'conversations IA privees',
       not exists (select 1 from pg_policies
                   where schemaname = 'public' and policyname like 'admin%'
                     and tablename in ('ai_conversations', 'ai_messages'))
union all
select 'pas de nouvel admin depuis le site',
       (select with_check not like '%''admin''%' from pg_policies
        where schemaname = 'public' and tablename = 'user_roles'
          and policyname = 'admin_insert')
union all
select 'texte du memoire protege',
       (select prosrc like '%que par l''''étudiant%' from pg_proc
        where oid = 'public.controle_memoire_etudiant'::regproc);
