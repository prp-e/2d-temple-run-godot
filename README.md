# Mystery of Amazonia

An original side-scrolling pixel-art endless runner. An explorer flees a flame-crowned jungle demon while collecting gold along the trail.

[Download the game](https://github.com/prp-e/2d-temple-run-godot/releases/latest) • [Official game page](https://prp-e.github.io/2d-temple-run-godot/)

## Play

Import `project.godot` in Godot 4.7 and press **F6** with the main scene open or **F5** from the editor.

From a terminal, run:

```sh
godot --path ~/w/2d-temple-run-godot --editor
```

- Use the arrow keys and **Enter**, or click, to select **Start Run**, **Options**, or **Quit Game**. Options contains Motion and Display.
- **Space** jumps over logs and fire.
- **Down Arrow** slides under ropes while held.
- **P** or **Escape** opens the pause menu. Use the arrow keys and **Enter**, or click **Resume**, **Back To Main Menu**, or **Quit Game**.
- **M** or the pause menu switches between Reduced Motion and Full Motion. Reduced Motion holds the distant scenery still. The runner advances along a low-contrast trail, with a gently following camera.
- **F11** switches between full screen and a large window sized to the current monitor.

The first minute teaches jumps and slides with harmless practice collisions. After that, the trail speeds up, obstacle gaps shrink, and the demon falls farther behind as you build a lead. Each hit brings it closer, and the third ends the run. Gold counts toward the run total. The game stores your best distance locally. A full day takes 4 minutes of active play, with the darkest point halfway through. Seven jungle backdrops rotate in order and blend into one another at dawn. The landscape returns to the kapok grove on Day 8 while the chase keeps going. The sky, three jungle layers, and ground scroll at different rates.

## Artwork

The game uses a 1920 × 1080 reference canvas and starts in full screen. The forest backdrop, trail, and foreground foliage scroll at different rates.

The approved jungle art and demon are integrated as PNG textures in `assets/ember/`. The explorer uses a 4 × 4 atlas for the run, jump, slide, and stumble. The demon uses eight sprint poses.

The source sprite and prop atlases live in `art_source/`. Run `godot --headless --path . --script res://tools/pack_ember_art.gd` to rebuild the aligned gameplay textures.


## Sound credits

- The title and gameplay theme is **Moonlit Rainforest Chase**, supplied by the project owner. The [original MP3](art_source/Moonlit%20Rainforest%20Chase.mp3) is preserved. The game uses a beat-aligned, crossfaded [Vorbis loop](assets/audio/moonlit_rainforest_chase.ogg).

- Coin pickups use a trimmed recording from [Coin Drop](https://opengameart.org/content/coin-drop) by Vinrax, [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
- Running, takeoff, and sliding use leaf and gravel recordings from [Different steps on wood, stone, leaves, gravel and mud](https://opengameart.org/content/different-steps-on-wood-stone-leaves-gravel-and-mud) by TinyWorlds, [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
- Landing and impact use [Jump Landing Sound](https://opengameart.org/content/jump-landing-sound) by MentalSanityOff, [CC0](https://creativecommons.org/publicdomain/zero/1.0/). The impact plays at a lower pitch.
- Nearby fire uses [Fire Crackling](https://opengameart.org/content/fire-crackling) by AntumDeluge, [CC0](https://creativecommons.org/publicdomain/zero/1.0/).
