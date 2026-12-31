# Les aventures de Nim dans le système solaire

**Sync 30 Numérique — court-métrage d'animation 3D, version 1.0**

Durée : **5 min 09 s (309 secondes)**. Film linéaire en 13 séquences, sans commandes de jeu, sans APK. Deux personnages originaux de WAGORA : Nim et Kovi. Musique instrumentale originale, dialogues écrits en français affichés à l'écran.

## Lecture et export

1. Ouvrir `project.godot` avec Godot 4.8, laisser importer les ressources.
2. Appuyer sur F6/F5 (scène principale) : le film démarre et s'arrête automatiquement.
3. Pour un export vidéo avec FFmpeg et Godot installés, exécuter `bash tools/render_movie.sh` (720p et 24 i/s par défaut). Le MP4 est créé dans `render/`.

Le film utilise un monde et des personnages 3D rendus dans Godot, une caméra cinématique, les animations originales GLB, des surfaces procédurales, des anneaux, des satellites, des astéroïdes et un éclairage dynamique. Le montage alterne plans de présentation et plans rapprochés. Taille et distances des astres volontairement non à l'échelle ; les surfaces sont des interprétations stylisées et non des photographies scientifiques.

## Actifs réutilisés

Les deux GLB viennent du dépôt de l'auteur `Chasmet/Wagora-`, sans changement de leurs octets ni de leurs 16 animations chacun :
- `assets/glb/characters/WAGORA-Kovi-animated.glb` → `assets/Kovi.glb`
- `assets/glb/creatures/WAGORA-Nim-animated.glb` → `assets/Nim.glb`

La musique est une composition instrumentale originale. Les dialogues sont sous-titrés ; aucun doublage vocal n'est inclus dans cette version.

## Timeline

| Temps | Séquence |
|---|---|
| 00:00 | Départ |
| 00:22 | Soleil |
| 00:46 | Mercure |
| 01:09 | Vénus |
| 01:32 | Terre et Lune |
| 02:03 | Mars |
| 02:27 | Ceinture d'astéroïdes |
| 02:47 | Jupiter |
| 03:13 | Saturne |
| 03:40 | Uranus |
| 04:03 | Neptune |
| 04:27 | Pluton |
| 04:47 | Retour |
| 05:09 | Fin |

`film/chapitres.json` contient le découpage et les dialogues ; `film/dialogues-fr.srt` permet une adaptation ultérieure. `film/texture_gen.py` reproduit les illustrations des planètes si Python, Pillow et NumPy sont installés.
