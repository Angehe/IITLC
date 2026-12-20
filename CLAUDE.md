# CLAUDE.md — IITLC

This repository contains the IITLC online theological learning platform.

## Read first
Before making changes, read:
1. README.md
2. PROJECT_SPEC.md
3. this file

## Core principles
- Keep IITLC independent from BEVA and AIJEB.
- Do not expose Supabase service-role keys or other secrets.
- Never commit .env files containing secrets.
- Use Supabase Row Level Security for user data.
- Students must never access another student's private data.
- AI learning content must be based on academically approved sources.
- AI is a tutor, not the final doctrinal authority.
- Human reviewers validate theological content.
- Human experts appear as guest lecturers, academic reviewers, thesis supervisors, and jury members.
- Preserve the L2 → L3 structure.
- L3 ends with a thesis/project and defense.
- Keep the interface mobile-friendly and simple.

## AI / Human model
Target:
- 80% AI-guided learning
- 20% human expert intervention

AI should:
- explain lessons
- answer course-based questions
- guide revision
- generate practice activities
- guide Bible studies
- give formative feedback

AI should not:
- invent doctrine
- override approved academic content
- issue final thesis decisions
- replace jury decisions

## Database
Supabase project ref:
fzrkjveajlunyzxhvnif

Existing concepts include:
- profiles
- user_roles
- programs
- courses
- modules
- lessons
- enrollments
- lesson_progress
- course_teachers
- theses
- thesis_submissions
- defenses
- defense_jury_members
- academic_sources
- ai_course_content
- guest_lectures
- content_approvals
- ai_conversations
- ai_messages
- ai_assessments
- ai_assessment_attempts

## Development workflow
Before coding:
1. inspect the repository
2. inspect existing database structure
3. make a plan
4. implement one feature at a time
5. test after each meaningful change

## Security
- Never put private credentials in frontend code.
- Use publishable Supabase keys only in public clients.
- Keep server secrets server-side.
- Respect RLS.
- Treat theological student records, grades, thesis files, and payments as private.

## Design
Colors:
- deep blue
- royal purple
- soft gold
- white

Tone:
- dignified
- spiritual
- academic
- accessible
