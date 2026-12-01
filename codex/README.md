# Mise en place avec Codex (Codex CLI)

Les principes de la méthode sont dans le [README racine](../README.md). Cette page dit ce que Codex permet, et ce qu'il
ne permet pas. Les réglages ci-dessous sont ceux que la documentation officielle montre ; chacun renvoie à sa page. Les
valeurs numériques des exemples sont des points de départ, pas des mesures.

## Fichiers

- `AGENTS.example.md` : les règles de consommation, à copier dans `AGENTS.md` (racine du dépôt) ou dans
  `~/.codex/AGENTS.md`.
- `config.example.toml` : à fusionner dans `~/.codex/config.toml` (ou `.codex/config.toml` d'un dépôt).
- `hooks/spawn-guard.sh` : plafonne le nombre de sous-agents lancés dans une session ; à copier dans `~/.codex/hooks/`
  et à rendre exécutable (`chmod +x`). Demande `jq`.
- Le modèle de note de relais reste `../templates/handoff.md`.

## Ce que Codex permet

| Levier de la méthode | Dans Codex | Doc |
| --- | --- | --- |
| Consigne et règles permanentes | `AGENTS.md` : global (`~/.codex`), puis du dépôt jusqu'au dossier courant, concaténés ; limite 32 Kio (`project_doc_max_bytes`) ; `AGENTS.override.md` et `project_doc_fallback_filenames` possibles | [AGENTS.md](https://developers.openai.com/codex/guides/agents-md) |
| Sorties courtes | `tool_output_token_limit` : plafond en jetons de chaque sortie d'outil gardée dans l'historique. Pour un serveur MCP, `mcp_servers.<id>.tools.<outil>.output_token_limit`. Les longues sorties redirigées vers un fichier restent une règle de consigne | [Référence de config](https://developers.openai.com/codex/config-reference) |
| Nouvelle session plutôt que longue | `/new` (nouveau chat dans la même session du terminal), `/clear`, `/resume`, `/fork` ; `codex resume` et `codex fork` en ligne de commande | [Commandes](https://developers.openai.com/codex/cli/slash-commands) |
| Compactage | `/compact` à la main ; `model_auto_compact_token_limit` pour un seuil automatique ; `model_post_turn_compact_threshold_percent` | [Commandes](https://developers.openai.com/codex/cli/slash-commands), [Référence de config](https://developers.openai.com/codex/config-reference) |
| Modèle plus léger pour le mécanique | `model` et `model_reasoning_effort` (ou `/model`) ; pour les sous-agents `agents.default_subagent_model` et `agents.default_subagent_reasoning_effort` ; profils : fichier `$CODEX_HOME/<nom>.config.toml` choisi par `--profile <nom>` | [Référence de config](https://developers.openai.com/codex/config-reference) |
| Peu d'agents en parallèle | `agents.max_concurrent_threads_per_session` (alias ancien `agents.max_threads`) ; `agents.enabled = false` coupe les outils multi-agents | [Référence de config](https://developers.openai.com/codex/config-reference) |
| Lecture de l'usage | `/status` : modèle, politique d'approbation, usage des jetons de la session ; `/usage` : usage du compte (quotas, renouvellements) ; `/statusline` : pied de page configurable (`tui.status_line`), qui peut afficher les limites | [Commandes](https://developers.openai.com/codex/cli/slash-commands) |
| Blocage d'une action avant exécution | Hooks `PreToolUse` (dans `config.toml` ou `hooks.json`) : refus par JSON `permissionDecision: "deny"` ou code de sortie 2. Le filtre `spawn_agent` (alias `Agent`) vise le lancement d'un sous-agent | [Hooks](https://developers.openai.com/codex/hooks) |
| Prévenir qu'un agent a fini | `notify` (commande qui reçoit un JSON) | [Référence de config](https://developers.openai.com/codex/config-reference) |

## Relais automatique

`hooks.example.json` branche `hooks/relay-guard.sh` (à la racine du dépôt) sur `PreToolUse` et `PostToolUse` ; Codex
demande d'approuver les hooks dans `/hooks` avant de les exécuter. Les hooks d'outils de Codex ne disent pas si l'appel
vient d'un sous-agent : le compte se fait par session. Testé sans modèle seulement (`hooks/test-relay.sh`).
[Hooks](https://learn.chatgpt.com/docs/hooks)

## Ce que Codex ne permet pas (d'après la documentation)

- Pas de blocage à un seuil de quota : l'entrée d'un hook `PreToolUse` ne contient ni limite ni usage (les jetons
  n'apparaissent que dans l'événement `PostModelRequest`). `hooks/spawn-guard.sh` plafonne seulement le nombre de
  sous-agents par session ; il ne sait rien du quota restant.
- Lecture de l'usage : `stats.sh` lit les jetons des événements `token_count` des fichiers de session
  (`~/.codex/sessions/**/rollout-*.jsonl`) ; ce format n'est pas documenté et peut changer d'une version à l'autre. La barre d'état de
  Claude Code qui écrit son entrée dans un fichier n'a donc pas d'équivalent documenté. Les identifiants des éléments de
  `tui.status_line` ne sont pas repris ici : choisir ses éléments avec `/statusline`.
- Effet de `tool_output_token_limit` non précisé : la page de référence le décrit comme le budget de stockage de chaque
  sortie d'outil dans l'historique, sans dire s'il couvre les commandes shell. Mesurer sur une sortie longue et garder la
  règle « sortie dans un fichier ».
- Pas de clé `max_depth` pour les sous-agents dans la page de référence consultée.

## Remarque sur les liens

Les pages `developers.openai.com/codex/...` sont redirigées vers `learn.chatgpt.com/docs/...` ; le contenu est le même.
