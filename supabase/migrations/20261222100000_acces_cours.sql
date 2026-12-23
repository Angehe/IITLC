-- IITLC — Étape 2a : seuls les étudiants dont l'inscription est ACTIVE lisent les cours.
-- Modifie 5 règles de lecture existantes. Ne touche à aucune donnée.
-- Tout s'applique d'un bloc : en cas d'erreur, rien n'est changé.
begin;

-- Cours : publié ET inscription active de l'étudiant dans le programme du cours.
-- Les modules et les leçons suivent automatiquement : leurs règles passent par "courses".
alter policy courses_read_published on public.courses
using (
  is_published = true
  and exists (
    select 1 from public.enrollments e
    where e.program_id = courses.program_id
      and e.student_id = (select auth.uid())
      and e.status = 'active'
  )
);

-- Contenu IA : approuvé ET rattaché à une leçon que l'étudiant peut lire.
alter policy ai_content_read_approved on public.ai_course_content
using (
  status = 'approved'
  and exists (select 1 from public.lessons l where l.id = ai_course_content.lesson_id)
);

-- Évaluations : publiées ET rattachées à une leçon que l'étudiant peut lire.
alter policy ai_assessments_read_published on public.ai_assessments
using (
  is_published = true
  and exists (select 1 from public.lessons l where l.id = ai_assessments.lesson_id)
);

-- Sources : approuvées ET rattachées à un cours que l'étudiant peut lire.
alter policy sources_read_approved on public.academic_sources
using (
  is_approved = true
  and exists (select 1 from public.courses c where c.id = academic_sources.course_id)
);

-- Conférences : publiées ET rattachées à un cours que l'étudiant peut lire.
alter policy guest_lectures_read_published on public.guest_lectures
using (
  is_published = true
  and exists (select 1 from public.courses c where c.id = guest_lectures.course_id)
);

commit;

-- Contrôle : doit afficher 5 lignes, toutes avec "true".
select tablename as table_modifiee,
       policyname as regle,
       (qual like '%EXISTS%') as correction_appliquee
from pg_policies
where schemaname = 'public'
  and policyname in ('courses_read_published', 'ai_content_read_approved',
                     'ai_assessments_read_published', 'sources_read_approved',
                     'guest_lectures_read_published')
order by tablename;
