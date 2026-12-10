# Organisation Git du projet

## Les branches

```
main        ●────────────────────────●──────────────  production (ce qui est livré)
             \                      /
staging       ●──────────●─────────●──────────────── recette : version testée, montrée au client
               \        /         /
develop         ●──●──●──●──●──●──●───────────────── intégration : le travail validé de l'équipe
                 \   /    \   /
feature/…         ●─●      ●─●                       une fonctionnalité = une branche
```

| Branche | Rôle | Qui y écrit | Règle |
|---|---|---|---|
| `main` | **Production.** Ce qui tourne chez le client. | Uniquement par fusion depuis `staging` | Jamais de commit direct. Chaque fusion reçoit un numéro de version (`v0.1.0`, `v0.2.0`…) |
| `staging` | **Recette.** La version stable qu'on teste à fond et qu'on montre au client. | Uniquement par fusion depuis `develop`, à la fin de chaque étape | Jamais de commit direct |
| `develop` | **Intégration.** Rassemble les fonctionnalités terminées. | Par fusion des branches de travail | Doit toujours compiler et passer les tests |
| `feature/…` | Une fonctionnalité en cours | Toi / moi | Créée depuis `develop`, supprimée après fusion |
| `fix/…` | Correction d'un bug | Toi / moi | Créée depuis `develop` (ou depuis `main` si urgence en production) |
| `docs/…` | Documentation seule | Toi / moi | Créée depuis `develop` |

## Nommage des branches

`<type>/<etape>-<sujet-court>`, en minuscules et avec des tirets :

- `feature/e1-design-system`
- `feature/e2-inscription-connexion`
- `fix/e2-mot-de-passe-oublie`
- `docs/organisation-projet`

## Messages de commit

Préfixe conventionnel + partie concernée + **phrase qui dit concrètement ce qui change**, en français :

- `feat(web): ajout de la page d'inscription avec les cases de consentement RGPD`
- `fix(api): le verrouillage du compte se déclenche bien après 5 échecs de connexion`
- `test(api): tests de l'inscription (email déjà utilisé, mot de passe trop court)`
- `docs: feuille de route des étapes et des démos client`

Préfixes : `feat` (fonctionnalité), `fix` (correction), `test`, `docs`, `refactor` (réorganisation sans changement de comportement), `chore` (outillage, dépendances).

## Le cycle d'une fonctionnalité

1. Créer la branche depuis `develop` : `git switch -c feature/e2-inscription-connexion develop`
2. Coder par **petits commits**, chacun vérifié (compilation + tests), et **pousser après chaque commit**.
3. Quand la fonctionnalité est finie : tests automatiques + **point de contrôle visuel** (tu regardes l'appli dans l'aperçu).
4. Fusion dans `develop` (`git merge --no-ff`, pour garder la trace de la branche), push, puis suppression de la branche.

## Le cycle d'une étape

1. Toutes les fonctionnalités de l'étape sont dans `develop`.
2. `develop` est fusionnée dans `staging` → **recette** : on teste tout le parcours, sur des données de démonstration.
3. Si l'étape prévoit une **démo client**, elle se fait depuis `staging`.
4. Après validation, `staging` est fusionnée dans `main` et on pose une étiquette de version : `git tag v0.2.0`.

## Sécurité (dépôt public)

- Jamais de secret dans Git : mots de passe, clés d'API, `.env`. Seul `.env.example` (sans valeurs réelles) est commité.
- Jamais de vraies données de jeunes, même en recette : uniquement des données de démonstration inventées.
