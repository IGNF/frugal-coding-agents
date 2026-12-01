# Consignes de consommation

À placer dans `AGENTS.md` à la racine du dépôt (ou dans `~/.codex/AGENTS.md` pour tous les dépôts). Codex ne lit que les
premiers 32 Kio de l'ensemble des fichiers `AGENTS.md` (`project_doc_max_bytes`) : garder ce fichier court.

- Rediriger les builds et les tests vers un fichier ; lire seulement la fin ou les lignes d'erreur.
- Vérifier un module ou un fichier de tests à la fois ; la vérification complète une seule fois, à la fin.
- Lire les fichiers par plages de lignes, jamais en entier s'ils sont longs.
- Ne pas relancer une commande longue pour en voir une autre partie : relire le fichier de sortie.
- Après environ 120 commandes : enregistrer le travail (commit), écrire une note de relais d'au plus 60 lignes
  (modèle : `templates/handoff.md`), puis s'arrêter. Une nouvelle session repart de cette note.
- Si la tâche a une liste de vérifications dans sa consigne, la suivre avant de rendre la main.
