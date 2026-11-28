"""Build a ROOM 13 NPC on the "PS1/PSX Retro Base v2" body (male/female, CC BY - see CREDITS.md).

The base comes untextured and unanimated, with a UE4-style skeleton in an A-pose. This script:
1. Retargets all 30 PSX Animation Library animations (15-bone mannequin, T-pose) onto it:
   per frame, each mapped bone gets the source bone's world-space rotation change since rest,
   applied on top of the target bone aligned to the source rest direction (A-pose -> T-pose).
2. Paints clothes and skin onto the model's own UVs by rest position and bone weights
   (make_psx_character's bakes, with the sleeves found by distance along the arm).
3. Keeps the model's own low-poly PS1 head and bakes onto it the MPFB skin/hair colour and,
   when present, the front face photo (faces/<variant>_front.png).

Usage:
  blender -b -P tools/blender/make_retro_character.py -- --variant guest \
      --out assets/models/characters/guest.glb [--face none] [--tex 1024]
"""

import argparse
import math
import os
import sys

import bmesh
import bpy
from mathutils import Matrix, Quaternion, Vector

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import make_character as mc  # noqa: E402
import make_psx_character as psx  # noqa: E402

BASES = os.path.join(psx.ROOT, "assets", "models", "characters", "source", "retro_base")

# Per NPC: which body, which PSX mannequin the animations come from, clothes (see psx.PSX).
RETRO = {
    "guest": dict(psx.PSX["guest"], body="female", anim_from="woman", sleeve_t=0.97),
    "mysterious": dict(psx.PSX["mysterious"], body="male", anim_from="man", sleeve_t=0.97),
    # Player: pencil skirt to mid-thigh (skirt_t: 0 hip joint .. 1 knee), bare legs, shirt
    # collar and button placket, black shoes. These keys are optional; NPCs don't use them.
    # skirt_mesh: real skirt tube (not just paint). hair_mesh_bottom_z: long hair down to here.
    # hair_rgb: sRGB hair colour from the face photo.
    "player": dict(psx.PSX["player"], body="female", anim_from="woman", sleeve_t=0.97,
                   skirt_t=0.5, skirt_mesh=True,
                   hair_mesh_bottom_z=1.22, hair_rgb=(0.27, 0.19, 0.15),
                   v_neck=0.13, collar=(0.11, 0.016, 0.028), placket=(0.07, 0.011, 0.018),
                   shoes=("Leather026.jpg", (0.12, 0.12, 0.12), 4.0)),
    # Story NPCs (docs/STORY_DRAFT.md); outfits follow faces/<variant>_front.png.
    # Gray: open tan canvas work jacket over a buttoned grey shirt, dark navy trousers, brown
    # boots. The body is
    # painted tan with a wide grey shirt strip down the front; add_work_jacket builds the
    # jacket in 3D over it (shell open at the front, hem, collar and lapels, cuffs, pockets).
    # jacket: offset = gap from the body, thickness = edge thickness (the inner layer sits at
    # offset - thickness; equal values put it on the body surface so it can't poke through the
    # outer layer at sharp creases of the low-poly body), open_half = half width
    # of the front opening, hem_below_waist, hem_open_deg = half angle of the hem's front gap,
    # sleeve_t = sleeve end along the arm (0 shoulder .. 1 wrist).
    "gray": dict(psx.PSX["gray"], body="male", anim_from="man", sleeve_t=0.97,
                 inner_strip_x=0.045,
                 jacket=dict(offset=0.011, thickness=0.011, open_half=0.05,
                             hem_below_waist=0.1, hem_open_deg=17.0, sleeve_t=0.94),
                 collar=(0.122, 0.12, 0.122), placket=(0.061, 0.061, 0.065),
                 shoes=("Leather026.jpg", (4.15, 2.41, 1.38), 4.0)),
    # Tom: open red plaid flannel shirt worn untucked over a white tee, brown belt, blue jeans,
    # dark brown boots. Built like Gray's jacket (add_work_jacket) as an open shell over the
    # painted plaid, with a plaid shirt tail, a shirt collar, chest pocket flaps and buttons.
    # plaid: (line colour, line spacing in metres, line width as a fraction of the spacing).
    # belt_strip: (bottom, top) relative to TROUSER_TOP, half width, belt colour, buckle colour.
    "tom": dict(psx.PSX["tom"], body="male", anim_from="man", sleeve_t=0.97,
                plaid=((0.016, 0.008, 0.013), 0.065, 0.12),
                inner_strip_x=0.045,
                pockets=(0.1, 0.12, 0.075, 0.1, (0.016, 0.008, 0.013)),
                belt_strip=(-0.035, 0.0, 0.05, (0.07, 0.03, 0.015), (0.2, 0.12, 0.05)),
                jacket=dict(offset=0.009, thickness=0.009, open_half=0.05,
                            hem_below_waist=0.14, hem_open_deg=17.0, sleeve_t=0.95,
                            hem_texture="body", lower_pockets=False,
                            lapel=((0.03, 0.0), (0.065, 0.006), (0.085, -0.06),
                                   (0.058, -0.075)),
                            chest_pockets=(0.1, 0.12, 0.075), flat_scale=0.8,
                            buttons=(-1.0, 0.1, 6, 0.075), button_rgb=(0.016, 0.008, 0.013)),
                shoes=("Leather026.jpg", (6.0, 3.32, 1.7), 4.0)),
    # Sheriff: county deputy uniform. Short-sleeved tan shirt with button placket, white
    # undershirt in the collar V, two flap chest pockets, dark olive trousers, black duty belt.
    # The 3D uniform parts (belt, holster, pouches, epaulettes, pocket flaps, star badge, name
    # plate, sleeve hems, watch, cowboy hat) are added by add_uniform_gear. +x is the
    # character's left.
    # pockets: (centre |x|, top in metres below the neck, width, height, outline colour).
    # belt: (bottom, top) in metres relative to TROUSER_TOP, colour.
    # swatches: flat colours painted on the back of the waist, under the belt, so the 3D parts
    #   have a texel of their colour to sample (silver buckle, gold badge, hat felt).
    # hat: (felt, cord) colours, both also in swatches; the brim binding uses the belt colour.
    "sheriff": dict(psx.PSX["sheriff"], body="male", anim_from="man", sleeve_t=0.3,
                    collar=(0.578, 0.527, 0.491), placket=(0.181, 0.117, 0.072),
                    pockets=(0.085, 0.13, 0.095, 0.11, (0.11, 0.075, 0.04)),
                    belt=(-0.035, 0.025, (0.009, 0.009, 0.01)),
                    swatches=((0.45, 0.45, 0.47), (0.552, 0.323, 0.045), (0.15, 0.065, 0.025),
                              (0.32, 0.16, 0.065)),
                    hat=((0.15, 0.065, 0.025), (0.32, 0.16, 0.065)),
                    uniform_gear=True,
                    shoes=("Leather026.jpg", (0.79, 0.84, 0.85), 4.0)),
}

# Source (PSX mannequin) bone -> target (retro base) bone. Sides are checked by position.
BONE_MAP = {
    "Hips": "pelvis", "Spine": "spine_01", "Head": "head",
    "LeftUpLeg": "thigh_l", "LeftLeg": "calf_l", "LeftFoot": "foot_l",
    "RightUpLeg": "thigh_r", "RightLeg": "calf_r", "RightFoot": "foot_r",
    "LeftArm": "arm_l", "LeftForeArm": "forearm_l", "LeftHand": "hand_l",
    "RightArm": "arm_r", "RightForeArm": "forearm_r", "RightHand": "hand_r",
}
# Limbs are re-aimed from the A-pose to the source T-pose; these keep their rest orientation.
NO_ALIGN = {"pelvis", "spine_01", "head", "foot_l", "foot_r"}
ARM_CHAIN = ("clavicle", "arm", "forearm", "hand", "thumb", "index", "fingers")


def parse_args() -> argparse.Namespace:
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--variant", choices=RETRO.keys(), required=True)
    p.add_argument("--out", default="")
    p.add_argument("--tex", type=int, default=1024)
    p.add_argument("--face", default="", help="front face photo; 'none' to skip")
    p.add_argument("--landmarks", default="")
    p.add_argument("--headless", action="store_true",
                   help="drop the head (first-person body: nothing in front of the camera)")
    return p.parse_args(argv)


# ---------------------------------------------------------------- loading

def load_source(kind: str):
    """PSX mannequin + its actions (renamed src_*). Resets the scene."""
    psx.use_mannequin(kind)
    rig, mesh = psx.load_mannequin()
    for act in list(bpy.data.actions):     # list(): renaming re-sorts the collection
        act.name = "src_" + act.name
    mesh.hide_render = True
    mesh.hide_set(True)
    return rig


def load_target(body: str):
    bpy.ops.import_scene.fbx(filepath=os.path.join(BASES, body + ".fbx"))
    rig = next(o for o in bpy.context.selected_objects if o.type == "ARMATURE")
    mesh = next(o for o in bpy.context.selected_objects if o.type == "MESH")
    rig.name, mesh.name = "npc_rig", "npc_mesh"
    # FBX comes in at 0.01 scale (cm): apply so everything is in metres with identity transforms.
    bpy.ops.object.select_all(action="DESELECT")
    rig.select_set(True)
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    rig.data.pose_position = "REST"
    _remove_duplicate_faces(mesh)
    return rig, mesh


