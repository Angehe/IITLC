-- IITLC — Étape 2b : ce qu'un étudiant peut faire sur son mémoire
begin;

-- 1) Contrôle de chaque création ou modification d'un mémoire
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

  -- Seul l'étudiant auteur du mémoire est limité par la suite
  if (select auth.uid()) is distinct from old.student_id then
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

revoke execute on function public.controle_memoire_etudiant() from public, anon, authenticated;

create or replace trigger controle_memoire_etudiant
before insert or update on public.theses
for each row execute function public.controle_memoire_etudiant();

-- 2) Création : brouillon ou sujet soumis, sans directeur ni date officielle
alter policy theses_insert_own on public.theses
with check (
  (select auth.uid()) = student_id
  and status in ('draft', 'topic_submitted')
  and supervisor_id is null
  and submitted_at is null
  and defense_approved_at is null
);

-- 3) Modification : seulement aux étapes où l'étudiant a la main
alter policy theses_update_own_draft on public.theses
using (
  (select auth.uid()) = student_id
  and status in ('draft', 'topic_submitted', 'in_progress', 'revisions_required')
)
with check (
  (select auth.uid()) = student_id
  and status in ('draft', 'topic_submitted', 'in_progress', 'revisions_required', 'submitted')
);

-- 4) Dépôt de fichier : seulement en cours ou en correction, à la date du jour
alter policy thesis_submissions_insert_own on public.thesis_submissions
with check (
  submitted_at = now()
  and exists (
    select 1 from public.theses t
    where t.id = thesis_submissions.thesis_id
      and t.student_id = (select auth.uid())
      and t.status in ('in_progress', 'revisions_required')
  )
);

commit;

-- Contrôle : doit afficher 4 lignes avec "true"
select 'creation du memoire' as regle,
       exists (select 1 from pg_policies where schemaname = 'public'
               and policyname = 'theses_insert_own'
               and with_check like '%defense_approved_at%') as correction_appliquee
union all
select 'modification du memoire',
       exists (select 1 from pg_policies where schemaname = 'public'
               and policyname = 'theses_update_own_draft'
               and qual like '%in_progress%')
union all
select 'depot de fichier',
       exists (select 1 from pg_policies where schemaname = 'public'
               and policyname = 'thesis_submissions_insert_own'
               and with_check like '%in_progress%')
union all
select 'controle automatique',
       exists (select 1 from pg_trigger
               where tgrelid = 'public.theses'::regclass
               and tgname = 'controle_memoire_etudiant' and tgenabled = 'O');
