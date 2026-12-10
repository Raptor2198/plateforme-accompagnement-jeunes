-- =====================================================================
-- Schéma PostgreSQL — Plateforme d'accompagnement des jeunes (V1)
-- Deux rôles : 'jeune' et 'admin' (le client).
-- Document de conception : en pratique, les tables seront créées
-- par les migrations de l'ORM (Prisma), à partir de ce modèle.
-- =====================================================================

CREATE EXTENSION IF NOT EXISTS citext;   -- emails insensibles à la casse

-- ---------------------------------------------------------------------
-- Types
-- ---------------------------------------------------------------------
CREATE TYPE user_role           AS ENUM ('jeune', 'admin');
CREATE TYPE user_status         AS ENUM ('actif', 'bloque', 'supprime');
CREATE TYPE skill_kind          AS ENUM ('savoir_faire', 'savoir_etre', 'envie', 'technique');
CREATE TYPE assessment_status   AS ENUM ('en_cours', 'termine');
CREATE TYPE question_type       AS ENUM ('texte', 'choix_unique', 'choix_multiple', 'echelle');
CREATE TYPE document_category   AS ENUM ('fiche_paie', 'contrat_travail', 'diplome', 'contrat_suivi', 'autre');
CREATE TYPE goal_status         AS ENUM ('actif', 'atteint', 'abandonne');
CREATE TYPE task_status         AS ENUM ('backlog', 'todo', 'in_progress', 'done');
CREATE TYPE event_type          AS ENUM ('action', 'echeance', 'rendez_vous', 'autre');
CREATE TYPE appointment_status  AS ENUM ('demande', 'confirme', 'annule', 'termine');
CREATE TYPE channel_type        AS ENUM ('thematique', 'general', 'personnel');
CREATE TYPE report_status       AS ENUM ('ouvert', 'traite', 'rejete');
CREATE TYPE consent_type        AS ENUM ('cgu', 'politique_confidentialite', 'emails');
CREATE TYPE data_request_type   AS ENUM ('export', 'suppression');
CREATE TYPE data_request_status AS ENUM ('demandee', 'en_cours', 'traitee', 'refusee');

