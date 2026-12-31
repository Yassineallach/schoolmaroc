"""Paints the sheets of a built file again, after a change of colours or patterns: python repaint.py <file.blend>"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path[:0] = [HERE, os.path.join(HERE, "../common")]
import bpy
import mats
import parts

if __name__ == "__main__":
    bpy.ops.wm.open_mainfile(filepath=sys.argv[1])
    for name in ("Glazier_Paper", "Glazier_Surface", "Glazier_Bold"):  # new pictures under the same names
        old = bpy.data.images.get(name)
        if old:
            old.name = "old_" + name
    new = mats.paint(parts.parts())
    old = bpy.data.images["old_Glazier_Paper"]
    old.user_remap(new)
    for i in [i for i in bpy.data.images if i.name.startswith("old_")]:
        bpy.data.images.remove(i)
    bpy.ops.wm.save_mainfile(compress=True)
