# frugal-coding-agents

Faire travailler des agents de code (Claude Code, Codex, GitHub Copilot) en consommant beaucoup moins de quota,
pour les mêmes résultats.


## Démarrage rapide (Claude Code, macOS ou Linux, `bash` et `jq`)

```sh
git clone https://github.com/IGNF/frugal-coding-agents.git && cd frugal-coding-agents

# Mesurer d'abord : une ligne par session et par agent, les plus gourmands en tête (l'en-tête sort sur stderr)
./claude-code/stats.sh | sort -t$'\t' -k4 -n -r | head -20 | column -t -s$'\t'

# Installer la barre d'état (quota affiché), le blocage des nouveaux agents au seuil et le relais des agents
mkdir -p ~/.claude/hooks
cp claude-code/hooks/*.sh ~/.claude/hooks/
chmod +x ~/.claude/hooks/*.sh
# puis fusionner claude-code/settings.example.json dans ~/.claude/settings.json (à la main, ou :)
jq -s '.[0] * .[1]' ~/.claude/settings.json claude-code/settings.example.json > /tmp/s.json && mv /tmp/s.json ~/.claude/settings.json
```

Attention : la fusion `jq` remplace une liste `hooks.PreToolUse` existante ; si vous avez déjà des hooks, fusionnez à
la main. Le pourcentage du quota s'affiche en bas de Claude Code au tour suivant. Coller ensuite
`templates/brief-rules.md` à la fin de chaque consigne d'agent.

Codex et Copilot : voir `codex/README.md` et `copilot/README.md`.

## Le constat