def _remove_duplicate_faces(mesh) -> None:
    """The base meshes have the nose side faces twice (same vertices); the copies z-fight and
    one of them shows a dark texel. Keep the first of each."""
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    seen, dupes = set(), []
    for f in bm.faces:
        key = frozenset(tuple(round(c, 4) for c in v.co) for v in f.verts)
        if key in seen:
            dupes.append(f)
        seen.add(key)
    bmesh.ops.delete(bm, geom=dupes, context="FACES")
    bm.to_mesh(mesh.data)
    bm.free()
    print(f"[make_retro_character] removed {len(dupes)} duplicate faces")


def measure_target(rig, mesh) -> None:
    """Set make_psx_character's body constants from the target's bones and mesh."""
    b = rig.data.bones
    neck0, head0 = b["neck"].head_local.z, b["head"].head_local.z
    vs = [mesh.matrix_world @ v.co for v in mesh.data.vertices]
    top = max(v.z for v in vs)
    head = [v for v in vs if v.z > head0 and abs(v.x) < 0.15]
    neck = min((max((abs(v.x) for v in vs if abs(v.z - z) < 0.012 and abs(v.x) < 0.12), default=1.0), z)
               for z in [neck0 + i * 0.005 for i in range(int((head0 - neck0) / 0.005) + 1)])
    values = {
        "SHOE_TOP": b["foot_l"].head_local.z + 0.02,
        "TROUSER_TOP": b["pelvis"].head_local.z + 0.11,
        "NECK_Z": neck0 + 0.012,
        "MQ_NECK_MIN": neck[1],
        "MQ_TOP": top,
        "MQ_HEAD_W": 2.0 * max(abs(v.x) for v in head),
        "MQ_HEAD_Y": (min(v.y for v in head), max(v.y for v in head)),
        "HAIR_MIN_Z": head0 + (top - head0) * 0.45,
        "HIP_Z": b["thigh_l"].head_local.z,
        "KNEE_Z": b["calf_l"].head_local.z,
    }
    for k, val in values.items():
        setattr(psx, k, val)
    print("[make_retro_character] body:",
          {k: (tuple(round(x, 3) for x in v) if isinstance(v, tuple) else round(v, 3))
           for k, v in values.items()})


# ---------------------------------------------------------------- arm attribute

def arm_info(rig, mesh) -> None:
    """Colour attribute arm_info: r = position along the arm (0 shoulder, 1 wrist, >1 hand),
    g = 1 on the arms. Lets the sleeve mask follow the A-pose arm."""
    groups = {g.index: g.name for g in mesh.vertex_groups}
    b = rig.data.bones
    attr = mesh.data.color_attributes.new("arm_info", "FLOAT_COLOR", "POINT")
    for v in mesh.data.vertices:
        best = max(v.groups, key=lambda g: g.weight, default=None)
        name = groups.get(best.group, "") if best else ""
        side = name[-1:] if name.endswith(("_l", "_r")) else ""
        if not side or not name.startswith(ARM_CHAIN):
            attr.data[v.index].color = (0.0, 0.0, 0.0, 1.0)
            continue
        sh = b["arm_" + side].head_local
        el = b["forearm_" + side].head_local
        wr = b["hand_" + side].head_local
        p = mesh.matrix_world @ v.co
        upper = (el - sh).length
        lower = (wr - el).length
        t1 = max(0.0, (p - sh).dot((el - sh).normalized()))
        if t1 <= upper:
            t = t1 / (upper + lower)
        else:
            t = (upper + (p - el).dot((wr - el).normalized())) / (upper + lower)
        attr.data[v.index].color = (max(0.0, t), 1.0, 0.0, 1.0)


def bake_body(mesh, v: dict, skin: tuple, size: int):
    """make_psx_character.bake_body with arm masks from the arm_info attribute."""
    img = bpy.data.images.new("npc_body", size, size)
    mat = bpy.data.materials.new("npc_body_bake")
    mat.use_nodes = True
    N = mc.Nodes(mat.node_tree)
    N.n.clear()
    pos, (x, y, z) = psx._rest_pos_nodes(mesh, N)
    ax = N.math("ABSOLUTE", x)
    lt = lambda a, b: N.math("LESS_THAN", a, b)
    gt = lambda a, b: N.math("GREATER_THAN", a, b)
    mul = lambda a, b: N.math("MULTIPLY", a, b)
    arm = N.new("ShaderNodeAttribute", attribute_name="arm_info")
    sep = N.new("ShaderNodeSeparateColor")
    N.link(arm.outputs["Color"], sep.inputs[0])
    arm_t, is_arm = sep.outputs[0], sep.outputs[1]
    front_y = psx.MQ_HEAD_Y[0] * 0.2 + 0.02      # chest front, relative to this body
    # Front half of the body. The upper chest and neck base sit behind front_y, so shapes that
    # must reach up to the neck (shirt V, tie, open collar) use this instead.
    front_half = sum(psx.MQ_HEAD_Y) * 0.5

    col = N.noisy(pos, skin, 40.0, 0.06)
    torso = mul(mul(gt(z, psx.TROUSER_TOP), lt(z, psx.NECK_Z)), lt(is_arm, 0.5))
    sleeve = mul(gt(is_arm, 0.5), lt(arm_t, v["sleeve_t"]))
    top_mask = N.math("MAXIMUM", torso, sleeve)
    top_col = N.fabric(pos, v["top"])
    if "plaid" in v:
        # Check shirt: dark lines across (z) and down (x) the rest-pose body.
        line_rgb, spacing, width = v["plaid"]
        stripe = lambda c: lt(N.math("FRACT", N.math("DIVIDE", c, spacing)), width)
        lines = N.math("MAXIMUM", stripe(x), stripe(z))
        top_col = N.mix(mul(lines, 0.75), top_col, line_rgb)
    if v["inner_strip_x"] > 0.0:
        inner = mul(lt(ax, v["inner_strip_x"]), lt(y, front_y))
        top_col = N.mix(inner, top_col, N.noisy(pos, v["inner"], 80.0, 0.15))
    if v["tie"]:
        v_top = psx.NECK_Z - 0.23
        # Shirt V, no wider than the neck at the top (wider would wrap over the shoulders).
        vwidth = N.math("MINIMUM", N.math("MULTIPLY", N.math("SUBTRACT", z, v_top), 0.45), 0.062)
        vmask = mul(mul(lt(ax, vwidth), lt(y, front_half)), gt(z, v_top))
        top_col = N.mix(vmask, top_col, N.noisy(pos, v["inner"], 80.0, 0.1))
        tie = mul(mul(lt(ax, 0.018), lt(y, front_half)), gt(z, psx.NECK_Z - 0.33))
        top_col = N.mix(mul(tie, lt(z, psx.NECK_Z)), top_col, (0.05, 0.03, 0.03))
    open_v = None
    placket_top = psx.NECK_Z - 0.02
    if "v_neck" in v:
        # Open collar: a V of bare skin from the neck down v_neck metres, front only.
        v_bot = psx.NECK_Z - v["v_neck"]
        v_half = N.math("ADD", N.math("MULTIPLY", N.math("SUBTRACT", z, v_bot), 0.5), 0.004)
        open_v = mul(mul(lt(ax, v_half), gt(z, v_bot)), lt(y, front_half))
        placket_top = v_bot
    if "placket" in v:
        # Button-up shirt: darker strip down the front centre with small buttons on it.
        front = mul(lt(ax, 0.009), lt(y, front_y))
        strip = mul(front, lt(z, placket_top))
        top_col = N.mix(strip, top_col, v["placket"])
        step = 0.07
        dot = lt(N.math("ABSOLUTE", N.math("SUBTRACT", N.math("FRACT", N.math(
            "DIVIDE", z, step)), 0.5)), 0.12)
        top_col = N.mix(mul(mul(strip, dot), lt(ax, 0.006)), top_col, (0.06, 0.05, 0.05))
    if "collar" in v and open_v is not None:
        # Open collar: a band round the back of the neck, continuing as flaps along both
        # edges of the V.
        v_bot = psx.NECK_Z - v["v_neck"]
        band = mul(mul(gt(z, psx.NECK_Z - 0.035), lt(ax, 0.09)), gt(y, front_half))
        top_col = N.mix(band, top_col, N.noisy(pos, v["collar"], 80.0, 0.08))
        edge = N.math("ADD", N.math("MULTIPLY", N.math("SUBTRACT", z, v_bot), 0.5), 0.004)
        flap = mul(mul(gt(ax, edge), lt(ax, N.math("ADD", edge, 0.024))),
                   mul(gt(z, v_bot + 0.015), lt(z, psx.NECK_Z + 0.01)))
        top_col = N.mix(mul(flap, lt(y, front_half)), top_col,
                        N.noisy(pos, v["collar"], 80.0, 0.08))
    elif "collar" in v:
        # Pointed shirt collar: two lighter flaps meeting in a V below the neck.
        c_top = psx.NECK_Z + 0.01
        c_bot = psx.NECK_Z - 0.09
        width = N.math("ADD", N.math("MULTIPLY", N.math("SUBTRACT", z, c_bot), 0.9), 0.012)
        flap = mul(mul(lt(ax, width), gt(ax, 0.004)), mul(gt(z, c_bot), lt(z, c_top)))
        top_col = N.mix(mul(flap, lt(y, front_y)), top_col, N.noisy(pos, v["collar"], 80.0, 0.08))
    if "pockets" in v:
        # Two chest pockets: outline and a flap seam (the flap itself is 3D, add_uniform_gear).
        px, ptop, pw, ph, line_rgb = v["pockets"]
        z1 = psx.NECK_Z - ptop
        z0 = z1 - ph
        for sx in (px, -px):
            adx = N.math("ABSOLUTE", N.math("SUBTRACT", x, sx))
            rect = mul(mul(lt(adx, pw * 0.5), gt(z, z0)), mul(lt(z, z1), lt(y, front_half)))
            inner = mul(lt(adx, pw * 0.5 - 0.005), mul(gt(z, z0 + 0.005), lt(z, z1 - 0.005)))
            seam = lt(N.math("ABSOLUTE", N.math("SUBTRACT", z, z1 - 0.032)), 0.0025)
            line = mul(rect, N.math("MAXIMUM", N.math("SUBTRACT", 1.0, inner), seam))
            top_col = N.mix(line, top_col, line_rgb)
    if open_v is not None:
        top_mask = mul(top_mask, N.math("SUBTRACT", 1.0, open_v))   # skin shows in the V
    col = N.mix(top_mask, col, top_col)
    legs = mul(mul(lt(z, psx.TROUSER_TOP), gt(z, psx.SHOE_TOP)), lt(is_arm, 0.5))
    if "skirt_t" in v:
        hem = psx.HIP_Z + (psx.KNEE_Z - psx.HIP_Z) * v["skirt_t"]
        legs = mul(legs, gt(z, hem))      # below the hem: bare skin (already in col)
    col = N.mix(legs, col, N.fabric(pos, v["trousers"]))
    col = N.mix(lt(z, psx.SHOE_TOP), col, N.fabric(pos, v.get("shoes", psx.SHOES)))
    if "belt_strip" in v:
        # Belt and buckle seen only in the front opening of an open shirt (elsewhere the belt
        # is under the shirt, and painting it there would show on the shirt's copied UVs).
        b0, b1, half_x, belt_rgb, buckle_rgb = v["belt_strip"]
        strip = mul(mul(gt(z, psx.TROUSER_TOP + b0), lt(z, psx.TROUSER_TOP + b1)),
                    mul(lt(ax, half_x), lt(y, front_half)))
        col = N.mix(strip, col, belt_rgb)
        col = N.mix(mul(strip, lt(ax, 0.018)), col, buckle_rgb)
    if "belt" in v:
        # Belt band (under the 3D belt, so gaps don't show shirt) and colour swatches on its
        # back, side by side from the centre outwards.
        b0, b1, belt_rgb = v["belt"]
        band = mul(mul(gt(z, psx.TROUSER_TOP + b0), lt(z, psx.TROUSER_TOP + b1)), lt(is_arm, 0.5))
        col = N.mix(band, col, belt_rgb)
        back = mul(band, gt(y, front_half))
        for i, rgb in enumerate(v.get("swatches", ())):
            slot = mul(gt(x, -0.08 + i * 0.04), lt(x, -0.05 + i * 0.04))
            col = N.mix(mul(back, slot), col, rgb)

    emit = N.new("ShaderNodeEmission")
    N.link(col, emit.inputs[0])
    out = N.new("ShaderNodeOutputMaterial")
    N.link(emit.outputs[0], out.inputs["Surface"])
    target = N.new("ShaderNodeTexImage", image=img)
    N.n.active = target
    psx._bake_active(mesh, mat)
    return img


