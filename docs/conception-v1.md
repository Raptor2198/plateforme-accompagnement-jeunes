# Conception V1 — Plateforme d'accompagnement des jeunes

Deux rôles : **le jeune** et **l'admin** (le client, qui est aussi le conseiller).

---

## 1. Base de données

Le script complet est dans [schema-bdd.sql](schema-bdd.sql) (PostgreSQL).

### Vue d'ensemble

```mermaid
erDiagram
  users ||--|| profiles : a
  users ||--o{ target_jobs : vise
  users ||--o{ assessments : passe
  assessments ||--o{ assessment_answers : contient
  questions ||--o{ assessment_answers : repond
  assessments ||--o{ assessment_skills : evalue
  skills ||--o{ assessment_skills : niveau
  skill_categories ||--o{ skill_categories : sous_liste
  skill_categories ||--o{ skills : regroupe
  users ||--o{ documents : possede
  users ||--o{ goals : definit
  goals ||--o{ tasks : decoupe
  users ||--o{ tasks : gere
  tasks ||--o{ task_dependencies : depend
  users ||--o{ calendar_events : planifie
  tasks |o--o{ calendar_events : lie
  users ||--o{ availability_slots : ouvre
  availability_slots ||--o{ appointments : reserve
  users ||--o{ appointments : prend
  channels ||--o{ channel_members : membres
  users ||--o{ channel_members : rejoint
  channels ||--o{ messages : contient
  users ||--o{ messages : ecrit
  messages ||--o{ message_reports : signale
  users ||--o{ notifications : recoit
  users ||--o{ admin_notes : concerne
  users ||--o{ consents : donne
  users ||--o{ data_requests : demande
```

### Les tables par module

| Module | Tables | Rôle |
|---|---|---|
| Comptes | `users`, `profiles`, `target_jobs` | Identité, rôle, statut (actif / bloqué), 2FA, situation, motivations, métiers visés |
| Bilan | `skill_categories`, `skills`, `questions`, `assessments`, `assessment_answers`, `assessment_skills` | Référentiel en listes et sous-listes, questionnaire, niveau actuel et visé par compétence (radar) |
| Documents | `documents` | Métadonnées seulement ; le fichier est dans le stockage objet privé et chiffré |
| Organisation | `goals`, `tasks`, `task_dependencies`, `calendar_events` | Objectifs, Kanban (statut + position), Gantt (dates + dépendances), calendrier |
| Rendez-vous | `availability_slots`, `appointments` | L'admin ouvre des créneaux, le jeune réserve |
| Communauté | `channels`, `channel_members`, `messages`, `message_reports` | Fils thématiques, fil commun, fil personnel, signalements |
| Admin | `notifications`, `admin_notes` | Notifications, notes privées sur chaque jeune |
| RGPD | `consents`, `data_requests`, `audit_logs` | Consentements, demandes d'export et de suppression, journal d'audit |

### Règles d'accès (à appliquer dans l'API)

- Un **jeune** n'accède qu'à ses propres lignes (`user_id` / `owner_id` = lui), plus les fils qu'il a rejoints.
- L'**admin** accède à tout, mais **chaque consultation** d'un document, d'un calendrier ou d'un profil écrit une ligne dans `audit_logs`.
- `admin_notes` n'est jamais renvoyé à un jeune.
- À la suppression d'un compte : `ON DELETE CASCADE` efface ses données, et l'application supprime aussi ses fichiers dans le stockage objet. Ses messages dans les fils publics restent, mais l'auteur est anonymisé.

---

## 2. Écrans pour la maquette Figma

Environ 40 écrans. À maquetter en **version ordinateur**, plus une **version mobile** pour les écrans marqués 📱 (le site est responsive en V1).

### A. Pages publiques
1. Accueil (présentation, bouton « Créer mon compte ») 📱
2. À propos
3. FAQ
4. Mentions légales et politique de confidentialité
5. Inscription, avec cases de consentement CGU et confidentialité 📱
6. Connexion 📱
7. Mot de passe oublié, puis réinitialisation
8. Vérification de l'adresse email

### B. Premiers pas du jeune
9. Bienvenue : présentation de la plateforme en 3 étapes 📱
10. Questionnaire de bilan, en plusieurs étapes avec barre de progression 📱 :
    - 10a. Ma situation et mon projet (pro, entrepreneurial, indécis)
    - 10b. Métiers visés et motivations
    - 10c. Compétences techniques (listes et sous-listes à cocher, niveau actuel et visé)
    - 10d. Savoir-être
    - 10e. Envies
    - 10f. Équilibre temps perso / temps pro
    - 10g. Récapitulatif avant validation
11. Résultat du bilan : radar état présent / état désiré 📱

