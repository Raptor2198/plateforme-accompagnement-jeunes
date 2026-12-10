# Plateforme d'accompagnement des jeunes

Plateforme web (puis mobile) qui accompagne des jeunes dans leur projet professionnel ou entrepreneurial : bilan de compétences, objectifs, Kanban, Gantt, calendrier, documents confidentiels, rendez-vous et communauté.

Exigence principale : **sécurité et conformité RGPD**, avec un hébergement en France.

## Documentation

| Document | Contenu |
|---|---|
| [docs/conception-v1.md](docs/conception-v1.md) | Base de données, écrans de la maquette, technologies |
| [docs/schema-bdd.sql](docs/schema-bdd.sql) | Schéma PostgreSQL complet |
| [docs/feuille-de-route.md](docs/feuille-de-route.md) | Étapes de développement, points de contrôle, démos client |
| [docs/workflow-git.md](docs/workflow-git.md) | Branches, nommage, messages de commit, cycle de livraison |

## Organisation du code

```
apps/
  web/        site React + Vite + Tailwind CSS
  api/        API NestJS + Prisma
packages/
  shared/     types et validations partagés
docs/         documentation du projet
```

## Branches

- `main` : production
- `staging` : recette, version montrée au client
- `develop` : intégration
- `feature/…`, `fix/…`, `docs/…` : travail en cours

Détails dans [docs/workflow-git.md](docs/workflow-git.md).

## Prérequis

- Node.js 24 ou plus récent
- Docker Desktop (PostgreSQL et Redis en local)

Les instructions d'installation et de lancement seront complétées à la fin de l'étape 0.
