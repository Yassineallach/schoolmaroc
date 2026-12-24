"""Renders the presentation pictures: python render.py <blend> <folder> <name>..."""
import sys
import who
import bpy
import scene
import studio

W, H, SPP = 1080, 1350, 32
STILLS = {"front": "Camera_Front", "left": "Camera_Left", "right": "Camera_Right", "back": "Camera_Back", "three_quarter": "Camera_Three_Quarter", "face": "Camera_Face", "full_body": "Camera_Full_Body"}
POSES = {"pose_run": ("Run", 1), "pose_jump": ("Jump", 24), "pose_crouch": ("Crouch", 30), "pose_pull_lever": ("Pull_Lever", 44), "pose_walk": ("Walk", 5), "pose_inspect": ("Inspect", 50)}

if __name__ == "__main__":
    blend, folder, names = sys.argv[1], sys.argv[2], sys.argv[3:]
    bpy.ops.wm.open_mainfile(filepath=blend)
    s, rig = bpy.context.scene, bpy.data.objects[who.TITLE + "_Rig"]
    for n in names or [*STILLS, *POSES]:
        if n in STILLS:
            rig.data.pose_position = "REST" if n not in ("full_body", "face") else "POSE"
            studio.shoot(STILLS[n], f"{folder}/{n}.png", W, W if n == "face" else H, SPP)
        else:
            rig.data.pose_position = "POSE"
            action, frame = POSES[n]
            rig.animation_data.action = bpy.data.actions[action]
            s.frame_set(frame)
            if "Camera_Pose" not in bpy.data.objects:
                scene.camera("Camera_Pose", (780, -1280, 400), (0, 0, 265), None, 78)
            studio.shoot("Camera_Pose", f"{folder}/{n}.png", W, H, SPP)
