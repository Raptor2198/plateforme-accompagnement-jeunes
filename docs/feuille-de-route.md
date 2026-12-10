# Feuille de route V1 — étape par étape

On avance **une étape à la fois**. Chaque étape se termine par :

- 🧪 **Tests automatiques** : tests unitaires (Vitest) sur ce qui a été codé.
- 🔍 **Point de contrôle** : tu ouvres l'application dans l'aperçu du projet (navigateur intégré) et tu la manipules. On corrige ce qui ne va pas avant de passer à la suite.
- 🚀 **Passage en recette** : `develop` → `staging`.

Certaines étapes se terminent aussi par une 🎤 **démo client**, placées aux moments où le client peut donner un avis utile : le plus tôt possible sur l'apparence, puis sur chaque grande partie fonctionnelle.

Les pages s'appuient sur des **données de démonstration** (faux jeunes, faux bilans) pour être réalistes dès le début.

---

## Étape 0 — Socle technique
- Site React + Vite + Tailwind CSS (`apps/web`)
- API NestJS (`apps/api`)
- Prisma + les tables de la base PostgreSQL
- Paquet partagé de types et de validations (`packages/shared`)
- Configuration de l'aperçu dans le projet
- Intégration continue GitHub Actions : compilation + tests à chaque push

🔍 **Point de contrôle 0** : une page d'accueil provisoire s'affiche dans l'aperçu et indique que l'API et la base répondent.

## Étape 1 — Charte graphique et pages publiques
- Design system : couleurs, typographies, boutons, champs, cartes, badges
- Mise en page générale : en-tête, menu, pied de page, version mobile
- Pages : Accueil, À propos, FAQ, Mentions légales et politique de confidentialité

🔍 **Point de contrôle 1** : parcours des pages publiques, sur ordinateur et en taille mobile.
🎤 **Démo client 1 — « l'apparence »** : valider l'identité visuelle et le ton **avant** de construire le reste. C'est le moment où un changement de style coûte le moins cher.

## Étape 2 — Comptes et sécurité
- Inscription avec consentements CGU / confidentialité, vérification de l'email
- Connexion, déconnexion, mot de passe oublié
- Verrouillage après plusieurs échecs, journal d'audit des connexions
- Double authentification (2FA) pour l'admin
- Admin : bloquer, débloquer, supprimer un compte

🔍 **Point de contrôle 2** : créer un compte, se connecter, se tromper de mot de passe, réinitialiser.

## Étape 3 — Profil et bilan de compétences
- Page profil (consultation, modification)
- Questionnaire en plusieurs étapes, compétences en listes et sous-listes à cocher
- Radar état présent / état désiré
- Admin : gestion du référentiel de compétences et des questions

🔍 **Point de contrôle 3** : remplir un bilan complet et voir le radar.
🎤 **Démo client 2 — « le cœur du produit »** : inscription → questionnaire → radar. C'est la fonctionnalité qui fait la valeur de la plateforme ; le retour du client sur les questions et le radar est décisif.

## Étape 4 — Organisation du projet
- Objectifs et jalons
- Kanban (Backlog, To do, In progress, Done) avec glisser-déposer
- Gantt
- Calendrier personnel, rétroplanning, to-do list générée

🔍 **Point de contrôle 4** : créer un objectif, ses tâches, les déplacer dans le Kanban, les voir dans le Gantt et le calendrier.

## Étape 5 — Rendez-vous et documents
- L'admin ouvre des créneaux, le jeune réserve
- Dépôt et consultation des documents confidentiels (stockage chiffré, liens temporaires)
- Historique des consultations

🔍 **Point de contrôle 5** : réserver un rendez-vous, déposer et ouvrir un document.
🎤 **Démo client 3 — « l'espace du jeune »** : tout le parcours d'un jeune, de l'inscription au dépôt d'un document. Démo faite sur une **version en ligne de recette** hébergée en France (Scaleway), avec des données inventées, pour que le client puisse aussi la tester lui-même.

## Étape 6 — Communauté et notifications
- Fils thématiques (rejoindre / quitter), fil commun, fil personnel avec l'admin
- Messagerie en temps réel
- Signalement et modération
- Notifications dans l'application et par email

🔍 **Point de contrôle 6** : deux comptes qui discutent en direct, un signalement traité par l'admin.

## Étape 7 — Espace admin et RGPD
- Tableau de bord (jeunes actifs, bilans, objectifs, jeunes à relancer)
- Liste filtrable des jeunes, fiche d'un jeune en onglets, notes privées
- Espace « Mes données » : export, demande de suppression, historique des consultations
- Écran du journal d'audit, traitement des demandes RGPD

🔍 **Point de contrôle 7** : parcours complet côté admin.
🎤 **Démo client 4 — « la recette complète »** : le client teste toute l'application sur la version en ligne de recette et fait ses retours.

## Étape 8 — Finalisation et mise en production
- Corrections issues de la recette client
- Tests de bout en bout (Playwright) sur les parcours principaux
- Revue de sécurité, en-têtes HTTP, limitation des requêtes, sauvegardes
- Déploiement en production sur Scaleway (région Paris)

🎤 **Livraison** : fusion `staging` → `main`, version `v1.0.0`.

---

## Récapitulatif des démos client

| Démo | Après l'étape | Ce que le client voit | Comment |
|---|---|---|---|
| 1 | 1 | Identité visuelle et pages publiques | Partage d'écran depuis ton poste |
| 2 | 3 | Inscription, questionnaire, radar | Partage d'écran depuis ton poste |
| 3 | 5 | Tout l'espace du jeune | Version de recette en ligne, que le client peut tester |
| 4 | 7 | Toute l'application, côté jeune et côté admin | Version de recette en ligne |
| Livraison | 8 | La version finale | Production |
