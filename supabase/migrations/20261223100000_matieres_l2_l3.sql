-- IITLC - Etape 4a : creation des 33 matieres du parcours L2 -> L3
-- Source : PROJECT_SPEC.md (titres et ordre repris tels quels).
-- Toutes les matieres sont NON PUBLIEES : les etudiants ne voient rien.
-- Peut etre relance sans risque : une matiere deja presente n est pas modifiee.

do $$
begin
  if not exists (select 1 from public.programs where code = 'TH-L2-L3') then
    raise exception 'Programme TH-L2-L3 introuvable : rien n a ete cree.';
  end if;
end
$$;

insert into public.courses (program_id, level, code, title, sort_order, is_published)
select p.id, v.level::public.academic_level, v.code, v.title, v.sort_order, false
from public.programs p
cross join (
  values
    ('L2', 'L2-01', 'Introduction générale à la Bible', 1),
    ('L2', 'L2-02', 'Ancien Testament', 2),
    ('L2', 'L2-03', 'Nouveau Testament', 3),
    ('L2', 'L2-04', 'Herméneutique biblique', 4),
    ('L2', 'L2-05', 'Exégèse de l’Ancien Testament I', 5),
    ('L2', 'L2-06', 'Exégèse du Nouveau Testament I', 6),
    ('L2', 'L2-07', 'Introduction à la théologie systématique', 7),
    ('L2', 'L2-08', 'Christologie', 8),
    ('L2', 'L2-09', 'Pneumatologie', 9),
    ('L2', 'L2-10', 'Sotériologie', 10),
    ('L2', 'L2-11', 'Leadership chrétien', 11),
    ('L2', 'L2-12', 'Éthique et morale chrétiennes', 12),
    ('L2', 'L2-13', 'Homilétique et prédication I', 13),
    ('L2', 'L2-14', 'Ministère pastoral I', 14),
    ('L2', 'L2-15', 'Missiologie I', 15),
    ('L2', 'L2-16', 'Études bibliques dirigées', 16),
    ('L3', 'L3-01', 'Exégèse de l’Ancien Testament II', 1),
    ('L3', 'L3-02', 'Exégèse du Nouveau Testament II', 2),
    ('L3', 'L3-03', 'Grec biblique', 3),
    ('L3', 'L3-04', 'Hébreu biblique', 4),
    ('L3', 'L3-05', 'Eschatologie', 5),
    ('L3', 'L3-06', 'Théologie systématique avancée', 6),
    ('L3', 'L3-07', 'Histoire de l’Église', 7),
    ('L3', 'L3-08', 'Apologétique', 8),
    ('L3', 'L3-09', 'Théologie contextuelle africaine', 9),
    ('L3', 'L3-10', 'Missiologie II', 10),
    ('L3', 'L3-11', 'Homilétique et prédication II', 11),
    ('L3', 'L3-12', 'Ministère pastoral II', 12),
    ('L3', 'L3-13', 'Leadership pastoral avancé', 13),
    ('L3', 'L3-14', 'Méthodologie de recherche', 14),
    ('L3', 'L3-15', 'Séminaire de recherche', 15),
    ('L3', 'L3-16', 'Mémoire / Projet pastoral', 16),
    ('L3', 'L3-17', 'Soutenance finale', 17)
) as v(level, code, title, sort_order)
where p.code = 'TH-L2-L3'
on conflict (code) do nothing;

-- Controle : attendu L2 = 16, L3 = 17, publiees = 0
select level as niveau, count(*) as matieres,
       count(*) filter (where is_published) as publiees
from public.courses
where code ~ '^L[23]-[0-9]{2}$'
group by level
order by level;
