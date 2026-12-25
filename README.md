# Mountain World

A trekking and survival game about leaving the modern road and learning to live with a mountain.

Prototype 1 is a short solo slice in **Anira**, a fictional Himalayan-style valley. A jeep dies on a wet road, and
the player walks a forest path to a cave, keeps a fire through a storm, and reaches a viewpoint in the morning.

## Play it

The browser build is in `web/`. Serve that folder and open `index.html`. Use a keyboard and mouse. Click Start, then move the mouse to look. You begin seated in the jeep: press E to get out, choose what to carry, then walk with W A S D.

From Godot:

1. Install [Godot 4](https://godotengine.org/download) (built and tested with 4.7.1).
2. In Godot, choose Import, pick `game/project.godot`, then press F5.

| Key | Does |
| --- | --- |
| W A S D, mouse | Walk, look |
| Shift, Ctrl | Hurry, crouch |
| E | Look closer, use, talk |
| F | Build a fire |
| C (hold) | Compass |
| Q (hold) | Stand still and listen |
| Tab, J | Pack, journal |
| Esc | Pause, options, change keys |
| Controller | Left stick walk, right stick look, A use, X fire, LB listen, RB compass, Y journal, Start pause |

The game saves when you rest, in the jeep or in the cave.

## Check it

Run these from the `game` folder after changing rules or pack data. Open the project in Godot once first, or run `godot --headless --import`.

```text
godot --headless --script tests/rules_test.gd                      rules and pack data
godot --headless --fixed-fps 30 --script tests/scene_test.gd       screens, saving, recovery
godot --headless --fixed-fps 30 --script tests/playthrough.gd      a scripted player walks the whole slice
```

## How it is laid out

```text
game/
  main.gd        connects rules, world and screens
  core/          session, player, settings, pack loading
  systems/       body, pack weight, fire, weather, journal
  world/         terrain, structures, light, rain, generated sound
  ui/            every screen
  packs/anira/   all names, text, tuning and map data
  tests/
docs/
```

Nothing in the core folders names an Anira item, place or person. A new mountain is a new folder in `game/packs/`.

## Documents

- [Review](docs/REVIEW.md): what was wrong in the design, what changed, and what is still open
- [Prototype 1 document](docs/PROTOTYPE.md): what the first playable version includes, excludes, and how it is judged
- [Mountain pack format](docs/MOUNTAIN_PACK_FORMAT.md): template and data fields for a new mountain
- [Anira pack](docs/packs/anira.md): filled Pack 1 content

Fonts: Alegreya and Alegreya Sans, under the SIL Open Font License (`game/fonts/`).
