# Base de données IITLC

Ce dossier garde l'historique de la base Supabase (projet `fzrkjveajlunyzxhvnif`).
Les fichiers `.sql` se lisent dans l'ordre de leur nom.

| Fichier | Contenu |
|---|---|
| `20261221000000_structure_initiale.sql` | Les 21 tables et leurs règles d'origine |
| `20261222100000_acces_cours.sql` | Cours réservés aux inscriptions actives |
| `20261222110000_memoire.sql` | Ce qu'un étudiant peut faire sur son mémoire |
| `20261222120000_notes_ia.sql` | Un étudiant ne peut pas s'attribuer une note |
| `20261222130000_droits_admin.sql` | Droits de l'administrateur |
| `20261223100000_matieres_l2_l3.sql` | Les 33 matières L2 et L3, non publiées |

**Tous ces fichiers sont déjà appliqués dans Supabase.** Ne pas relancer la structure initiale.

## Réglages faits dans le tableau de bord

- Inscription publique fermée : *Authentication → Sign In / Providers → Allow new users to sign up*.
- Le rôle `admin` se donne uniquement depuis l'éditeur SQL de Supabase, jamais depuis le site.

## Règles à respecter

- Toute modification de la base s'ajoute dans un **nouveau** fichier de ce dossier.
- Aucun mot de passe, clé secrète ni donnée d'étudiant dans ce dossier : le dépôt est public.
- Les étudiants peuvent lire `ai_assessments.question_bank` et `ai_course_content.ai_instructions` :
  ne jamais y écrire les bonnes réponses d'un quiz.
