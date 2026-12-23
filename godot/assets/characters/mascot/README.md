# Orange mascot

| File | Use |
| --- | --- |
| `orange_mascot.blend` | Editable source: light quad cage + Subdivision, skeleton, 28 clips, studio, cameras |
| `mascot_hq.glb` | 22k triangles, for menus, podium and close-ups |
| `mascot_mobile.glb` | 5.6k triangles, for gameplay with many players |
| `renders/` | Stills, comparison with the reference, animation preview (ignored by Godot) |

Both GLBs are one skinned mesh with two materials, 18 bones, 1 m tall, facing -Y in Blender and +Z in Godot.

**Clips.** Loops: Idle, LookAround, Walk, Run, Fall, Wave, Victory, Dance, Hold, Tumble, Slide, Ready, Stretch, Worry, Float, Reach, Hoist.
One-shots: JumpStart, Jump, Land, Dive, Grab, Stumble, KnockBack, GetUp, Eliminated, Stop, Climb.

**In Godot** use `scripts/mascot.gd`, which sets the loops:

```gdscript
var m := Mascot.new()
add_child(m)
m.play("Walk")
m.play("Land", "Idle")   # play once, then return to Idle
```

## Skins

| Skin | Files in `skins/` | Triangles (HQ / mobile) |
| --- | --- | --- |
| `dino` | `dino_skin.blend`, `dino_hq.glb`, `dino_mobile.glb`, `renders/` | 43k / 7k |

A skin uses the mascot's bone and clip names, so every clip works on it. The dino adds `tail.1` and `tail.2`, and its
arms are swung out a little in some clips because the hood is wider than the bare head.

```gdscript
m.skin = "dino"          # before add_child
m.set_skin("dino")       # or later: the current clip keeps playing
```

```sh
blender -b --factory-startup --python tools/blender/dino_skin.py -- --out assets/characters/mascot/skins/dino_skin.blend
blender -b assets/characters/mascot/skins/dino_skin.blend --python tools/blender/check_skin.py
blender -b assets/characters/mascot/skins/dino_skin.blend --python tools/blender/export_skin.py -- assets/characters/mascot/skins dino
```

**Rebuild the orange mascot** (from `godot/`):

```sh
blender -b --factory-startup --python tools/blender/orange_mascot.py -- --out assets/characters/mascot/orange_mascot.blend --render assets/characters/mascot/renders
blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/check_mascot.py    # mesh, hands, floor, loops
blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/export_mascot.py
godot --headless --path . res://tests/mascot_test.tscn                                          # plays every clip
```
