# Consignes de consommation

À placer dans `.github/copilot-instructions.md`. Ce fichier est envoyé à chaque exécution : le garder court. Les mêmes
lignes peuvent aller dans un `AGENTS.md` à la racine.

- Rediriger les builds et les tests vers un fichier ; lire seulement la fin ou les lignes d'erreur.
- Vérifier un module ou un fichier de tests à la fois ; la vérification complète une seule fois, à la fin.
- Lire les fichiers par plages de lignes, jamais en entier s'ils sont longs.
- Après environ 120 commandes : enregistrer le travail (commit), écrire une note de relais d'au plus 60 lignes
  (modèle : `templates/handoff.md`), puis s'arrêter. Une nouvelle conversation repart de cette note.
- Commandes de build, de test et de lint du dépôt : <à remplir>. Pièges connus : <à remplir>.
