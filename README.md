# Emberbound

An original side-scrolling pixel-art endless runner. An explorer flees a flame-crowned jungle demon while collecting gold along the trail.

## Play

Import `project.godot` in Godot 4.7 and press **F6** with the main scene open or **F5** from the editor.

From a terminal, run:

```sh
godot --path ~/w/2d-temple-run-godot --editor
```

- **Enter** starts a run, resumes after pausing, or starts over.
- **Space** jumps over logs and fire.
- **Down Arrow** slides under ropes while held.
- **P** or **Escape** opens the pause menu. Use the arrow keys and **Enter**, or click **Resume**, **Back To Main Menu**, or **Quit Game**.
- **M** or the pause menu switches between Reduced Motion and Full Motion. Reduced Motion is on by default and holds the scenery still.
- **F11** switches between full screen and a large window sized to the current monitor.


## Artwork

The game uses a 1920 × 1080 reference canvas and starts in full screen. The forest backdrop, trail, and foreground foliage scroll at different rates.

The approved jungle art and demon are integrated as PNG textures in `assets/ember/`. The explorer uses a 4 × 4 atlas for the run, jump, slide, and stumble. The demon uses eight sprint poses.

The source sprite and prop atlases live in `art_source/`. Run `godot --headless --path . --script res://tools/pack_ember_art.gd` to rebuild the aligned gameplay textures.


## Sound credits

- Coin pickup uses [Picked Coin Echo](https://opengameart.org/content/picked-coin-echo) by NenadSimic, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
- Jump uses jump_04.wav from [Platformer Jumping Sounds](https://opengameart.org/content/platformer-jumping-sounds) by dklon, [CC BY 3.0](https://creativecommons.org/licenses/by/3.0/).
- Landing and impact use [Jump Landing Sound](https://opengameart.org/content/jump-landing-sound) by MentalSanityOff, [CC0](https://creativecommons.org/publicdomain/zero/1.0/). The impact plays at a lower pitch.
- Nearby fire uses [Fire Crackling](https://opengameart.org/content/fire-crackling) by AntumDeluge, [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
