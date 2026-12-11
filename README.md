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
- **P** or **Escape** pauses and resumes.
- **F11** switches between full screen and a large window sized to the current monitor.


## Artwork

`assets/` contains the game's original RGBA pixel art. `tools/generate_art.py` reproduces it with Python 3 and the standard library.

The game renders at 960 × 540. The explorer sheet uses 112 × 112 cells, with one row each for the run, jump, slide, and stumble. The chase spirit uses eight 184 × 152 cells. The coin and fire each use six frames.
