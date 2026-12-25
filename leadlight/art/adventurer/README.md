# The Adventurer

A playable hero, built in Blender 5.3 from the reference sheet. "Adventurer" is a working name. Godot skips this folder.

| File | What it is |
| --- | --- |
| `THE_ADVENTURER.blend` | The character to edit: separate meshes, materials, rig, 14 actions, studio, cameras. Its `READ_ME` text explains the controls. |
| `game/adventurer.glb` | For Godot: 52,700 triangles, 2 meshes, 1 material, 105 bones, 12 expressions, 14 clips. |
| `game/adventurer_light.glb` | The same skeleton and expressions with 21,700 triangles, without clips. |
| `game/adventurer.fbx` | The same as the first, for other engines. |
| `game/adventurer_colour.png`, `adventurer_orm.png` | The baked atlas, 2048 x 2048. ORM holds occlusion, roughness and metal. |
| `renders/` | The presentation pictures and the pose tests. |

Clips: Idle, Walk, Run, Sprint, Jump, Land, Turn_Left, Crouch, Climb, Reach, Pick_Up, Push, Pull_Lever, Inspect.

Leadlight uses the light meshes with Idle, Run, Sprint, Jump, Land and Reach. `tools/models/hero.py` packs them into `assets/models`.

## Build it again

Everything comes from the scripts in `tools/characters`: `common` for every character, `adventurer` for this one. They need Python 3.13 with `bpy`, `numpy`, `scipy` and `pillow`.

```sh
python tools/characters/common/build.py adventurer THE_ADVENTURER.blend
python tools/characters/common/check.py adventurer THE_ADVENTURER.blend
python tools/characters/common/flutter.py adventurer THE_ADVENTURER.blend
python tools/characters/common/game.py adventurer THE_ADVENTURER.blend game
python tools/characters/common/render.py adventurer THE_ADVENTURER.blend renders
```

A build replaces the `.blend`, so save hand edits under another name.

## Choices and limits

- The sheet draws him with his legs wide apart. The model stands with the feet under the hips: `under_him` in `looks.py` brings the boots and trousers in, and the knee lies on the line from hip to ankle so that it folds forward.
- `gait.py` makes the walk, the jog and the run. A foot on the ground keeps its place there, so a clip fits one speed: at the size in Leadlight 0.95 m/s for Walk, 2.4 for Run, 4.6 for Sprint.
- He stands with his weight on his left leg. `standing.py` holds the breath and sway of a real man, measured from the 100STYLE motion capture by Ian Mason, Sebastian Starke and Taku Komura (CC BY 4.0). Who uses the model has to credit them.
- The back view of the sheet is a mirror image of the front view: pouch and scarf tail change sides. The model follows the front view.
- The scarf tail, coat, banner, pouch and hair move by keys from a small simulation. A new action needs them keyed by hand, or its pose added to `anim.py`.
- Hands and arms never cut through cloth in the 14 actions. In deep bends the coat still touches the trousers in places.
- The clips do not key the expressions. The game sets those blend shapes itself.
