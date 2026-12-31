# Orange mascot

| File | Use |
| --- | --- |
| `orange_mascot.blend` | Editable source: light quad cage + Subdivision, skeleton, 28 clips, studio, cameras |
| `mascot_hq.glb` | 22k triangles, for menus, podium and close-ups |
| `mascot_mobile.glb` | 5.6k triangles, for gameplay with many players |
| `renders/` | Stills, comparison with the reference, animation preview (ignored by Godot) |

Both GLBs are one skinned mesh with two materials, 18 bones, 1 m tall, facing -Y in Blender and +Z in Godot.

**Clips.** Loops: Idle, LookAround, Walk, Run, Fall, Wave, Victory, Dance, Hold, Tumble, Slide, Ready, Stretch, Worry, Float, Reach, Hoist, Twirl, Flex, Backflip, Drums, Nap, Giggle, Rocket.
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
| `shark` | `shark_{hq,mobile}.{glb,png}` | 26k / 5.4k |
| `octopus` | same pattern | 25k / 5.0k |
| `axolotl` | same pattern | 30k / 6.8k |
| `bumble` | same pattern | 31k / 6.9k |
| `toadstool` | same pattern | 33k / 7.1k |
| `toucan` | same pattern | 27k / 5.7k |
| `diver` | same pattern | 33k / 7.9k |
| `cactus` | same pattern | 30k / 7.6k |
| `popcorn`, `yeti`, `peacock` | same pattern | up to 40k / 7k to 10k |
| `racer`, `boxer`, `dojo`, `downhill`, `fencer`, `keeper`, `mask`, `titan` | same pattern | 21k to 29k / 5.0k to 6.7k |

The sports line in the last row is built by `tools/blender/sports.py`, the others by `tools/blender/costumes.py`, both with the parts in
`tools/blender/costume_kit.py`. They share the
dinosaur's body, skeleton and clips, so their GLBs hold only the mesh. The picture's alpha says which places take the player's
colour (255) and which keep their own (0). Keep `process/fix_alpha_border=false` in their import settings, or Godot repaints
those places. `LOOSE` in `scripts/mascot_model.gd` lists the bones that swing.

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
