# Les aventures de Nim : Le phare des étoiles — V2

Court-métrage d'animation 3D original de Sync 30 Numérique, réalisé avec Godot 4.8. Durée : 5 min 06. Ce projet est un film linéaire, pas un jeu : aucun contrôle, aucune interface de gameplay.

## Synopsis
Le phare de Wagora s'éteint. Nim et Kovi décollent, explorent le Système solaire, traversent la ceinture d'astéroïdes et retrouvent la balise au-delà de Neptune. Ils reviennent rallumer le phare.

## Lecture dans Godot
1. Importer `project.godot` dans Godot 4.8 ou une version compatible.
2. Attendre l'import des deux modèles GLB originaux et des textures.
3. Lancer la scène principale. La piste `assets/mix.ogg` contient le doublage français, les bruitages et la musique d'origine.

## Production
- 14 séquences, durée 306 secondes, 45 répliques françaises réparties entre Nim et Kovi.
- Personnages GLB originaux Wagora animés par leurs AnimationPlayer ; déplacements, sauts, vol, gestes et animation de mâchoire approximative.
- Décors 3D, vaisseau et cockpit, reliefs, astéroïdes, planètes texturées et caméra cinématographique dynamique.
- Scénario, dialogues et horodatages : `film/scenario.json` ; sous-titres séparés : `film/dialogues-fr.srt`.
- Les dimensions, distances et temps astronomiques sont volontairement stylisés pour les besoins de l'histoire.

## Export vidéo
`bash tools/render_movie.sh` (Godot avec un affichage graphique et FFmpeg installés).
Le projet est configuré en 1280 × 720, 24 images/s pour les futurs rendus. Le MP4 V2 livré séparément utilise 768 × 432 à 20 images/s pour limiter le temps de rendu logiciel.
