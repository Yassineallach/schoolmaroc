# The Glazier

The playable hero, built in Blender 5.3 from the paper-craft reference sheet. Godot skips this folder.

| File | What it is |
| --- | --- |
| `THE_GLAZIER.blend` | The character to edit: separate meshes, one material for each paper, rig, 14 actions, studio, cameras. Its `READ_ME` text explains the controls. |
| `game/glazier.glb` | For Godot: 4,400 triangles, 2 meshes, 1 material, 85 bones, 11 expressions, 14 clips. |
| `game/glazier_light.glb` | The same without clips. |
| `game/glazier.fbx` | The same as the first, for other engines. |
| `game/glazier_colour.png`, `glazier_orm.png` | The painted sheet, 2048 x 2048. ORM holds creases, roughness and metal. |
| `game/glazier_phone.png` | The same colour sheet, under the name that Glazaria packs. |
| `sheet.png` | The reference sheet with the front, side, back and top of the figure. |
| `renders/` | The presentation pictures and the pose tests. |

Clips: Idle, Walk, Run, Sprint, Jump, Land, Turn_Left, Crouch, Climb, Reach, Pick_Up, Push, Pull_Lever, Inspect.

Glazaria uses Idle, Run, Sprint, Jump, Land and Reach. `tools/models/hero.py` packs them into `assets/models`.

## Build it again

Everything comes from the scripts in `tools/characters`: `common` for every character, `glazier` for this one. They need Python 3.13 with `bpy`, `numpy`, `scipy` and `pillow`.

```sh
python tools/characters/common/build.py glazier THE_GLAZIER.blend
python tools/characters/common/check.py glazier THE_GLAZIER.blend
python tools/characters/common/flutter.py glazier THE_GLAZIER.blend
python tools/characters/common/game.py glazier THE_GLAZIER.blend game
python tools/characters/common/render.py glazier THE_GLAZIER.blend renders
```

`python tools/characters/glazier/repaint.py THE_GLAZIER.blend` only paints the sheets again, after a change of colours or patterns.

A build replaces the `.blend`, so save hand edits under another name.

## How the paper is made

- `paper.py` cuts sheets, tubes and solids into flat triangles. The parts are in `hair.py`, `features.py`, `cloth.py` and `leather.py`.
- `skin.py` unfolds each part into flat nets, like a paper model, and packs them on one sheet. The two sides of a pair share their paper.
- `patterns.py` draws on it: a tone for each triangle, the pale folds, leaves, weaving, flames and carving. The colours are in `palette.py`.
- `sheet.py` lays the reference sheet over the model, view by view. Only the skin keeps that soft paint. Ears, cloth, leather and hair are drawn by `patterns.py`, triangle by triangle, so that their folds stay sharp. `hair.py` builds the hair in four layers of big locks. Each layer is one folded surface whose ridges run from the crown to the points, so that no lock cuts through another.
- `creases.py` works out how much sky each place sees and shades the creases with it.

## Choices and limits

- The legs are short, 0.74 of the first characters (`LEGS` in `looks.py`), and every pose scales with them. In a run the hero flies further between two steps (`BOUND` in `skeleton.py`). A clip fits one speed: at the size in Glazaria 2.06 m/s for Run and 4.15 for Sprint.
- The trousers are slim where the tunic hides them, so that they do not come through it.
- At the back the long green point of the shoulder cloth lies on the cape and moves with it.
- `standing.py` holds the breath and sway of a real man, measured from the 100STYLE motion capture by Ian Mason, Sebastian Starke and Taku Komura (CC BY 4.0). Who uses the model has to credit them.
- Cape, tunic and hair move by keys from a small simulation. A new action needs them keyed by hand, or its pose added to `anim.py`.
- The clips do not key the expressions. The game sets those blend shapes itself.