-- =====================================================================
-- 1. Comptes et profil
-- =====================================================================
CREATE TABLE users (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email              citext NOT NULL UNIQUE,
  password_hash      text NOT NULL,                 -- argon2id
  role               user_role NOT NULL DEFAULT 'jeune',
  status             user_status NOT NULL DEFAULT 'actif',
  first_name         text NOT NULL,
  last_name          text NOT NULL,
  phone              text,
  birth_date         date,
  avatar_key         text,                          -- clé dans le stockage objet
  two_factor_enabled boolean NOT NULL DEFAULT false,
  two_factor_secret  text,                          -- chiffré par l'application
  email_verified_at  timestamptz,
  failed_logins      smallint NOT NULL DEFAULT 0,   -- verrouillage après X échecs
  locked_until       timestamptz,
  blocked_reason     text,
  last_login_at      timestamptz,
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE profiles (
  user_id           uuid PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
  bio               text,
  situation         text,      -- études, emploi, recherche, création d'entreprise…
  project_type      text CHECK (project_type IN ('professionnel', 'entrepreneurial', 'indecis')),
  motivations       text,
  work_life_balance smallint CHECK (work_life_balance BETWEEN 0 AND 10),  -- temps perso / temps pro
  updated_at        timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE target_jobs (                       -- métiers visés
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  label      text NOT NULL,
  rome_code  text,                                 -- code métier France Travail (optionnel)
  priority   smallint NOT NULL DEFAULT 1,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- 2. Bilan de compétences
-- =====================================================================
-- Référentiel géré par l'admin : listes et sous-listes (parent_id)
CREATE TABLE skill_categories (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  parent_id uuid REFERENCES skill_categories(id) ON DELETE CASCADE,
  kind      skill_kind NOT NULL,
  name      text NOT NULL,
  position  int NOT NULL DEFAULT 0
);

CREATE TABLE skills (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  category_id uuid NOT NULL REFERENCES skill_categories(id) ON DELETE CASCADE,
  name        text NOT NULL,
  description text,
  is_active   boolean NOT NULL DEFAULT true,
  position    int NOT NULL DEFAULT 0,
  UNIQUE (category_id, name)
);

-- Questions ouvertes ou QCM du questionnaire (« Où j'en suis ? »…)
CREATE TABLE questions (
  id        uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  section   text NOT NULL,
  label     text NOT NULL,
  type      question_type NOT NULL,
  options   jsonb,                                 -- choix possibles pour les QCM
  position  int NOT NULL DEFAULT 0,
  is_active boolean NOT NULL DEFAULT true
);

-- Un bilan = une passation. Garder l'historique permettra en V2
-- de montrer l'évolution du radar dans le temps.
CREATE TABLE assessments (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status       assessment_status NOT NULL DEFAULT 'en_cours',
  started_at   timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz
);

CREATE TABLE assessment_answers (
  assessment_id uuid NOT NULL REFERENCES assessments(id) ON DELETE CASCADE,
  question_id   uuid NOT NULL REFERENCES questions(id),
  value         jsonb NOT NULL,
  PRIMARY KEY (assessment_id, question_id)
);

-- Alimente le radar : état présent (current) / état désiré (target)
CREATE TABLE assessment_skills (
  assessment_id uuid NOT NULL REFERENCES assessments(id) ON DELETE CASCADE,
  skill_id      uuid NOT NULL REFERENCES skills(id),
  current_level smallint NOT NULL CHECK (current_level BETWEEN 0 AND 5),
  target_level  smallint NOT NULL CHECK (target_level BETWEEN 0 AND 5),
  PRIMARY KEY (assessment_id, skill_id)
);

-- =====================================================================
-- 3. Documents confidentiels
-- Le fichier est dans le stockage objet (S3 privé, chiffré) ;
-- la base ne garde que les métadonnées.
-- =====================================================================
CREATE TABLE documents (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  owner_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  uploaded_by   uuid NOT NULL REFERENCES users(id),
  category      document_category NOT NULL,
  title         text NOT NULL,
  original_name text NOT NULL,
  storage_key   text NOT NULL UNIQUE,              -- jamais d'URL publique
  mime_type     text NOT NULL,
  size_bytes    bigint NOT NULL CHECK (size_bytes > 0),
  sha256        text NOT NULL,                     -- contrôle d'intégrité
  created_at    timestamptz NOT NULL DEFAULT now(),
  deleted_at    timestamptz
);

-- =====================================================================
-- 4. Organisation : objectifs, tâches (Kanban + Gantt), calendrier, RDV
-- =====================================================================
CREATE TABLE goals (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  title       text NOT NULL,
  description text,
  target_date date,
  status      goal_status NOT NULL DEFAULT 'actif',
  created_at  timestamptz NOT NULL DEFAULT now(),
  achieved_at timestamptz
);

CREATE TABLE tasks (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  goal_id      uuid REFERENCES goals(id) ON DELETE SET NULL,
  title        text NOT NULL,
  description  text,
  status       task_status NOT NULL DEFAULT 'backlog',   -- colonne du Kanban
  position     int NOT NULL DEFAULT 0,                   -- ordre dans la colonne
  start_date   date,                                     -- Gantt
  due_date     date,                                     -- Gantt + rétroplanning
  created_by   uuid NOT NULL REFERENCES users(id),
  created_at   timestamptz NOT NULL DEFAULT now(),
  updated_at   timestamptz NOT NULL DEFAULT now(),
  completed_at timestamptz,
  CHECK (due_date IS NULL OR start_date IS NULL OR due_date >= start_date)
);

-- Liens entre tâches (flèches du Gantt)
CREATE TABLE task_dependencies (
  task_id            uuid NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  depends_on_task_id uuid NOT NULL REFERENCES tasks(id) ON DELETE CASCADE,
  PRIMARY KEY (task_id, depends_on_task_id),
  CHECK (task_id <> depends_on_task_id)
);

-- Calendrier personnel (visible par le jeune et l'admin seulement).
-- La to-do list est calculée à partir des événements et des tâches : pas de table.
CREATE TABLE calendar_events (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  task_id     uuid REFERENCES tasks(id) ON DELETE SET NULL,
  type        event_type NOT NULL DEFAULT 'action',
  title       text NOT NULL,
  description text,
  start_at    timestamptz NOT NULL,
  end_at      timestamptz NOT NULL,
  all_day     boolean NOT NULL DEFAULT false,
  color       text,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CHECK (end_at >= start_at)
);

-- Créneaux ouverts par l'admin, réservés par les jeunes
CREATE TABLE availability_slots (
  id       uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  start_at timestamptz NOT NULL,
  end_at   timestamptz NOT NULL,
  location text,                                   -- adresse ou lien visio
  CHECK (end_at > start_at)
);

CREATE TABLE appointments (
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  slot_id      uuid NOT NULL REFERENCES availability_slots(id) ON DELETE CASCADE,
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  status       appointment_status NOT NULL DEFAULT 'demande',
  reason       text,
  created_at   timestamptz NOT NULL DEFAULT now(),
  cancelled_at timestamptz
);
-- Un créneau ne peut porter qu'un seul rendez-vous actif
CREATE UNIQUE INDEX appointments_one_active_per_slot
  ON appointments (slot_id) WHERE status IN ('demande', 'confirme');

-- =====================================================================
-- 5. Communauté : fils thématiques, fil commun, fil personnel
-- =====================================================================
CREATE TABLE channels (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  type        channel_type NOT NULL,
  name        text NOT NULL,
  description text,
  owner_id    uuid REFERENCES users(id) ON DELETE CASCADE,   -- le jeune, pour son fil personnel
  is_archived boolean NOT NULL DEFAULT false,
  created_by  uuid REFERENCES users(id) ON DELETE SET NULL,
  created_at  timestamptz NOT NULL DEFAULT now(),
  CHECK ((type = 'personnel') = (owner_id IS NOT NULL))
);
-- Un seul fil personnel par jeune (créé à l'inscription)
CREATE UNIQUE INDEX channels_one_personal_per_user
  ON channels (owner_id) WHERE type = 'personnel';

CREATE TABLE channel_members (                   -- le jeune choisit de rejoindre ou non
  channel_id   uuid NOT NULL REFERENCES channels(id) ON DELETE CASCADE,
  user_id      uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  joined_at    timestamptz NOT NULL DEFAULT now(),
  last_read_at timestamptz,                        -- compteur de non-lus
  is_muted     boolean NOT NULL DEFAULT false,
  PRIMARY KEY (channel_id, user_id)
);

CREATE TABLE messages (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  channel_id uuid NOT NULL REFERENCES channels(id) ON DELETE CASCADE,
  author_id  uuid REFERENCES users(id) ON DELETE SET NULL,   -- auteur anonymisé si compte supprimé
  parent_id  uuid REFERENCES messages(id) ON DELETE CASCADE, -- réponses, style forum
  content    text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  edited_at  timestamptz,
  deleted_at timestamptz,                                    -- suppression par modération
  deleted_by uuid REFERENCES users(id) ON DELETE SET NULL
);

CREATE TABLE message_reports (                   -- signalements
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  message_id  uuid NOT NULL REFERENCES messages(id) ON DELETE CASCADE,
  reporter_id uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  reason      text NOT NULL,
  status      report_status NOT NULL DEFAULT 'ouvert',
  handled_by  uuid REFERENCES users(id) ON DELETE SET NULL,
  handled_at  timestamptz,
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (message_id, reporter_id)
);

-- =====================================================================
-- 6. Notifications et espace admin
-- =====================================================================
CREATE TABLE notifications (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type       text NOT NULL,           -- 'nouveau_message', 'rdv_proche', 'tache_en_retard'…
  title      text NOT NULL,
  body       text,
  link       text,                    -- écran à ouvrir dans l'application
  read_at    timestamptz,
  emailed_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE admin_notes (                       -- notes privées, invisibles pour le jeune
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id    uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,  -- le jeune concerné
  author_id  uuid REFERENCES users(id) ON DELETE SET NULL,
  content    text NOT NULL,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- 7. RGPD
-- =====================================================================
CREATE TABLE consents (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL REFERENCES users(id) ON DELETE CASCADE,
  type        consent_type NOT NULL,
  version     text NOT NULL,                       -- version du texte accepté
  accepted_at timestamptz NOT NULL DEFAULT now(),
  revoked_at  timestamptz
);

CREATE TABLE data_requests (                     -- demandes d'export / de suppression
  id           uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id      uuid REFERENCES users(id) ON DELETE SET NULL,
  type         data_request_type NOT NULL,
  status       data_request_status NOT NULL DEFAULT 'demandee',
  requested_at timestamptz NOT NULL DEFAULT now(),
  processed_at timestamptz,
  processed_by uuid REFERENCES users(id) ON DELETE SET NULL
);

-- Journal d'audit : uniquement des INSERT, jamais d'UPDATE ni de DELETE
-- (à imposer avec les droits du rôle PostgreSQL de l'application).
-- Pas de clés étrangères : le journal doit survivre à la suppression d'un compte.
-- Prévoir une durée de conservation (ex. 1 an) puis une purge.
CREATE TABLE audit_logs (
  id             bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  actor_id       uuid,
  actor_role     user_role,
  action         text NOT NULL,       -- 'document.consulte', 'compte.bloque', 'connexion.echec'…
  target_type    text,
  target_id      uuid,
  target_user_id uuid,                -- sert à l'historique « Qui a consulté mes données »
  ip_address     inet,
  user_agent     text,
  metadata       jsonb,
  created_at     timestamptz NOT NULL DEFAULT now()
);

-- =====================================================================
-- Index
-- =====================================================================
CREATE INDEX ON target_jobs (user_id);
CREATE INDEX ON skill_categories (parent_id);
CREATE INDEX ON skills (category_id);
CREATE INDEX ON assessments (user_id, completed_at DESC);
CREATE INDEX ON documents (owner_id) WHERE deleted_at IS NULL;
CREATE INDEX ON goals (user_id);
CREATE INDEX ON tasks (user_id, status, position);
CREATE INDEX ON tasks (goal_id);
CREATE INDEX ON calendar_events (user_id, start_at);
CREATE INDEX ON availability_slots (admin_id, start_at);
CREATE INDEX ON appointments (user_id);
CREATE INDEX ON channel_members (user_id);
CREATE INDEX ON messages (channel_id, created_at);
CREATE INDEX ON message_reports (status);
CREATE INDEX ON notifications (user_id, created_at DESC);
CREATE INDEX ON admin_notes (user_id);
CREATE INDEX ON consents (user_id);
CREATE INDEX ON data_requests (status);
CREATE INDEX ON audit_logs (target_user_id, created_at DESC);
CREATE INDEX ON audit_logs (actor_id, created_at DESC);
