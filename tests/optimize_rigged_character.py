#!/usr/bin/env python3
"""Decimate a rigged GLB in staging while preserving armature data and actions."""

import hashlib
import json
import sys
from pathlib import Path

import bpy


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1 :]
    if len(args) != 4:
        raise SystemExit(
            "usage: blender -b --python optimize_rigged_character.py -- INPUT OUTPUT_GLB OUTPUT_JSON TARGET_POLYGONS"
        )

    input_path, output_path, json_path = map(Path, args[:3])
    target_polygons = int(args[3])
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(input_path))

    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    before = sum(len(obj.data.polygons) for obj in meshes)
    if not meshes or not armatures or before <= 0:
        raise RuntimeError("expected a rigged GLB with meshes and an armature")
    ratio = min(1.0, max(0.02, target_polygons / before))

    for armature in armatures:
        if armature.animation_data is not None:
            armature.animation_data.action = None
    bpy.context.scene.frame_set(0)

    for mesh in meshes:
        bpy.context.view_layer.objects.active = mesh
        mesh.select_set(True)
        modifier = mesh.modifiers.new(name="RuntimeDecimate", type="DECIMATE")
        modifier.ratio = ratio
        modifier.use_collapse_triangulate = True
        bpy.ops.object.modifier_apply(modifier=modifier.name)
        mesh.select_set(False)

    after = sum(len(obj.data.polygons) for obj in meshes)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    json_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=str(output_path),
        export_format="GLB",
        export_animations=True,
        export_skins=True,
        export_morph=False,
    )

    record = {
        "schema_version": 1,
        "operation": "optimize_rigged_character_glb",
        "status": "succeeded",
        "runtime": f"Blender {bpy.app.version_string}",
        "input": {
            "path": str(input_path),
            "bytes": input_path.stat().st_size,
            "sha256": hashlib.sha256(input_path.read_bytes()).hexdigest(),
            "polygons": before,
        },
        "parameters": {
            "target_polygons": target_polygons,
            "decimate_ratio": ratio,
        },
        "output": {
            "path": str(output_path),
            "bytes": output_path.stat().st_size,
            "sha256": hashlib.sha256(output_path.read_bytes()).hexdigest(),
            "polygons": after,
        },
        "warnings": [
            "The optimized output must pass the full post-export deformation and visual audit before promotion."
        ],
    }
    json_path.write_text(json.dumps(record, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
