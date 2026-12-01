# Mise en place avec GitHub Copilot

Les principes de la méthode sont dans le [README racine](../README.md). Cette page couvre le mode agent de Copilot dans
VS Code et l'agent de codage de GitHub (cloud agent), et dit ce que Copilot permet ou non. Les réglages cités sont ceux
que la documentation montre ; chacun renvoie à sa page.

## La facturation a changé

Depuis le 1er juin 2026, Copilot ne compte plus des « requêtes premium » mais des crédits (1 crédit = 0,01 USD), en
fonction du modèle et des jetons consommés : entrée, sortie et entrée en cache. Les plans annuels Pro et Pro+ gardent la
facturation par requêtes jusqu'à leur échéance. Les complétions de code et les suggestions de modification suivante ne
consomment pas de crédits. Sources : [facturation individuelle](https://docs.github.com/en/copilot/concepts/billing/usage-based-billing-for-individuals),
[facturation des organisations](https://docs.github.com/en/copilot/concepts/billing/usage-based-billing-for-organizations-and-enterprises),
[ancien régime par requêtes](https://docs.github.com/en/copilot/concepts/billing/copilot-requests).

Conséquence pour la méthode :

- Au régime par jetons (cas général), la méthode s'applique telle quelle : un contexte long est relu à chaque tour et se
  paie. Les jetons en cache coûtent environ 10 % du prix d'entrée normal, mais le cache expire après inactivité (1 heure
  pour la plupart des modèles, 24 heures pour les modèles OpenAI) : ne pas reprendre une vieille session après une
  longue pause, en commencer une nouvelle ou faire un `/compact` d'abord. Ne pas changer de modèle, d'effort ni d'outils
  en cours de session, car cela reconstruit le cache. Source : [Optimiser son usage](https://docs.github.com/en/copilot/tutorials/optimize-ai-usage).
- Au régime par requêtes (plans annuels restés sur l'ancien système) : seuls vos messages comptent, pas les appels
  d'outils ; en mode agent de l'IDE c'est une requête par message, multipliée par le coefficient du modèle ; pour
  l'agent de codage c'est une requête par session, plus une par commentaire de pilotage en cours de session. La méthode
  devient : moins de messages mais mieux préparés (consigne complète, fichiers et erreurs donnés d'emblée, condition
  d'arrêt), un modèle de coefficient bas pour le mécanique, une conversation neuve plutôt qu'une longue. Les
  coefficients par modèle sont dans la page « Model multipliers for annual plans on request-based billing (legacy) »,
  liée depuis la page des requêtes ; ils ne sont pas repris ici.

## Fichiers

Le dossier `github/` reproduit le `.github/` d'un dépôt :

- `github/copilot-instructions.md` : les règles de consommation ; à copier en `.github/copilot-instructions.md`. Un
  `AGENTS.md` à la racine fonctionne aussi pour les agents ; `CLAUDE.md` ou `GEMINI.md` à la racine sont admis à défaut.
- `github/agents/mecanique.agent.md` : un agent personnalisé qui fixe un modèle plus léger pour le mécanique (propriété
  `model` du fichier). L'emplacement `.github/agents/` est le chemin habituel mais la page de référence consultée ne le
  donne pas : à vérifier dans votre version. Si `model` n'est pas renseigné, l'agent hérite du modèle par défaut.
- `github/prompts/relais.prompt.md` : un fichier de prompt qui demande la note de relais (`/relais` dans le chat). Les
  fichiers de prompt ne tournent que dans la session « Local » de VS Code, qui sera retirée en février 2027 ; la
  documentation conseille de passer aux skills.
- Le modèle de note de relais reste `../templates/handoff.md`.

Fichiers d'instructions par chemin : `.github/instructions/NOM.instructions.md` avec un en-tête `applyTo` (globs) ;
`excludeAgent` en exclut `code-review` ou `cloud-agent`. Sur GitHub.com ils ne sont lus que par l'agent de codage et la
revue de code. Utile pour ne charger les règles d'un langage que là où elles servent.
[Instructions du dépôt](https://docs.github.com/en/copilot/how-tos/configure-custom-instructions/add-repository-instructions),
[Instructions dans VS Code](https://code.visualstudio.com/docs/copilot/customization/custom-instructions),
[Prompts](https://code.visualstudio.com/docs/copilot/customization/prompt-files),
[Agents personnalisés](https://docs.github.com/en/copilot/reference/custom-agents-configuration).

## Ce que Copilot permet

| Levier de la méthode | Dans Copilot |
| --- | --- |
| Règles permanentes | `.github/copilot-instructions.md`, `AGENTS.md`, `.github/instructions/*.instructions.md` ; la doc recommande un fichier court et précis, avec les commandes de build, de test et de lint |
| Nouvelle conversation plutôt que longue | VS Code : nouvelle session de chat. Copilot CLI : `/new`, `/clear`, `/compact` (avec un sujet possible : `/compact focus on ...`), `/context` pour voir la taille |
| Modèle adapté | sélecteur de modèle ; `model` dans un agent personnalisé ou un fichier de prompt ; sélection automatique du modèle (remise de 10 % sur les forfaits payants, d'après la page de facturation) ; sous-agents sur un modèle plus léger |
| Contexte maigre | fermer les onglets inutiles et détacher les fichiers (ils comptent en entrée), n'activer que les jeux d'outils nécessaires |
| Retours rapides à l'agent | tests, linters et analyses de sécurité donnent un pass/fail après chaque changement, ce qui réduit les reprises |
| Plafond par session | Copilot CLI uniquement : `/limits set max-ai-credits NOMBRE`, ou `--max-ai-credits` avec `copilot -p` (aperçu public, CLI 1.0.66 ou plus) ; le SDK a `maxAiCredits`. Limite souple : une réponse en cours peut la dépasser. [Limite de session](https://docs.github.com/en/copilot/how-tos/copilot-cli/use-copilot-cli/set-session-limit) |
| Lecture de l'usage | page « AI usage » de https://github.com/settings/billing (par fonction et par modèle), rapports d'usage téléchargeables ; dans Copilot CLI `/chronicle cost-tips` |
| Budget | budget de dépenses supplémentaires en USD ([budgets](https://docs.github.com/en/billing/how-tos/set-up-budgets)) |

## Ce que Copilot ne permet pas (d'après la documentation consultée)

- Le relais automatique passe par les hooks (Copilot CLI, mode agent de VS Code, agent de codage) :
  `hooks/relay.json` appelle `hooks/relay-guard.sh` à la racine du dépôt (voir le README racine). Testé sur Copilot CLI
  1.0.117. Pour l'agent de codage, le hook doit être dans le dépôt (`.github/hooks/`), et une session dure 59 minutes
  au plus. [Référence des hooks](https://docs.github.com/en/copilot/reference/hooks-reference)
- Pas de hook qui bloque le lancement d'un agent à un seuil de quota : les seuls freins sont les budgets (côté compte) et
  la limite de session de Copilot CLI.
- Pas de limite de session pour le mode agent de VS Code ni pour l'agent de codage : elle n'existe que dans Copilot CLI
  et le SDK.
- Lecture de l'usage : Copilot CLI enregistre les jetons et les crédits de chaque requête dans
  `~/.copilot/session-state/<session>/events.jsonl`, que lit `stats.sh` ; pour le reste, la page de facturation
  (interface web ou rapport téléchargé).
- Pas de réglage documenté pour borner la taille des sorties de commandes dans l'IDE : garder la règle « sortie dans un
  fichier » dans les consignes.

## Réglages VS Code

Les réglages `chat.useAgentsMdFile` (lit le `AGENTS.md` de la racine) et `chat.useNestedAgentsMdFiles` (expérimental) sont
documentés pour la session « Local », qui sera retirée en février 2027 ; les autres sessions lisent
`.github/copilot-instructions.md` et `AGENTS.md` selon leur propre configuration.
[Référence](https://code.visualstudio.com/docs/agents/reference/custom-instructions-reference)
