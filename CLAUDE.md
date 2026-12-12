# bots-continu — boucle minute par minute des bots papier

Racine « Bots h24 » n° 3. Règles universelles : `~/.claude/CLAUDE.md`. Ce dépôt ne contient que la boucle : le code et l'état des bots sont dans des dépôts privés, ouverts avec une clé de déploiement par dépôt.

## Où ça tourne
- **GitHub Actions** : `.github/workflows/continu.yml`, déclencheur toutes les 30 min, une seule tâche à la fois. Chaque tâche dure environ 5 h 40 et passe le relais à la suivante.
- **Desk d'agents IA** (depuis le 2026-11-22) : workflow séparé `desk.yml` + `desk_continu.py`, groupe de concurrence `desk`, clé `CLE_DESK_AGENTS` (posée par `installer-cle-desk.sh`). Indépendant de `continu.yml` : l'un peut tomber sans l'autre. Passage calé sur le début de chaque minute (+2 s), sans pause (demande de Quentin, 2026-11-22) ; chaque tâche réactive `desk.yml` (compteur GitHub des 60 jours sans commit remis à zéro).
- **Page téléphone sans PC** (depuis le 2026-11-29, accord de Quentin) : `publier_bots()` copie `etat/etat.json` de bot-agents, `etat/fiches_s3.json` de strategie3 (s'il existe) et un `meta.json` dans la branche **`bots`** du dépôt desk-agents toutes les 2 min (commit orphelin écrasé, plomberie git : ni `main`, ni le desk, ni le clone ne bougent) ; le relais Cloudflare (`ville-agents/telephone`) la lit avec son jeton en lecture seule. Le checkout de desk-agents dans `continu.yml` est en `continue-on-error` et `publier_bots()` ne lève jamais : une panne de publication ne doit jamais arrêter la boucle. `chemins_s3()` ajoute `etat/fiches_s3.json` à la poussée de strategie3 seulement s'il existe (`git add` d'un chemin absent échoue en bloc). `continu.yml` fait `gh workflow enable` avant le relais (règle GitHub des 60 jours).
- **GitHub fige le code ET LES SECRETS d'une exécution à sa création** (secrets : constaté le 2026-12-10, une exécution créée avant la pose d'une clé ne la voit pas) : une modification de la boucle ne vaut qu'à partir de la prochaine exécution créée (le cron */30 ne se déclenche pas toujours : déposer `gh workflow run continu.yml --ref main` remplace l'exécution en attente sans toucher à celle en cours).
- `continu.py` : la boucle. `tour_s3.py` : un passage de Stratégie 3.0. `installer-cles.sh` : pose des clés de déploiement.
- `installer-cle-secours.sh` (2026-12-10) : Quentin y pose sa clé Groq gratuite (presse-papiers, testée, jamais affichée) en secrets `SECOURS_*`, lus par `continu.yml` et `desk.yml` dans les exécutions créées APRÈS leur pose : relais de la veille de bot-agents quand Gemini refuse.
- **Mail du matin** (depuis le 2026-12-10, demande de Quentin) : workflow séparé `matin.yml`, groupe `matin`, code dans bot-agents (`matin/`). Cinq déclencheurs couvrent l'été et l'hiver ; le premier qui tombe entre 06:40 et 11:00 (heure de Paris) prépare le mail, attend 7 h 30 et l'envoie, puis archive dans `bot-agents/etat/matin/` (marqueur `dernier.json` : les suivants s'arrêtent). Secrets `MATIN_*` posés par Quentin avec `bot-agents/matin/installer_secrets.py` (l'adresse de réception n'est écrite dans aucun fichier). Essai sans envoi : `gh workflow run matin.yml -f essai=true`. Ne touche ni `continu.yml` ni `desk.yml`.
- **Réveil du mail** (depuis le 2026-12-12) : `reveil_matin.yml`, groupe `reveil-matin`. Le 11/12, GitHub a livré les 5 passages planifiés de `matin.yml` avec ~17 h de retard (tous hors fenêtre) : pas de mail le 12. Une tâche dort jusqu'à 06:50 heure de Paris (5 h 30 au plus), lance `matin.yml` en mode normal, puis passe le relais. Un cron toutes les 6 h relance la chaîne si elle casse. Arrêter : annuler la tâche en cours. Essai : `gh workflow run reveil_matin.yml -f essai=true` (lance `matin.yml` en essai, sans relais).
- **Papier uniquement** : les machines GitHub sont aux États-Unis, où BingX est interdit.

## Règles dures
- **Ne jamais lire, écrire ni afficher une clé de déploiement ou un secret.** Le journal n'affiche que des compteurs : le garder ainsi (aucune donnée de compte ni de position dans un log).
- Ne pas casser la continuité : un seul runner actif à la fois, le relais ne doit pas laisser deux boucles en parallèle ni un trou.
- Toute modification du déclencheur ou de la boucle se teste hors production avant d'être poussée. Quentin décide de ce qui touche `continu.yml`.
- Aucune logique de stratégie ici : elle vit dans `strategie3`. Ce dépôt ne fait que l'orchestration.
- Rien de ce dépôt ne va sur Vercel.

## Définition de « terminé »
La boucle tourne sur au moins un relais complet sans trou ni doublon, le journal ne contient que des compteurs, et aucune clé n'apparaît dans un log ou un commit.