def push_hair(mesh, hair) -> None:
    """Scalp vertices out onto the MPFB hair (make_psx_character._push_onto_hair), only for
    vertices skinned to the head."""
    head_idx = mesh.vertex_groups["head"].index
    keep = {v.index: v.co.copy() for v in mesh.data.vertices
            if not any(g.group == head_idx and g.weight > 0.5 for g in v.groups)}
    psx._push_onto_hair(mesh, hair)
    for i, co in keep.items():
        mesh.data.vertices[i].co = co


# ---------------------------------------------------------------- extra geometry
# Separate pieces joined onto the body after the texture bake. They take their colour from one
# point of the baked texture, so they read as flat PS1-style shapes.

HAIR_GROUP = "hair_part"      # tags the long-hair vertices (not a bone; ignored by the export)


def _uv_at(mesh, pick) -> tuple:
    """UV of the first loop on the vertex chosen by pick(world_pos) -> score (highest wins)."""
    best = max(mesh.data.vertices, key=lambda vert: pick(mesh.matrix_world @ vert.co))
    uv = mesh.data.uv_layers.active.data
    for loop in mesh.data.loops:
        if loop.vertex_index == best.index:
            return tuple(uv[loop.index].uv)
    return (0.0, 0.0)


def _uv_of_colour(mesh, rgb: tuple, block: int = 4) -> tuple:
    """UV of the centre of the block x block texel area of the baked texture whose average
    colour is closest to rgb (sRGB 0..1). Block-averaged so mipmaps don't shift the colour."""
    import numpy as np
    img = next(n.image for n in mesh.data.materials[0].node_tree.nodes
               if n.type == "TEX_IMAGE" and n.image)
    w, h = img.size
    px = np.empty(w * h * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    px = px.reshape(h, w, 4)[: h - h % block, : w - w % block, :3]
    blocks = px.reshape(h // block, block, w // block, block, 3)
    avg = blocks.mean(axis=(1, 3))
    # Prefer uniform blocks: a mixed block (e.g. half white, half dark) can average to the
    # wanted colour yet render as something else once filtered.
    var = blocks.var(axis=(1, 3)).sum(axis=2)
    dist = ((avg - np.array(rgb, dtype=np.float32)) ** 2).sum(axis=2) + 4.0 * var
    by, bx = np.unravel_index(int(np.argmin(dist)), dist.shape)
    print(f"[make_retro_character] colour {tuple(round(c, 2) for c in rgb)} -> texel "
          f"{tuple(round(float(c), 2) for c in avg[by, bx])} at uv "
          f"({(bx + 0.5) * block / w:.4f}, {(by + 0.5) * block / h:.4f})")
    return ((bx + 0.5) * block / w, (by + 0.5) * block / h)


def _join_part(mesh, bm, name: str, uv: tuple, weights) -> None:
    """Add bm (world space, rest pose) to mesh: every loop gets uv, and weights(pos) gives each
    vertex its {group name: weight}. Clears bm."""
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    while me.uv_layers:                  # drop source UVs (e.g. the MPFB hair's own)
        me.uv_layers.remove(me.uv_layers[0])
    layer = me.uv_layers.new(name=mesh.data.uv_layers.active.name)
    for d in layer.data:
        d.uv = uv
    groups = {}
    for vert in me.vertices:
        for g, w in weights(vert.co).items():
            if w <= 0.0:
                continue
            if g not in groups:
                groups[g] = obj.vertex_groups.new(name=g)
            groups[g].add([vert.index], w, "REPLACE")
    me.materials.append(mesh.data.materials[0])
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = mesh
    bpy.ops.object.join()


def add_long_hair(mesh, hair, bottom_z: float, rgb: tuple) -> None:
    """Long straight hair: the MPFB hair cards down to bottom_z, simplified and made two-sided
    (solid slabs instead of alpha cards), coloured from the baked texel closest to rgb."""
    dg = bpy.context.evaluated_depsgraph_get()
    bm = bmesh.new()
    bm.from_object(hair, dg)
    bm.transform(hair.matrix_world)
    bmesh.ops.delete(bm, geom=[vert for vert in bm.verts if vert.co.z < bottom_z], context="VERTS")
    me = bpy.data.meshes.new("hair_tmp")
    bm.to_mesh(me)
    bm.free()
    tmp = bpy.data.objects.new("hair_tmp", me)
    bpy.context.scene.collection.objects.link(tmp)
    dec = tmp.modifiers.new("dec", "DECIMATE")
    dec.ratio = 0.35
    sol = tmp.modifiers.new("sol", "SOLIDIFY")
    sol.thickness = 0.006
    sol.offset = 0.0
    bpy.context.view_layer.update()
    bm = bmesh.new()
    bm.from_object(tmp, bpy.context.evaluated_depsgraph_get())
    bpy.data.objects.remove(tmp, do_unlink=True)
    for f in bm.faces:
        f.smooth = False
    uv = _uv_of_colour(mesh, rgb)
    neck = psx.NECK_Z

    def weights(pos):
        t = min(1.0, max(0.0, (pos.z - (neck - 0.12)) / 0.14))
        return {"head": t, "spine_02": 1.0 - t, HAIR_GROUP: 1.0}

    n = len(bm.verts)
    _join_part(mesh, bm, "long_hair", uv, weights)
    print(f"[make_retro_character] long hair: {n} vertices")


def add_skirt(rig, mesh, v: dict) -> None:
    """Pencil skirt: one tube around both thighs from the waist to the hem, so the legs don't
    read as shorts. Outline per height = convex outline of the body there (arms excluded)."""
    top = psx.TROUSER_TOP + 0.03
    hem = psx.HIP_Z + (psx.KNEE_Z - psx.HIP_Z) * v["skirt_t"]
    pts = _body_points(mesh, arms=False)
    rings, sides, pad = 7, 16, 0.006
    top_band = [p for p in pts if abs(p.z - top) < 0.025] or pts
    cy = sum(p.y for p in top_band) / len(top_band)
    dirs = [Vector((math.cos(2.0 * math.pi * k / sides), math.sin(2.0 * math.pi * k / sides), 0.0))
            for k in range(sides)]
    radii = []
    for i in range(rings):
        z = top + (hem - top) * i / (rings - 1)
        band = [p for p in pts if abs(p.z - z) < 0.025] or pts
        r = [max((p - Vector((0.0, cy, z))).dot(d) for p in band) + pad for d in dirs]
        # Smooth around the ring, then never wider than the ring above: a pencil skirt tapers.
        r = [(r[k - 1] + 2.0 * r[k] + r[(k + 1) % sides]) / 4.0 for k in range(sides)]
        if radii:
            r = [min(a, b) for a, b in zip(r, radii[-1])]
        radii.append(r)
    bm = bmesh.new()
    ring_verts = []
    for i, r in enumerate(radii):
        z = top + (hem - top) * i / (rings - 1)
        ring_verts.append([bm.verts.new((d.x * rk, cy + d.y * rk, z)) for d, rk in zip(dirs, r)])
    for i in range(rings - 1):
        for k in range(sides):
            a, b = ring_verts[i][k], ring_verts[i][(k + 1) % sides]
            c, d = ring_verts[i + 1][(k + 1) % sides], ring_verts[i + 1][k]
            bm.faces.new((a, b, c, d))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    for f in bm.faces:
        f.smooth = False
    left_x = rig.data.bones["thigh_l"].head_local.x
    uv = _uv_at(mesh, lambda pos: -abs(pos.z - (top + hem) * 0.5) * 10.0 - abs(abs(pos.x) - abs(left_x))
                - abs(pos.y + 0.05))      # front of a thigh, mid-skirt: baked skirt fabric

    def weights(pos):
        f = min(1.0, max(0.0, (top - pos.z) / max(top - hem, 0.01)))
        side = min(1.0, max(0.0, 0.5 + pos.x / (2.0 * abs(left_x)) * (1.0 if left_x > 0 else -1.0)))
        return {"pelvis": 1.0 - f, "thigh_l": f * side, "thigh_r": f * (1.0 - side)}

    _join_part(mesh, bm, "skirt", uv, weights)
    print(f"[make_retro_character] skirt: hem z {hem:.3f}")


def _body_points(mesh, arms: bool = True, side: str = "") -> list:
    """Rest-pose world positions of the body vertices. arms=False drops the arms; side ("_l" or
    "_r") keeps only that arm."""
    groups = {g.index: g.name for g in mesh.vertex_groups}
    pts = []
    for vert in mesh.data.vertices:
        best = max(vert.groups, key=lambda g: g.weight, default=None)
        name = groups.get(best.group, "") if best else ""
        on_arm = name.startswith(ARM_CHAIN)
        if side:
            if on_arm and name.endswith(side) and not name.startswith("clavicle"):
                pts.append(mesh.matrix_world @ vert.co)
        elif arms or (best is not None and not on_arm):
            pts.append(mesh.matrix_world @ vert.co)
    return pts


def _nearest_weights(mesh):
    """weights(pos) for _join_part: the vertex-group weights of the nearest body vertex, so an
    added part moves with the body under it."""
    from mathutils.kdtree import KDTree
    names = {g.index: g.name for g in mesh.vertex_groups if g.name != HAIR_GROUP}
    verts = mesh.data.vertices
    kd = KDTree(len(verts))
    data = []
    for i, vert in enumerate(verts):
        kd.insert(mesh.matrix_world @ vert.co, i)
        data.append({names[g.group]: g.weight for g in vert.groups
                     if g.group in names and g.weight > 0.0})
    kd.balance()
    return lambda pos: data[kd.find(pos)[1]]


def _lin_to_srgb(rgb: tuple) -> tuple:
    return tuple(c * 12.92 if c <= 0.0031308 else 1.055 * c ** (1.0 / 2.4) - 0.055 for c in rgb)


def _fabric_average(name: str) -> tuple:
    """Mean linear colour of a fabric texture (what N.fabric multiplies the tint with)."""
    import numpy as np
    img = bpy.data.images.load(os.path.join(mc.FABRICS, name), check_existing=True)
    px = np.empty(img.size[0] * img.size[1] * 4, dtype=np.float32)
    img.pixels.foreach_get(px)
    srgb = px.reshape(-1, 4)[:, :3]          # byte image: pixels are sRGB-encoded
    lin = np.where(srgb <= 0.04045, srgb / 12.92, ((srgb + 0.055) / 1.055) ** 2.4)
    return tuple(float(c) for c in lin.mean(axis=0))


def _box(bm, centre, size, rot=None) -> None:
    """Axis box of size (x, y, z) at centre, rotated by rot (Quaternion)."""
    m = Matrix.LocRotScale(Vector(centre), rot or Quaternion(), Vector(size))
    bmesh.ops.create_cube(bm, size=1.0, matrix=m)


def _ring(bm, centre, axis, radius: float, width: float, segments: int = 10) -> None:
    """Short closed cylinder round a limb: the caps sit inside the limb, the rim shows."""
    rot = Vector((0.0, 0.0, 1.0)).rotation_difference(Vector(axis).normalized())
    bmesh.ops.create_cone(bm, cap_ends=True, segments=segments, radius1=radius, radius2=radius,
                          depth=width, matrix=Matrix.LocRotScale(Vector(centre), rot, None))


def _star(bm, centre, outer: float, inner: float, depth: float, points: int = 6) -> None:
    """Flat star facing -Y (the front), extruded `depth` towards +Y."""
    cx, cy, cz = centre
    ring = []
    for k in range(points * 2):
        a = math.pi * 0.5 + math.pi * k / points
        r = outer if k % 2 == 0 else inner
        ring.append(bm.verts.new((cx + math.cos(a) * r, cy, cz + math.sin(a) * r)))
    face = bm.faces.new(ring)
    ext = bmesh.ops.extrude_face_region(bm, geom=[face])
    moved = [e for e in ext["geom"] if isinstance(e, bmesh.types.BMVert)]
    bmesh.ops.translate(bm, verts=moved, vec=(0.0, depth, 0.0))


def _limb_radius(pts: list, centre: Vector, axis: Vector, band: float = 0.015) -> float:
    near = [p for p in pts if abs((p - centre).dot(axis)) < band]
    if not near:
        return 0.04
    return max(((p - centre) - axis * (p - centre).dot(axis)).length for p in near)


def add_uniform_gear(rig, mesh, v: dict) -> None:
    """Sheriff uniform in 3D on top of the painted shirt: duty belt with buckle, holster and gun
    grip (right hip), magazine pouch, radio pouch and cuff case, epaulettes, chest pocket flaps,
    a star badge (left chest), a name plate (right chest), sleeve hems and a watch (left wrist).
    Each part takes its colour from one texel and its skinning from the nearest body vertex."""
    from mathutils.bvhtree import BVHTree
    weights = _nearest_weights(mesh)
    torso = _body_points(mesh, arms=False)
    mw = mesh.matrix_world
    bvh = BVHTree.FromPolygons([mw @ vert.co for vert in mesh.data.vertices],
                               [tuple(poly.vertices) for poly in mesh.data.polygons])
    b = rig.data.bones
    neck = psx.NECK_Z
    b0, b1, belt_rgb = v["belt"]
    zb0, zb1 = psx.TROUSER_TOP + b0, psx.TROUSER_TOP + b1
    silver, gold = v["swatches"][:2]
    # Texels first: later joins add vertices that would confuse the position lookups.
    px, ptop, pw, _ph, _line = v["pockets"]

    def front_of(x: float, z: float) -> float:
        """y of the body surface in front of (x, z), found by a ray from the front."""
        hit = bvh.ray_cast(Vector((x, -1.0, z)), Vector((0.0, 1.0, 0.0)))[0]
        return hit.y if hit is not None else -0.02
    fabric, tint, _scale = v["top"]
    # 0.85: the woven texture reads darker than its mean, so a flat part at the mean looks pale.
    shirt = tuple(a * t * 0.85 for a, t in zip(_fabric_average(fabric), tint))
    uv_tan = _uv_of_colour(mesh, _lin_to_srgb(shirt))
    uv_black = _uv_of_colour(mesh, _lin_to_srgb(belt_rgb))
    uv_silver = _uv_of_colour(mesh, _lin_to_srgb(silver))
    uv_gold = _uv_of_colour(mesh, _lin_to_srgb(gold))
    if "hat" in v:
        felt, cord = v["hat"]
        hat_uv = {"felt": _uv_of_colour(mesh, _lin_to_srgb(felt)),
                  "cord": _uv_of_colour(mesh, _lin_to_srgb(cord)),
                  "binding": uv_black, "gold": uv_gold}
        head_pts = [mw @ vert.co for vert in mesh.data.vertices
                    if vert.co.z > b["head"].head_local.z]

    def join(name, uv, build):
        bm = bmesh.new()
        build(bm)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:
            f.smooth = False
        _join_part(mesh, bm, name, uv, weights)

    # Duty belt: a closed band round the waist, outline taken from the body like the skirt.
    sides, pad, thick = 16, 0.012, 0.012
    band = [p for p in torso if zb0 - 0.02 < p.z < zb1 + 0.02]
    cy = sum(p.y for p in band) / len(band)
    dirs = [Vector((math.cos(2.0 * math.pi * k / sides), math.sin(2.0 * math.pi * k / sides), 0.0))
            for k in range(sides)]
    radii = [max((p - Vector((0.0, cy, p.z))).dot(d) for p in band) + pad for d in dirs]
    radii = [(radii[k - 1] + 2.0 * radii[k] + radii[(k + 1) % sides]) / 4.0 for k in range(sides)]

    def belt(bm):
        rings = []
        for z, dr in ((zb0, 0.0), (zb1, 0.0), (zb1, -thick), (zb0, -thick)):
            rings.append([bm.verts.new((d.x * (r + dr), cy + d.y * (r + dr), z))
                          for d, r in zip(dirs, radii)])
        for i in range(4):
            r0, r1 = rings[i], rings[(i + 1) % 4]
            for k in range(sides):
                bm.faces.new((r0[k], r0[(k + 1) % sides], r1[(k + 1) % sides], r1[k]))
    join("duty_belt", uv_black, belt)

    def on_belt(angle_deg: float, out: float = 0.0) -> tuple:
        """Point on the belt's outer surface at this angle (0 = +x left, 270 = front) and the
        rotation that turns a box's +Y outwards."""
        a = math.radians(angle_deg)
        d = Vector((math.cos(a), math.sin(a), 0.0))
        k = round(a / (2.0 * math.pi) * sides) % sides
        p = Vector((0.0, cy, 0.0)) + d * (radii[k] + out)
        return p, Quaternion((0.0, 0.0, 1.0), a - math.pi * 0.5)

    zm = (zb0 + zb1) * 0.5
    p, q = on_belt(270.0, 0.003)
    join("belt_buckle", uv_silver, lambda bm: _box(bm, (p.x, p.y, zm), (0.055, 0.008, 0.042), q))
    # Holster on the right hip (-x), hanging below the belt, gun grip sticking up out of it.
    p, q = on_belt(195.0, 0.02)
    join("holster", uv_black, lambda bm: (
        _box(bm, (p.x, p.y, zb1 - 0.085), (0.05, 0.04, 0.17), q),
        _box(bm, (p.x, p.y + 0.012, zb1 + 0.035), (0.03, 0.06, 0.075),
             q @ Quaternion((1.0, 0.0, 0.0), math.radians(-15.0)))))
    for name, ang, size in (("mag_pouch", 300.0, (0.06, 0.03, 0.07)),
                            ("radio_pouch", 10.0, (0.055, 0.04, 0.11)),
                            ("cuff_case", 130.0, (0.065, 0.035, 0.06))):
        p, q = on_belt(ang, size[1] * 0.5)
        join(name, uv_black, lambda bm, p=p, q=q, size=size: _box(
            bm, (p.x, p.y, zm - (size[2] - (zb1 - zb0)) * 0.5), size, q))

    # Epaulettes: flat straps along the top of each shoulder, neck to shoulder joint.
    sh_y = b["clavicle_l"].tail_local.y

    def shoulder_top(x: float) -> Vector:
        """Top of the shoulder at x: a ray down from neck height (below the head)."""
        hit = bvh.ray_cast(Vector((x, sh_y, neck + 0.02)), Vector((0.0, 0.0, -1.0)))[0]
        return hit if hit is not None else Vector((x, sh_y, neck - 0.06))

    for s in (1.0, -1.0):
        a, c = shoulder_top(0.1 * s), shoulder_top(0.19 * s)
        mid = (a + c) * 0.5 + Vector((0.0, 0.0, 0.006))
        rot = Vector((s, 0.0, 0.0)).rotation_difference(c - a)
        length = (c - a).length + 0.01
        join("epaulette", uv_tan, lambda bm, mid=mid, rot=rot, length=length: _box(
            bm, mid, (length, 0.05, 0.008), rot))

    # Pocket flaps, star badge above the left pocket, name plate above the right one.
    flap_z = neck - ptop - 0.016
    for s in (1.0, -1.0):
        fy = front_of(px * s, flap_z)
        join("pocket_flap", uv_tan, lambda bm, s=s, fy=fy: _box(
            bm, (px * s, fy - 0.002, flap_z), (pw + 0.006, 0.01, 0.034)))
    badge_z = neck - ptop + 0.04
    fy = front_of(px, badge_z)
    join("badge", uv_gold, lambda bm: _star(bm, (px, fy - 0.006, badge_z), 0.03, 0.015, 0.008))
    fy = front_of(-px, badge_z - 0.012)
    join("name_plate", uv_black, lambda bm: _box(bm, (-px, fy - 0.003, badge_z - 0.012),
                                                 (0.065, 0.006, 0.016)))

    # Sleeve hems (short sleeves) and a watch on the left wrist.
    for side in ("_l", "_r"):
        arm_pts = _body_points(mesh, side=side)
        sh, el, wr = (b[n + side].head_local for n in ("arm", "forearm", "hand"))
        upper, lower = (el - sh).length, (wr - el).length
        axis = (el - sh).normalized()
        hem = sh + axis * min(upper * 0.95, v["sleeve_t"] * (upper + lower))
        r = _limb_radius(arm_pts, hem, axis) + 0.003
        join("sleeve_hem", uv_tan, lambda bm, hem=hem, axis=axis, r=r: _ring(bm, hem, axis, r, 0.02))
        if side == "_l":
            fax = (wr - el).normalized()
            at = wr - fax * 0.035
            r = _limb_radius(arm_pts, at, fax, 0.01) + 0.004
            join("watch", uv_black, lambda bm, at=at, fax=fax, r=r: _ring(bm, at, fax, r, 0.022))
    if "hat" in v:
        add_sheriff_hat(mesh, head_pts, hat_uv)
    print("[make_retro_character] uniform gear added")


def _tube(bm, path: list, radius: float, sides: int = 6, closed: bool = False) -> None:
    """Round tube along path (list of Vectors): cord, brim binding."""
    n = len(path)
    rings = []
    for i, p in enumerate(path):
        nxt = path[(i + 1) % n] if closed or i + 1 < n else p
        prv = path[i - 1] if closed or i > 0 else p
        t = (nxt - prv).normalized()
        ref = Vector((0.0, 0.0, 1.0)) if abs(t.z) < 0.9 else Vector((1.0, 0.0, 0.0))
        u = t.cross(ref).normalized()
        w = t.cross(u).normalized()
        rings.append([bm.verts.new(p + (u * math.cos(2.0 * math.pi * k / sides)
                                        + w * math.sin(2.0 * math.pi * k / sides)) * radius)
                      for k in range(sides)])
    for i in range(n if closed else n - 1):
        a, c = rings[i], rings[(i + 1) % n]
        for k in range(sides):
            bm.faces.new((a[k], a[(k + 1) % sides], c[(k + 1) % sides], c[k]))


def add_sheriff_hat(mesh, head_pts: list, uv: dict) -> None:
    """Brown felt sheriff's cowboy hat: tall rounded crown with a crease on top, brim curled up
    at the sides with a dark edge binding, a cord band with gold beads, and a gold star on the
    crown front. Smooth-shaded, skinned rigidly to
    the head. The scalp under the crown is pulled in so the crown can fit close to the head.
    uv: texel UVs for "felt", "cord", "binding", "gold"."""
    top = max(p.z for p in head_pts)
    sit = top - 0.095                         # crown base: just above the brow
    # Oval fitted to the head's bounding box above the crown base.
    upper = [p for p in head_pts if p.z > sit - 0.02] or head_pts
    x0, x1 = min(p.x for p in upper), max(p.x for p in upper)
    y0, y1 = min(p.y for p in upper), max(p.y for p in upper)
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    R = (x1 - x0) * 0.5 + 0.008               # crown radius (x)
    oval = ((y1 - y0) * 0.5 + 0.008) / R      # y stretch: heads are longer than wide
    crown_h = (top - sit) + 0.045
    seg = 28
    # Crown profile: (height fraction, radius fraction). Straight sides, rounded shoulder.
    profile = [(0.0, 1.0), (0.3, 0.98), (0.55, 0.95), (0.72, 0.91), (0.84, 0.84), (0.92, 0.72),
               (0.97, 0.5)]
    crease = 0.022                            # dent along the top, front to back

    def crown_point(hf: float, rf: float, a: float) -> Vector:
        x, y = R * rf * math.cos(a), R * rf * oval * math.sin(a)
        z = sit + crown_h * hf
        if hf > 0.8:
            # Centre crease: the middle of the top sits lower than the two side lobes.
            z -= crease * ((hf - 0.8) / 0.2) * max(0.0, 1.0 - abs(x) / (0.55 * R))
        return Vector((cx + x, cy + y, z))

    def crown_radius_at(z: float) -> float:
        hf = (z - sit) / crown_h
        for (h0, r0), (h1, r1) in zip(profile, profile[1:]):
            if hf <= h1:
                return R * (r0 + (r1 - r0) * max(0.0, hf - h0) / (h1 - h0))
        return R * profile[-1][1] * 0.5

    # Tuck the scalp in under the crown (hidden by the hat; stops hair poking through).
    inv_c = Vector((cx, cy, 0.0))
    for vert in mesh.data.vertices:
        p = mesh.matrix_world @ vert.co
        if p.z <= sit + 0.004:
            continue
        rel = Vector(((p.x - cx), (p.y - cy) / oval, 0.0))
        limit = max(0.005, crown_radius_at(p.z) - 0.008)
        if rel.length > limit:
            rel *= limit / rel.length
        z = min(p.z, sit + crown_h * 0.9 - crease)
        vert.co = mesh.matrix_world.inverted() @ Vector((cx + rel.x, cy + rel.y * oval, z))

    rigid = lambda _pos: {"head": 1.0}
    tilt = Quaternion((1.0, 0.0, 0.0), math.radians(-4.0)).to_matrix()
    origin = Vector((cx, cy, sit))
    angles = [2.0 * math.pi * k / seg for k in range(seg)]

    def part(name, key, build, smooth=True):
        bm = bmesh.new()
        build(bm)
        bmesh.ops.rotate(bm, verts=bm.verts, cent=origin, matrix=tilt)
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
        for f in bm.faces:
            f.smooth = smooth
        _join_part(mesh, bm, name, uv[key], rigid)

    def crown(bm):
        rings = [[bm.verts.new(crown_point(hf, rf, a)) for a in angles] for hf, rf in profile]
        apex = bm.verts.new(crown_point(1.0, 0.0, 0.0))
        for r0, r1 in zip(rings, rings[1:]):
            for k in range(seg):
                bm.faces.new((r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k]))
        for k in range(seg):
            bm.faces.new((rings[-1][k], rings[-1][(k + 1) % seg], apex))
        base = rings[0]
        bm.faces.new(list(reversed(base)))
    part("hat_crown", "felt", crown)

    # Brim: curls up at the sides (x), dips a little at front and back.
    bw, curl, droop, thick = 0.05, 0.04, 0.006, 0.005
    steps = [0.0, 0.3, 0.6, 0.85, 1.0]

    def brim_point(u: float, a: float, dz: float = 0.0) -> Vector:
        r = R * 0.97 + bw * u
        side = math.cos(a) ** 2
        z = sit + curl * u * u * side - droop * u * u * (1.0 - side) + dz
        return Vector((cx + r * math.cos(a), cy + r * oval * math.sin(a), z))

    def brim(bm):
        top_r = [[bm.verts.new(brim_point(u, a)) for a in angles] for u in steps]
        bot_r = [[bm.verts.new(brim_point(u, a, -thick)) for a in angles] for u in steps]
        for rings, flip in ((top_r, False), (bot_r, True)):
            for r0, r1 in zip(rings, rings[1:]):
                for k in range(seg):
                    quad = (r0[k], r0[(k + 1) % seg], r1[(k + 1) % seg], r1[k])
                    bm.faces.new(tuple(reversed(quad)) if flip else quad)
        for k in range(seg):                  # outer and inner edges
            for ring_t, ring_b in ((top_r[-1], bot_r[-1]), (top_r[0], bot_r[0])):
                bm.faces.new((ring_t[k], ring_b[k], ring_b[(k + 1) % seg], ring_t[(k + 1) % seg]))
    part("hat_brim", "felt", brim)
    edge = [brim_point(1.0, a, -thick * 0.5) for a in angles]
    part("hat_binding", "binding", lambda bm: _tube(bm, edge, thick * 0.8, 6, closed=True))

    # Cord band round the crown base with gold beads at the front.
    band_z = sit + 0.014
    loop = [Vector((cx + (R + 0.003) * math.cos(a), cy + (R + 0.003) * oval * math.sin(a), band_z))
            for a in angles]
    part("hat_cord", "cord", lambda bm: _tube(bm, loop, 0.0028, 6, closed=True))
    front = math.radians(270.0)

    def gold(bm):
        for da in (-0.16, 0.16):               # beads on the band
            a = front + da
            p = Vector((cx + (R + 0.005) * math.cos(a), cy + (R + 0.005) * oval * math.sin(a), band_z))
            tangent = Vector((-math.sin(a), math.cos(a) * oval, 0.0))
            _ring(bm, p, tangent, 0.0055, 0.011, 8)
        # Star on the crown front, a little above half height, with a ball on each point.
        hz = 0.45
        fy = cy - R * 0.955 * oval - 0.001
        sc = Vector((cx, fy, sit + crown_h * hz))
        _star(bm, sc, 0.03, 0.016, 0.004)
        for k in range(6):
            ang = math.pi * 0.5 + math.pi * k / 3.0
            bmesh.ops.create_icosphere(bm, subdivisions=1, radius=0.0035, matrix=Matrix.Translation(
                sc + Vector((math.cos(ang) * 0.029, -0.002, math.sin(ang) * 0.029))))
    part("hat_gold", "gold", gold, smooth=False)
    print(f"[make_retro_character] hat: base z {sit:.3f}, crown r {R:.3f} x {oval:.2f}, "
          f"height {crown_h:.3f}")


def _join_bm(mesh, bm, name: str) -> None:
    """Join a bmesh that already carries its own UVs (layer named like the body's) and deform
    weights (group indices matching mesh.vertex_groups) onto the body."""
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(obj)
    for g in mesh.vertex_groups:
        obj.vertex_groups.new(name=g.name)
    me.materials.append(mesh.data.materials[0])
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    mesh.select_set(True)
    bpy.context.view_layer.objects.active = mesh
    bpy.ops.object.join()


def add_work_jacket(rig, mesh, v: dict) -> None:
    """Open canvas work jacket worn over the shirt (Mr. Gray): a shell copied from the torso and
    arm surface and pushed out from the body, open down the front, with a visible edge
    thickness; an open-front hem band below the waist; a fold-over collar with pointed lapels;
    and lower patch pockets (jackets) or chest pocket flaps and buttons (shirts, see the
    "chest_pockets" and "buttons" keys). The front opening and the sleeve ends are cut with straight planes
    so the edges are clean. The shell keeps the body's UVs (the baked jacket fabric) and its
    exact skin weights, so it moves like the body under it. Faces that would sample the painted
    shirt strip take a flat jacket texel instead."""
    from mathutils.bvhtree import BVHTree
    j = v["jacket"]
    off, thick, open_half = j["offset"], j["thickness"], j["open_half"]
    neck, waist = psx.NECK_Z, psx.TROUSER_TOP
    hem_z = waist - j["hem_below_waist"]
    mw = mesh.matrix_world
    me = mesh.data
    front_half = sum(psx.MQ_HEAD_Y) * 0.5
    weights = _nearest_weights(mesh)
    bvh = BVHTree.FromPolygons([mw @ vert.co for vert in me.vertices],
                               [tuple(poly.vertices) for poly in me.polygons])
    fabric, tint, _scale = v["top"]
    # flat_scale: brightness of the flat parts relative to the fabric's mean colour (1.0 matches
    # the woven shell in unlit albedo; patterned cloth such as plaid reads darker, so < 1).
    scale = v["jacket"].get("flat_scale", 1.0)
    jacket_rgb = tuple(a * t * scale for a, t in zip(_fabric_average(fabric), tint))
    uv_jacket = _uv_of_colour(mesh, _lin_to_srgb(jacket_rgb))
    arm = me.color_attributes["arm_info"].data
    pos = [mw @ vert.co for vert in me.vertices]
    import numpy as np
    tex = next(n.image for n in me.materials[0].node_tree.nodes if n.type == "TEX_IMAGE" and n.image)
    tw, th = tex.size
    texels = np.empty(tw * th * 4, dtype=np.float32)
    tex.pixels.foreach_get(texels)
    texels = texels.reshape(th, tw, 4)[:, :, :3]
    want = np.array(_lin_to_srgb(jacket_rgb), dtype=np.float32)

    def off_colour(uvs: list) -> bool:
        """True if the face's average texel doesn't look like jacket fabric (shirt strip)."""
        c = np.mean([texels[min(th - 1, int(u.y * th)), min(tw - 1, int(u.x * tw))] for u in uvs],
                    axis=0)
        return float(np.abs(c - want).sum()) > 0.45

    def keep_vert(i: int) -> bool:
        t, is_arm = arm[i].color[0], arm[i].color[1] > 0.5
        if is_arm:
            return t < 1.0                  # up to the wrist; cut cleanly at sleeve_t below
        return waist - 0.12 < pos[i].z < neck + 0.004   # cut at the waist plane below

    # Body polygons (vertex indices, loop UVs) as they are before the shell is joined in.
    body_faces = [(list(poly.vertices), [me.uv_layers.active.data[li].uv.copy()
                                         for li in poly.loop_indices]) for poly in me.polygons]

    # ---- shell: outer surface copied from the body, cut with straight planes, then given
    # thickness (inner layer + rims along every open edge).
    bm = bmesh.new()
    uvl = bm.loops.layers.uv.new(me.uv_layers.active.name)
    dl = bm.verts.layers.deform.verify()
    src_uv = me.uv_layers.active.data
    # The body has duplicate vertices along its seams; weld them here, or the shell would get
    # open edges (and rims, showing as slits) along every seam.
    key_of = [tuple(round(c, 4) for c in p) for p in pos]
    normal_of = {}
    for i, k in enumerate(key_of):
        normal_of[k] = normal_of.get(k, Vector()) + mw.to_3x3() @ me.vertices[i].normal
    outer = {}
    for poly in me.polygons:
        idx = list(poly.vertices)
        if not all(keep_vert(i) for i in idx):
            continue
        loops = [src_uv[li].uv.copy() for li in poly.loop_indices]
        # Welding can collapse a corner (quad -> triangle); keep the distinct corners.
        uniq = []
        for i, uv in zip(idx, loops):
            if not uniq or key_of[uniq[-1][0]] != key_of[i]:
                uniq.append((i, uv))
        if len(uniq) > 1 and key_of[uniq[0][0]] == key_of[uniq[-1][0]]:
            uniq.pop()
        if len(uniq) < 3:
            continue
        idx, loops = [i for i, _ in uniq], [uv for _, uv in uniq]
        # A few body polygons wind the wrong way; face every copy away from the body.
        out_dir = sum((me.vertices[i].normal for i in idx), Vector())
        a0, a1, a2 = (pos[i] for i in idx[:3])
        if (a1 - a0).cross(a2 - a0).dot(out_dir) < 0.0:
            idx, loops = list(reversed(idx)), list(reversed(loops))
        for i in idx:
            k = key_of[i]
            if k not in outer:
                nv = bm.verts.new(pos[i] + normal_of[k].normalized() * off)
                for g in me.vertices[i].groups:
                    nv[dl][g.group] = g.weight
                outer[k] = nv
        verts = [outer[key_of[i]] for i in idx]
        if bm.faces.get(verts) is not None:
            continue                        # same polygon twice (duplicate faces)
        f = bm.faces.new(verts)
        for loop, uv in zip(f.loops, loops):
            loop[uvl].uv = uv

    # Straight cuts: split along every plane first, then delete (deleting between cuts would
    # take whole unsplit faces with it).
    cuts = []                               # (plane point, plane normal, drop(face centre))
    # Front opening: straight edges at x = +-open_half, waist to neck.
    for s in (1.0, -1.0):
        cuts.append((Vector((s * open_half, 0.0, 0.0)), Vector((1.0, 0.0, 0.0)),
                     lambda c: c.y < front_half and abs(c.x) < open_half and c.z < neck + 0.01))
    # Bottom edge: a level line just under the top of the hem band.
    cuts.append((Vector((0.0, 0.0, waist - 0.02)), Vector((0.0, 0.0, 1.0)),
                 lambda c: c.z < waist - 0.02 and abs(c.x) < 0.3))
    # Sleeve ends: a plane across each forearm at sleeve_t.
    for side in ("_l", "_r"):
        sh, el, wr = (rig.data.bones[n + side].head_local for n in ("arm", "forearm", "hand"))
        upper, lower = (el - sh).length, (wr - el).length
        axis = (wr - el).normalized()
        end = el + axis * (j["sleeve_t"] * (upper + lower) - upper)
        sx = 1.0 if wr.x > 0 else -1.0
        cuts.append((end, axis, lambda c, end=end, axis=axis, sx=sx:
                     c.x * sx > 0.2 and (c - end).dot(axis) > 0.0))
    for co, no, _drop in cuts:
        geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
        bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=co, plane_no=no)
    gone = [f for f in bm.faces if any(drop(f.calc_center_median()) for _co, _no, drop in cuts)]
    bmesh.ops.delete(bm, geom=gone, context="FACES")
    loose = [vert for vert in bm.verts if not vert.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    # Faces that sample the painted shirt strip (or an island margin) take a flat jacket texel.
    for f in bm.faces:
        if off_colour([loop[uvl].uv for loop in f.loops]):
            for loop in f.loops:
                loop[uvl].uv = uv_jacket
    # Thickness: an inner layer (offset - thickness from the body) and a rim on every open edge.
    bm.normal_update()
    inner = {}
    for vert in list(bm.verts):
        iv = bm.verts.new(vert.co - vert.normal * thick)
        for g, w in vert[dl].items():
            iv[dl][g] = w
        inner[vert] = iv
    rims = []
    for f in list(bm.faces):
        fi = bm.faces.new([inner[loop.vert] for loop in reversed(f.loops)])
        for loop, src in zip(fi.loops, reversed(f.loops)):
            loop[uvl].uv = src[uvl].uv
        for loop in f.loops:
            if loop.edge.is_boundary:
                rims.append((loop.vert, loop.link_loop_next.vert))
    for a, b2 in rims:                      # walked b2 -> a: winding matches the outer face
        f = bm.faces.new((b2, a, inner[a], inner[b2]))
        for loop in f.loops:
            loop[uvl].uv = uv_jacket
    for f in bm.faces:
        f.smooth = True                     # cloth: smooth, the low-poly facets read as panels
    n_faces = len(bm.faces)
    _join_bm(mesh, bm, "jacket_shell")

    def join(name, uv, build, smooth=False):
        b = bmesh.new()
        build(b)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        for f in b.faces:
            f.smooth = smooth
        _join_part(mesh, b, name, uv, weights)

    def surface(x: float, z: float, extra: float) -> Vector:
        """Point on the body front at (x, z), pushed out by extra along -Y."""
        hit = bvh.ray_cast(Vector((x, -1.0, z)), Vector((0.0, 1.0, 0.0)))[0]
        y = hit.y if hit is not None else -0.02
        return Vector((x, y - extra, z))

    # ---- hem: open-front band from the waist down, outline taken from the body
    torso = _body_points(mesh, arms=False)
    sides = 24
    band = [p for p in torso if hem_z - 0.02 < p.z < waist + 0.03]
    cy = sum(p.y for p in band) / len(band)
    dirs = [Vector((math.cos(2.0 * math.pi * k / sides), math.sin(2.0 * math.pi * k / sides), 0.0))
            for k in range(sides)]

    def radii_at(z0: float, z1: float) -> list:
        pts = [p for p in torso if z0 < p.z < z1] or band
        r = [max((p - Vector((0.0, cy, p.z))).dot(d) for p in pts) + off for d in dirs]
        return [(r[k - 1] + 2.0 * r[k] + r[(k + 1) % sides]) / 4.0 for k in range(sides)]

    r_top = radii_at(waist - 0.03, waist + 0.03)
    r_bot = [max(a, b2) + 0.008 for a, b2 in zip(r_top, radii_at(hem_z - 0.03, waist))]
    keep = [abs(math.degrees(math.atan2(d.y, d.x)) + 90.0) > j["hem_open_deg"] for d in dirs]

    def hem(b):
        rows = []
        for z, rr, dr in ((waist + 0.005, r_top, 0.0), (hem_z, r_bot, 0.0),
                          (hem_z, r_bot, -thick), (waist + 0.005, r_top, -thick)):
            rows.append([b.verts.new((d.x * (r + dr), cy + d.y * (r + dr), z))
                         for d, r in zip(dirs, rr)])
        for k in range(sides):
            k2 = (k + 1) % sides
            if not (keep[k] and keep[k2]):
                continue
            for i in range(4):
                r0, r1 = rows[i], rows[(i + 1) % 4]
                b.faces.new((r0[k], r0[k2], r1[k2], r1[k]))
        for k in range(sides):              # close the two front edges
            k2 = (k + 1) % sides
            if keep[k] != keep[k2]:
                e = k if keep[k] else k2
                b.faces.new((rows[0][e], rows[1][e], rows[2][e], rows[3][e]))
    if j.get("hem_texture") == "body":
        # Patterned cloth (plaid): each hem corner takes the UV of the shirt directly above it
        # (a ray at the same angle, 3-18 cm above the waist), so the pattern carries on below
        # the waist. Faces whose corners land on different UV islands get the flat texel.
        from mathutils.interpolate import poly_3d_calc

        def hem_uv(co: Vector):
            fz = (co.z - hem_z) / max(0.01, waist - hem_z)
            z = waist + 0.03 + 0.15 * fz
            d = Vector((co.x, co.y - cy, 0.0)).normalized()
            hit = bvh.ray_cast(Vector((d.x * 0.6, cy + d.y * 0.6, z)), -d)
            if hit[0] is None:
                return None
            vids, uvs = body_faces[hit[2]]
            w = poly_3d_calc([pos[i] for i in vids], hit[0])
            return sum((uv * wi for uv, wi in zip(uvs, w)), Vector((0.0, 0.0)))

        b = bmesh.new()
        hem(b)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        uvl2 = b.loops.layers.uv.new(me.uv_layers.active.name)
        dl2 = b.verts.layers.deform.verify()
        gidx = {g.name: g.index for g in mesh.vertex_groups}
        for vert in b.verts:
            for g, w in weights(vert.co).items():
                vert[dl2][gidx[g]] = w
        for f in b.faces:
            f.smooth = False
            uvs = [hem_uv(loop.vert.co) for loop in f.loops]
            if any(u is None for u in uvs) or max((u1 - u2).length for u1 in uvs for u2 in uvs) > 0.12:
                uvs = [Vector(uv_jacket)] * len(uvs)
            for loop, uv in zip(f.loops, uvs):
                loop[uvl2].uv = uv
        _join_bm(mesh, b, "jacket_hem")
    else:
        join("jacket_hem", uv_jacket, hem)

    # ---- lower patch pockets on the hem
    for s in ((1.0, -1.0) if j.get("lower_pockets", True) else ()):
        ang = math.radians(270.0 + s * 38.0)
        d = Vector((math.cos(ang), math.sin(ang), 0.0))
        k = round(ang / (2.0 * math.pi) * sides) % sides
        p = Vector((0.0, cy, 0.0)) + d * ((r_top[k] + r_bot[k]) * 0.5 + 0.001)
        rot = Quaternion((0.0, 0.0, 1.0), ang - math.pi * 0.5)
        join("jacket_pocket", uv_jacket, lambda b, p=p, rot=rot: (
            _box(b, (p.x, p.y, waist - 0.05), (0.1, 0.004, 0.08), rot),
            _box(b, (p.x + d.x * 0.002, p.y + d.y * 0.002, waist - 0.015), (0.104, 0.004, 0.022),
                 rot)))

    # ---- collar: a band folded over round the back of the neck, and two pointed lapels
    neck_pts = [p for p in pos if abs(p.z - neck) < 0.02 and abs(p.x) < 0.1]
    ncy = sum(p.y for p in neck_pts) / max(1, len(neck_pts))
    nr = max(abs(p.x) for p in neck_pts) if neck_pts else 0.06

    def collar(b):
        a_list = [math.radians(a) for a in range(-55, 236, 15)]
        rows = []
        for rr, z, dr in ((nr + 0.006, neck + 0.03, 0.0), (nr + 0.03, neck - 0.006, 0.0),
                          (nr + 0.03, neck - 0.006, -0.005), (nr + 0.006, neck + 0.03, -0.005)):
            rows.append([b.verts.new((math.cos(a) * (rr + dr), ncy + math.sin(a) * (rr + dr), z))
                         for a in a_list])
        n = len(a_list)
        for i in range(4):
            r0, r1 = rows[i], rows[(i + 1) % 4]
            for k in range(n - 1):
                b.faces.new((r0[k], r0[k + 1], r1[k + 1], r1[k]))
        for e in (0, n - 1):
            b.faces.new((rows[0][e], rows[1][e], rows[2][e], rows[3][e]))
    join("jacket_collar", uv_jacket, collar, smooth=True)

    def lapels(b):
        for s in (1.0, -1.0):
            shape = j.get("lapel", ((0.035, 0.0), (0.075, 0.005), (0.12, -0.09),
                                     (open_half + 0.008, -0.13)))
            corners = [surface(s * x, neck + dz, off + 0.004) for x, dz in shape]
            front = [b.verts.new(c) for c in corners]
            back = [b.verts.new(c + Vector((0.0, 0.004, 0.0))) for c in corners]
            b.faces.new(front)
            b.faces.new(list(reversed(back)))
            for k in range(4):
                k2 = (k + 1) % 4
                b.faces.new((front[k], back[k], back[k2], front[k2]))
    join("jacket_lapels", uv_jacket, lapels)

    # ---- chest pocket flaps and buttons (shirts)
    dark = j.get("button_rgb")
    uv_button = _uv_of_colour(mesh, _lin_to_srgb(dark)) if dark else uv_jacket
    if "chest_pockets" in j:
        px, ptop, pw = j["chest_pockets"]
        flap_z = neck - ptop - 0.016
        for s in (1.0, -1.0):
            p = surface(s * px, flap_z, off + 0.002)
            join("chest_pocket_flap", uv_jacket, lambda b, p=p: _box(b, p, (pw + 0.006, 0.008, 0.034)))
            q = surface(s * px, flap_z - 0.01, off + 0.007)
            join("pocket_button", uv_button, lambda b, q=q: _box(b, q, (0.008, 0.004, 0.008)))
    if "buttons" in j:
        side, top, count, step = j["buttons"]
        for k in range(count):
            z = neck - top - k * step
            q = surface(side * (open_half + 0.012), z, off + 0.003)
            join("shirt_button", uv_button, lambda b, q=q: _box(b, q, (0.009, 0.004, 0.009)))

    print(f"[make_retro_character] work jacket: shell {n_faces} faces, hem z {hem_z:.3f}")


def remove_head(mesh) -> None:
    """First-person body: delete the head and hair (vertices mostly skinned to head/neck, and
    the long hair)."""
    drop = {mesh.vertex_groups[n].index for n in ("head", "neck") if n in mesh.vertex_groups}
    hair = mesh.vertex_groups[HAIR_GROUP].index if HAIR_GROUP in mesh.vertex_groups else -1
    bm = bmesh.new()
    bm.from_mesh(mesh.data)
    deform = bm.verts.layers.deform.active
    gone = [vert for vert in bm.verts
            if sum(w for g, w in vert[deform].items() if g in drop) > 0.5
            or vert[deform].get(hair, 0.0) > 0.0]
    bmesh.ops.delete(bm, geom=gone, context="VERTS")
    bm.to_mesh(mesh.data)
    bm.free()
    print(f"[make_retro_character] headless: removed {len(gone)} vertices")


# ---------------------------------------------------------------- retarget

def _dir(rig, bone: str, child: str = "") -> Vector:
    b = rig.data.bones[bone]
    mw = rig.matrix_world.to_3x3()
    end = rig.data.bones[child].head_local if child else b.tail_local
    return (mw @ (end - b.head_local)).normalized()


def _side_map(src, tgt) -> dict:
    """BONE_MAP, swapping left/right if the source's Left bones sit on the other side."""
    sx = (src.matrix_world @ src.data.bones["LeftArm"].head_local).x
    tx = (tgt.matrix_world @ tgt.data.bones["arm_l"].head_local).x
    if sx * tx > 0:
        return dict(BONE_MAP)
    swap = {}
    for s, t in BONE_MAP.items():
        if t.endswith("_l"):
            t = t[:-2] + "_r"
        elif t.endswith("_r"):
            t = t[:-2] + "_l"
        swap[s] = t
    return swap


def retarget(src, tgt) -> None:
    bmap = _side_map(src, tgt)
    src_child = {"LeftArm": "LeftForeArm", "LeftForeArm": "LeftHand", "LeftUpLeg": "LeftLeg",
                 "LeftLeg": "LeftFoot", "RightArm": "RightForeArm", "RightForeArm": "RightHand",
                 "RightUpLeg": "RightLeg", "RightLeg": "RightFoot"}
    tgt_child = {"arm": "forearm", "forearm": "hand", "thigh": "calf", "calf": "foot"}
    s_mw, t_mw = src.matrix_world, tgt.matrix_world
    t_mw_q = t_mw.to_quaternion()

    # Rest: world rotations and the A-pose -> T-pose alignment per mapped bone.
    s_rest = {s: (s_mw @ src.data.bones[s].matrix_local).to_quaternion() for s in bmap}
    t_rest = {t: (t_mw @ tgt.data.bones[t].matrix_local).to_quaternion() for t in bmap.values()}
    align = {}
    for s, t in bmap.items():
        if t in NO_ALIGN:
            align[t] = Quaternion()
            continue
        stem, side = t[:-2], t[-2:]
        td = _dir(tgt, t, tgt_child[stem] + side if stem in tgt_child else "")
        sd = _dir(src, s, src_child.get(s, ""))
        align[t] = td.rotation_difference(sd)
    hips_rest = s_mw @ src.data.bones["Hips"].head_local
    pelvis_rest = t_mw @ tgt.data.bones[bmap["Hips"]].head_local
    hip_scale = pelvis_rest.z / max(1e-4, hips_rest.z)

    order = sorted(tgt.data.bones, key=lambda b: len(b.parent_recursive))
    inv = {t: s for s, t in bmap.items()}
    tgt.data.pose_position = "POSE"
    for pb in tgt.pose.bones:
        pb.rotation_mode = "QUATERNION"
    tgt.animation_data_create()
    scene = bpy.context.scene
    src_actions = [a for a in bpy.data.actions if a.name.startswith("src_")]
    for act in src_actions:
        src.animation_data.action = act
        if act.slots:
            src.animation_data.action_slot = act.slots[0]
        new = bpy.data.actions.new(act.name[4:])
        new.use_fake_user = True
        tgt.animation_data.action = new
        f0, f1 = int(act.frame_range[0]), int(act.frame_range[1])
        prev = {}
        for f in range(f0, f1 + 1):
            scene.frame_set(f)
            pose_arm = {}
            for b in order:
                rest_arm = b.matrix_local
                if b.parent:
                    unposed = pose_arm[b.parent.name] @ b.parent.matrix_local.inverted() @ rest_arm
                else:
                    unposed = rest_arm.copy()
                s = inv.get(b.name)
                if s is None:
                    pose_arm[b.name] = unposed
                    continue
                spb = src.pose.bones[s]
                d = (s_mw @ spb.matrix).to_quaternion() @ s_rest[s].inverted()
                want = t_mw_q.inverted() @ d @ align[b.name] @ t_rest[b.name]
                loc = unposed.translation
                if s == "Hips":
                    off = (s_mw @ spb.matrix).translation - hips_rest
                    loc = t_mw.inverted() @ (pelvis_rest + off * hip_scale)
                m = Matrix.LocRotScale(loc, want, None)
                pose_arm[b.name] = m
                basis = unposed.inverted() @ m
                pbt = tgt.pose.bones[b.name]
                q = basis.to_quaternion()
                if b.name in prev:
                    q.make_compatible(prev[b.name])
                prev[b.name] = q
                pbt.rotation_quaternion = q
                pbt.keyframe_insert("rotation_quaternion", frame=f, group=b.name)
                if s == "Hips":
                    pbt.location = basis.translation
                    pbt.keyframe_insert("location", frame=f, group=b.name)
    tgt.animation_data.action = None
    for pb in tgt.pose.bones:
        pb.matrix_basis.identity()
    print(f"[make_retro_character] retargeted {len(src_actions)} actions")


# ---------------------------------------------------------------- main

def main() -> None:
    args = parse_args()
    v = RETRO[args.variant]
    src = load_source(v["anim_from"])
    rig, mesh = load_target(v["body"])
    measure_target(rig, mesh)
    arm_info(rig, mesh)
    sources, skin, base = psx.build_head_source(args.variant, v)
    push_hair(mesh, sources[2])
    psx._bake_setup()
    body_img = bake_body(mesh, v, skin, args.tex)
    head_img = psx.bake_head(mesh, sources, skin, args.tex)
    photo = psx.face_photo_path(args.variant, args.face)
    if photo:
        head_img = psx.bake_face_photo(mesh, base, sources[1], head_img, skin, photo,
                                       psx._load_landmarks(args.variant, photo, args.landmarks),
                                       args.tex, hair=sources[2])
    psx.composite(mesh, body_img, head_img, args.tex)
    if "hair_mesh_bottom_z" in v:
        add_long_hair(mesh, sources[2], v["hair_mesh_bottom_z"], v["hair_rgb"])
    if v.get("skirt_mesh"):
        add_skirt(rig, mesh, v)
    if v.get("uniform_gear"):
        add_uniform_gear(rig, mesh, v)
    if "jacket" in v:
        add_work_jacket(rig, mesh, v)
    for o in list(bpy.data.objects):
        if o not in (rig, mesh, src):
            o.hide_render = True
    retarget(src, rig)
    # Drop the source rig and its actions so only the NPC is exported.
    for a in [a for a in bpy.data.actions if a.name.startswith("src_")]:
        bpy.data.actions.remove(a)
    for o in list(bpy.data.objects):
        if o not in (rig, mesh):
            bpy.data.objects.remove(o, do_unlink=True)
    if args.headless:
        remove_head(mesh)
    if args.out:
        psx.export_glb(rig, mesh, os.path.abspath(args.out))
    print(f"[make_retro_character] {args.variant}: actions {len(bpy.data.actions)}")


if __name__ == "__main__":
    main()
