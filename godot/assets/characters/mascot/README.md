# Orange mascot

| File | Use |
| --- | --- |
| `orange_mascot.blend` | Editable source: light quad cage + Subdivision, skeleton, 19 clips, studio, cameras |
| `mascot_hq.glb` | 22k triangles, for menus, podium and close-ups |
| `mascot_mobile.glb` | 5.6k triangles, for gameplay with many players |
| `renders/` | Stills, comparison with the reference, animation preview (ignored by Godot) |

Both GLBs are one skinned mesh with two materials, 18 bones, 1 m tall, facing -Y in Blender and +Z in Godot.

**Clips.** Loops: Idle, LookAround, Walk, Run, Fall, Wave, Victory, Dance, Hold, Tumble.
One-shots: JumpStart, Jump, Land, Dive, Grab, Stumble, KnockBack, GetUp, Eliminated.

**In Godot** use `scripts/mascot.gd`, which sets the loops:

```gdscript
var m := Mascot.new()
add_child(m)
m.play("Walk")
m.play("Land", "Idle")   # play once, then return to Idle
```

**Rebuild** (from `godot/`):

```sh
blender -b --factory-startup --python tools/blender/orange_mascot.py -- --out assets/characters/mascot/orange_mascot.blend --render assets/characters/mascot/renders
blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/check_mascot.py    # mesh, hands, floor, loops
blender -b assets/characters/mascot/orange_mascot.blend --python tools/blender/export_mascot.py
godot --headless --path . res://tests/mascot_test.tscn                                          # plays every clip
```