Sur un projet mené avec une conversation de pilotage et des agents en parallèle, 99,7 % des jetons consommés sont de la
relecture de contexte, pas du travail produit (cumul d'octobre à décembre 2026, relevé par la commande `/stats` de Claude Code) :

| Poste | Jetons |
| --- | --- |
| Contexte relu depuis le cache | 20,9 milliards |
| Contexte écrit dans le cache | 253 millions |
| Texte produit par le modèle | 55,5 millions |

## Pourquoi

À chaque tour, un agent relit toute sa conversation : consignes, fichiers lus, sorties de commandes. Si chaque tour
ajoute à peu près la même quantité de contexte, la relecture d'un agent de n tours vaut environ c · n² / 2. Un agent de
300 commandes relit donc environ 3 fois plus que trois agents de 100 commandes qui font le même travail. Ce qui coûte,
c'est la durée de vie d'un contexte, pas le nombre de jetons écrits. Le principe vaut pour tout agent qui relit son
historique à chaque tour, quel que soit le modèle.

### Avec et sans, en un coup d'œil

![Ce que l'agent relit à chaque échange, avec et sans relais](images/relais.png)

À chaque échange, l'agent relit tout son contexte : la consommation, c'est la surface sous la courbe. Sans règle, un
seul agent fait tout le travail et son contexte grossit jusqu'au bout. Avec la méthode, le même travail est fait par
trois agents qui se passent le relais : chacun repart d'un contexte court.

```mermaid
xychart-beta
    title "Contexte relu à chaque échange (milliers de jetons)"
    x-axis "Échanges" [0, 40, 80, 120, 160, 200, 240, 280, 320, 360, 400, 440, 480]
    y-axis "Milliers de jetons" 0 --> 520
    line [20, 60, 100, 140, 180, 220, 260, 300, 340, 380, 420, 460, 500]
    line [20, 60, 100, 140, 20, 60, 100, 140, 20, 60, 100, 140, 20]
```

Ligne haute : sans règle, un agent de 480 échanges (surface : environ 130 millions de jetons relus). Ligne en dents de
scie : avec relais tous les 160 échanges (environ 48 millions), soit 2,7 fois moins pour le même travail. Les pentes
sont celles mesurées sur les agents du tableau « Mesurer » ; la note de relais et la consigne relues au départ de
chaque agent sont comprises dans les 20 000 jetons de départ.

## La méthode

| Règle | Ce qu'on fait | Gain attendu |
| --- | --- | --- |
| Agents courts avec relais | Après environ 120 commandes, l'agent enregistre son travail, écrit une note de relais (60 lignes au plus) et s'arrête ; un agent neuf repart de cette note | relecture divisée par 2 à 3 sur les grosses tâches |
| Sorties courtes | Les longues sorties partent dans un fichier ; on ne lit que la fin ou les erreurs | des dizaines de milliers de jetons en moins à chaque tour |
| Vérifier petit en cours de route | Un module à la fois ; la vérification complète une seule fois, à la fin | moins de sorties, moins de tours |
| Lire par plages | Les longs fichiers lus par plages de lignes | contexte plus petit dès le départ |
| Consigne avec liste de vérifications | Les défauts trouvés en relecture sur les tâches précédentes sont listés dans la consigne | moins d'allers-retours de correction |
| Coordinateur sobre | Peu de tours de suivi, pas de sondage en boucle ; une session neuve chaque matin, reprise depuis le plan et les notes de relais | la session qui coordonne ne grossit plus indéfiniment |
| Modèle adapté | Un modèle plus léger pour le mécanique (fusion, correction de CI) | coût par jeton plus bas, pas moins de jetons |

À éviter : reprendre un vieil agent pour une petite correction. Il relit tout son passé à chaque tour ; un agent neuf
avec une consigne de dix lignes coûte beaucoup moins.

Les gains sont estimés à partir de la formule, pas encore mesurés à travail égal. En dessous d'environ 50
commandes, le relais coûte plus qu'il ne rapporte.

## Selon l'outil

- [`claude-code/`](claude-code/) : réglages, barre d'état et blocage des nouveaux agents à un seuil de quota.
- [`codex/`](codex/) : `AGENTS.md`, `config.toml`, plafond de sous-agents ; pas de blocage au quota.
- [`copilot/`](copilot/) : instructions, agent personnalisé, limite de session de Copilot CLI ; facturation en crédits
  depuis juin 2026.

Les règles à coller dans chaque consigne d'agent et le modèle de note de relais sont dans `templates/`, communs à tous les
outils. Un levier qu'un outil n'offre pas est dit comme tel dans son dossier.

## Claude Code (détail)

Dans `claude-code/` :

- `settings.example.json` : à fusionner dans `~/.claude/settings.json` (sorties au-delà de 8 000 caractères envoyées dans
  un fichier, barre d'état, blocage des nouveaux agents) ;
- `hooks/statusline.sh` : la barre d'état ; elle enregistre son entrée dans `~/.claude/statusline-input.json`, qui porte
  le pourcentage du quota de la semaine (`rate_limits.seven_day.used_percentage`) et des 5 heures, et l'affiche ;
- `hooks/relay-guard.sh` : la règle du relais appliquée automatiquement aux agents (la conversation principale n'est
  pas comptée). À 100 commandes, il rappelle à l'agent de préparer sa note ; à partir de 120, il lui demande après chaque
  commande de s'arrêter au prochain point cohérent ; au-delà de 140, il refuse toute commande sauf écrire un fichier et
  rendre la main (`RELAY_WARN`, `RELAY_STOP`, `RELAY_GRACE` pour changer les seuils). Testé avec de vrais agents (seuils
  abaissés) : prévenu dans sa consigne (`templates/brief-rules.md`), l'agent s'arrête à la limite et écrit sa note ; sans
  cette phrase, il ignore les messages, qu'il prend pour des instructions venues d'un outil, et c'est le refus qui
  l'arrête. Des commandes lancées en rafale peuvent être refusées un peu avant la limite ;
- `hooks/quota-guard.sh` : refuse tout nouvel agent au-delà d'un seuil qui monte à l'approche du renouvellement
  hebdomadaire (80 % jusqu'à 44 h avant, 90 % jusqu'à 20 h avant, 98 % ensuite ; `QUOTA_CAP` impose un seuil fixe) ; le
  travail déjà lancé continue.

Copier les deux scripts dans `~/.claude/hooks/` et les rendre exécutables (`chmod +x`). Ils demandent `jq`.


## Autres outils

La méthode ne dépend d'aucun outil ; seuls les réglages des dossiers lui sont propres. Les adaptations pour d'autres
agents de code sont bienvenues, dans un dossier à leur nom.

## Mesurer

`claude-code/stats.sh` lit les journaux de Claude Code (`~/.claude/projects/`) et sort une ligne par session et par
agent. À comparer avant et après la méthode, sur des tâches de taille voisine.

Trois mots suffisent pour lire les chiffres :

- **échange** : un aller-retour avec le modèle (il lit, puis répond ou lance une commande) ;
- **contexte** : tout ce que le modèle a sous les yeux à cet échange (consignes, fichiers lus, sorties de commandes,
  conversation passée), compté en jetons (un jeton ≈ ¾ de mot) ;
- **relu** : la somme des contextes de tous les échanges. C'est ce qui consomme le quota, bien plus que ce que le
  modèle écrit.

Premiers chiffres, réels, sortis de ce script sur un projet de développement (décembre 2026) :

| Type de session | Échanges | Contexte à la fin | Relu au total | Relu à chaque échange, en moyenne | Écrit par le modèle |
| --- | --- | --- | --- | --- | --- |
| Une conversation gardée ouverte plusieurs jours pour piloter le travail | 17 900 | 967 000 jetons | 7,5 milliards de jetons | 415 000 jetons | 14,6 millions de jetons |
| Un agent chargé d'une grosse tâche, sans règle | 490 | 508 000 jetons | 159 millions de jetons | 324 000 jetons | 371 000 jetons |
| Un agent chargé d'une tâche comparable, arrêté vers 120 commandes avec une note de relais | 190 | 264 000 jetons | 36 millions de jetons | 189 000 jetons | 138 000 jetons |

Ce qu'on en tire :

- le modèle relit 300 à 500 fois plus qu'il n'écrit ;
- plus une conversation dure, plus chaque échange coûte : la conversation de pilotage relit près d'un million de jetons
  à chaque message, même pour répondre « oui » ;
- la plus grosse économie est donc de repartir d'une conversation neuve souvent (chaque jour, ou à chaque tâche), en
  lui donnant une note de reprise courte plutôt que tout l'historique.

Réserve : les tâches comparées ne sont pas identiques ; une mesure à travail égal reste à faire.
