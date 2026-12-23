-- IITLC — Étape 2c : un étudiant envoie ses réponses, mais jamais sa note
begin;

alter policy ai_attempts_insert_own on public.ai_assessment_attempts
with check (
  (select auth.uid()) = student_id
  and score is null
  and feedback = '{}'::jsonb
  and completed_at is null
  and started_at = now()
  and exists (
    select 1 from public.ai_assessments a
    where a.id = ai_assessment_attempts.assessment_id
  )
);

commit;

-- Contrôle : doit afficher 1 ligne avec "true"
select policyname as regle,
       (with_check like '%score IS NULL%') as correction_appliquee
from pg_policies
where schemaname = 'public'
  and policyname = 'ai_attempts_insert_own';
