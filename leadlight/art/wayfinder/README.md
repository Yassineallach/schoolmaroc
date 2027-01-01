# The Wayfinder

The playable hero, built in Blender 5.3 from the six-view reference sheet. Godot skips this folder.

| File | What it is |
| --- | --- |
| `THE_WAYFINDER.blend` | The character to edit: separate meshes, materials, rig, 13 actions, studio, cameras. Its `READ_ME` text explains the controls. |
| `game/wayfinder.glb` | For Godot: 40,000 triangles, 2 meshes, 1 material, 117 bones, 12 expressions, 13 clips. |
| `game/wayfinder_light.glb` | The same skeleton and expressions with 17,000 triangles, without clips. |
| `game/wayfinder.fbx` | The same as the first, for other engines. |
| `game/wayfinder_colour.png`, `wayfinder_orm.png` | The baked atlas, 2048 x 2048. ORM holds occlusion, roughness and metal. |
| `renders/` | The presentation pictures and the pose tests. |

## Build it again

Everything comes from the scripts in `tools/characters` (`common` for every character, `wayfinder` for this one). They need Python 3.13 with `bpy`, `numpy`, `scipy` and `pillow`.

```sh
python tools/characters/common/build.py wayfinder THE_WAYFINDER.blend
python tools/characters/common/check.py wayfinder THE_WAYFINDER.blend
python tools/characters/common/game.py wayfinder THE_WAYFINDER.blend game
python tools/characters/common/render.py wayfinder THE_WAYFINDER.blend renders
```

Shapes are in `head.py`, `hair.py`, `body.py`, `cloth.py` and `gold.py`, colours in `mats.py`, bones and weights in `skeleton.py`, controls in `rig.py`, and poses in `anim.py`.
A build replaces the `.blend`, so save hand edits under another name.

## Limits

- Cape, skirts, tassels and hair move by keys made with a small simulation. A new action needs them keyed by hand, or its pose added to `anim.py`.
- The clips do not key the expressions. The game sets those blend shapes itself.