### C. Espace du jeune
12. Tableau de bord : prochains rendez-vous, tâches du jour, progression des objectifs, derniers messages 📱
13. Mon profil (consultation et modification) 📱
14. Mon bilan : radar détaillé, filtre par type de compétence, refaire le bilan
15. Mes objectifs : liste, avec jauge de progression 📱
16. Détail d'un objectif, avec ses tâches
17. **Kanban** : Backlog, To do, In progress, Done, avec glisser-déposer 📱
18. Fenêtre de création et de modification d'une tâche
19. **Gantt** (vue stratégique)
20. **Calendrier** : vues mois, semaine et rétroplanning 📱
21. To-do list générée depuis le calendrier 📱
22. Prendre rendez-vous : choisir un créneau de l'admin 📱
23. Mes rendez-vous 📱
24. Mes documents : liste par catégorie 📱
25. Fenêtre de dépôt d'un document
26. Visionneuse de document
27. Communauté : liste des fils thématiques, bouton rejoindre / quitter 📱
28. Fil de discussion (thématique ou commun), avec réponses et bouton « signaler » 📱
29. Mon fil avec l'admin 📱
30. Notifications 📱
31. Paramètres : mot de passe, préférences d'emails
32. Mes données : export, demande de suppression, historique « qui a consulté mes documents »

### D. Espace admin
33. Connexion avec double authentification (code à 6 chiffres)
34. Tableau de bord : jeunes actifs, bilans complétés, objectifs atteints, jeunes à relancer
35. Liste des jeunes, avec filtres (compétence, métier visé, avancement, statut)
36. **Fiche d'un jeune**, en onglets : profil · bilan · objectifs et Kanban · calendrier · documents · notes privées · historique
37. Fenêtres de confirmation : bloquer, débloquer, supprimer un compte
38. Mes disponibilités et rendez-vous
39. Messagerie : tous les fils personnels des jeunes
40. Gestion des fils thématiques (créer, modifier, archiver)
41. Modération : signalements à traiter
42. Référentiel : compétences (listes et sous-listes) et questions du questionnaire
43. Demandes RGPD (export, suppression)
44. Journal d'audit

### E. Éléments transverses à prévoir dans Figma
- Un **design system** : couleurs, typographies, boutons, champs, cartes, badges de statut.
- La barre de navigation (ordinateur) et le menu du bas (mobile).
- Les **états** : chargement, liste vide, erreur, accès refusé (403), page introuvable (404).
- Les messages de confirmation et d'erreur (toasts).

---

## 3. Technologies

Tout en **TypeScript**, du serveur jusqu'au mobile : un seul langage à maîtriser, et tout se code dans **VS Code**.

| Partie | Technologie | Pourquoi |
|---|---|---|
| Langage | **TypeScript** | Le même partout, typage qui évite beaucoup de bugs |
| Front web | **React + Vite** | Écosystème le plus riche pour Kanban, Gantt et calendrier ; compétences réutilisables pour le mobile |
| Interface | **Tailwind CSS + shadcn/ui** | Composants modernes, faciles à aligner sur la maquette Figma |
| Données côté front | **TanStack Query** + **React Router** | Appels API, cache, navigation |
| Kanban | **dnd-kit** | Glisser-déposer |
| Calendrier | **FullCalendar** | Vues mois, semaine, liste |
| Gantt | **Frappe Gantt** | Gantt simple et open source |
| Radar | **Chart.js** (`polarArea` / `radar`) | Reproduit le style des maquettes d'inspiration |
| Backend / API | **NestJS** (Node.js) | Structuré (modules, contrôleurs, services), adapté à un projet qui va grossir |
| Accès base | **Prisma** + **PostgreSQL** | Migrations et requêtes typées |
| Authentification | Sessions en cookie `httpOnly`, **argon2** (mots de passe), **otplib** (2FA TOTP) | Sécurisé, sans dépendre d'un service américain |
| Temps réel | **Socket.IO** | Messagerie et notifications instantanées |
| Tâches planifiées | **BullMQ** + Redis | Rappels de rendez-vous, alertes de tâches en retard, emails |
| Fichiers | SDK **AWS S3** vers le stockage objet Scaleway (compatible S3) | Documents chiffrés, liens signés temporaires |
| Emails | **Brevo** (société française) | Emails transactionnels |
| Validation | **Zod** | Contrôle des données reçues |
| Tests | **Vitest** (unitaires), **Playwright** (parcours complets) | |
| Mobile (V2) | **React Native + Expo** | Réutilise l'API et les connaissances React |

### Hébergement (production)
- **Scaleway, région Paris** : PostgreSQL managé, Object Storage, conteneurs (Serverless Containers ou une instance).
- Nom de domaine en HTTPS (TLS) ; sauvegardes automatiques de la base.

### Environnement de développement
- **VS Code**, avec les extensions ESLint, Prettier, Prisma et Tailwind CSS IntelliSense.
- **Node.js LTS** (version 24 minimum ; la 26 est installée sur le poste).
- **Docker Desktop** pour lancer PostgreSQL et Redis en local.
- **Git**, avec un dépôt sur GitHub ou GitLab.
- **Figma** pour la maquette.

### Organisation du code (monorepo)
```
Projet Toto/
├── apps/
│   ├── web/        # React (site)
│   ├── api/        # NestJS (API)
│   └── mobile/     # React Native (V2)
├── packages/
│   └── shared/     # types et schémas Zod partagés entre web, api et mobile
└── docs/
```
