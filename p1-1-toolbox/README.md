# TP `p1-1-toolbox` — Ingestion automatisée de taux de change

Collecte quotidienne des taux de change (par défaut depuis `USD`) vers `data/raw/<RUN_DATE>/rates.json`, journalisée et planifiée via `cron`.

## Structure du projet

```text
de-m01-fondations/
└── p1-1-toolbox/
    ├── fetch.sh
    ├── Makefile
    ├── README.md
    ├── .gitignore
    ├── data/raw/     # ignoré par git
    └── logs/         # ignoré par git
```

## Déroulé

1. **Dépôt et branche**
   ```bash
   gh repo create de-m01-fondations --public --clone && cd de-m01-fondations
   mkdir -p p1-1-toolbox/{data/raw,logs} && cd p1-1-toolbox
   git switch -c feature/fetch
   ```
   Ajoutez `data/` et `logs/` dans le `.gitignore` à la racine du dépôt.

2. **Script `fetch.sh`**
   * Active `set -euo pipefail`.
   * Définit `RUN_DATE="${1:-$(date +%F)}"` et `URL` (`https://api.frankfurter.dev/v1/latest?from=USD`, avec l'option `-L` sur `curl` pour suivre les redirections HTTP).
   * Télécharge dans un fichier temporaire (`mktemp`), vérifie que le fichier est non vide et valide (taille > 0, structure JSON valide via `jq`), puis effectue un `mv` atomique vers `data/raw/$RUN_DATE/rates.json`.
   * Écrit des logs horodatés dans `logs/fetch.log`.

3. **Permissions et tests**
   ```bash
   chmod +x fetch.sh
   ./fetch.sh; echo $?                               # succès -> 0
   ./fetch.sh; ls data/raw/*/                         # idempotence : un seul fichier par date
   URL=https://exemple.invalide ./fetch.sh; echo $?   # erreur -> code non nul + ERROR dans le log
   ```

4. **Lint**
   ```bash
   shellcheck fetch.sh
   ```

5. **Makefile**
   Fournit les cibles `fetch`, `lint` (`shellcheck`) et `clean`.

6. **Planification `cron`**
   Sous WSL, démarrez le service si nécessaire :
   ```bash
   sudo service cron start
   ```
   Puis ouvrez `crontab -e` et ajoutez (sur une seule ligne continue, avec le chemin absolu) :
   ```cron
   0 6 * * * cd /chemin/vers/de-m01-fondations/p1-1-toolbox && /usr/bin/make fetch >> /chemin/vers/de-m01-fondations/p1-1-toolbox/logs/cron.log 2>&1
   ```

7. **Pull Request & merge**
   ```bash
   git add . && git commit -m "feat(p1-1-toolbox): add fetch script, Makefile and cron setup"
   git push -u origin feature/fetch
   gh pr create --fill
   gh pr merge --squash
   ```

8. **Protection de `main`**
   Sur GitHub : **Settings → Branches → Add rule** → activer **Require a pull request before merging**.

## Points d'attention

* **`set -o pipefail`** : indispensable pour ne pas masquer l'échec d'une commande placée avant un pipe (`|`).
* **Écriture temporaire + `mv`** : évite de laisser un fichier incomplet ou corrompu dans `data/raw/` en cas d'erreur réseau ou de validation.
* **Redirections HTTP (`curl -L`)** : l'ancien domaine `api.frankfurter.app` redirige (`301`) vers `api.frankfurter.dev/v1/...` ; utiliser l'URL directe et `-L` évite de recevoir du HTML à la place du JSON.
* **Environnement `cron`** : `PATH` minimal et répertoire courant incertain ; privilégiez `cd <chemin_absolu>` et les chemins explicites sur une seule ligne dans `crontab -e`.
* **Fichiers générés** : `data/` et `logs/` doivent rester exclus du versioning via `.gitignore`.