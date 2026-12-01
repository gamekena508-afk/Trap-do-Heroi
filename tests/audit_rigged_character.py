#!/usr/bin/env python3
"""Audit a rigged humanoid GLB and measure animation deformation in Blender."""

import hashlib
import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def look_at(obj: bpy.types.Object, target: Vector) -> None:
    obj.rotation_euler = (target - obj.location).to_track_quat("-Z", "Y").to_euler()


def evaluated_vertices(mesh_obj: bpy.types.Object) -> list[Vector]:
    depsgraph = bpy.context.evaluated_depsgraph_get()
    evaluated = mesh_obj.evaluated_get(depsgraph)
    mesh = evaluated.to_mesh()
    try:
        return [evaluated.matrix_world @ vertex.co for vertex in mesh.vertices]
    finally:
        evaluated.to_mesh_clear()


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1 :]
    if len(args) != 4:
        raise SystemExit(
            "usage: blender -b --python audit_rigged_character.py -- INPUT OUTPUT_JSON OUTPUT_PNG REQUIRED_CSV"
        )

    input_path, json_path, png_path = map(Path, args[:3])
    required_actions = [name for name in args[3].split(",") if name]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(input_path))

    scene = bpy.context.scene
    meshes = [obj for obj in scene.objects if obj.type == "MESH"]
    armatures = [obj for obj in scene.objects if obj.type == "ARMATURE"]
    skinned = [obj for obj in meshes if any(modifier.type == "ARMATURE" for modifier in obj.modifiers)]
    actions = {action.name: action for action in bpy.data.actions}
    if not armatures or not skinned:
        raise RuntimeError("rigged GLB requires an armature and at least one skinned mesh")

    armature = armatures[0]
    if armature.animation_data is None:
        armature.animation_data_create()
    deformation = {}
    for action_name in required_actions:
        action = actions.get(action_name)
        if action is None:
            deformation[action_name] = {"present": False, "max_vertex_delta": 0.0}
            continue
        armature.animation_data.action = action
        frame_start, frame_end = action.frame_range
        scene.frame_set(round(frame_start))
        start = evaluated_vertices(skinned[0])
        sample_frame = round((frame_start + frame_end) * 0.5)
        scene.frame_set(sample_frame)
        sample = evaluated_vertices(skinned[0])
        max_delta = max((a - b).length for a, b in zip(start, sample)) if start and sample else 0.0
        deformation[action_name] = {
            "present": True,
            "frame_start": frame_start,
            "frame_end": frame_end,
            "sample_frame": sample_frame,
            "max_vertex_delta": max_delta,
            "non_zero": max_delta > 0.0001,
        }

    preview_action = actions.get("Walk") or actions.get("Idle_A") or next(iter(actions.values()))
    armature.animation_data.action = preview_action
    scene.frame_set(round(sum(preview_action.frame_range) * 0.5))
    corners = [obj.matrix_world @ Vector(corner) for obj in meshes for corner in obj.bound_box]
    low = Vector((min(v.x for v in corners), min(v.y for v in corners), min(v.z for v in corners)))
    high = Vector((max(v.x for v in corners), max(v.y for v in corners), max(v.z for v in corners)))
    center = (low + high) * 0.5
    size = high - low

    scene.render.engine = "BLENDER_EEVEE"
    scene.render.resolution_x = 720
    scene.render.resolution_y = 900
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.filepath = str(png_path)
    if scene.world is None:
        scene.world = bpy.data.worlds.new("AuditWorld")
    scene.world.color = (0.035, 0.035, 0.045)

    camera_data = bpy.data.cameras.new("AuditCamera")
    camera = bpy.data.objects.new("AuditCamera", camera_data)
    scene.collection.objects.link(camera)
    camera.location = center + Vector((0.0, -max(size.x, size.z) * 2.4, size.z * 0.05))
    camera_data.lens = 58
    look_at(camera, center)
    scene.camera = camera
    for name, location, energy in (
        ("Key", center + Vector((-size.x, -size.y - 3.0, size.z)), 1100.0),
        ("Fill", center + Vector((size.x, -size.y - 1.5, size.z * 0.4)), 650.0),
        ("Rim", center + Vector((0.0, size.y + 2.0, size.z)), 900.0),
    ):
        data = bpy.data.lights.new(name, "AREA")
        data.energy = energy
        data.shape = "DISK"
        data.size = 4.0
        light = bpy.data.objects.new(name, data)
        scene.collection.objects.link(light)
        light.location = location
        look_at(light, center)

    png_path.parent.mkdir(parents=True, exist_ok=True)
    json_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.render.render(write_still=True)

    required_ok = all(
        deformation.get(name, {}).get("present") and deformation.get(name, {}).get("non_zero")
        for name in required_actions
    )
    record = {
        "schema_version": 1,
        "operation": "audit_rigged_humanoid_glb",
        "status": "passed_static_and_deformation" if required_ok else "failed_required_animation_gate",
        "runtime": f"Blender {bpy.app.version_string}",
        "input": {
            "path": str(input_path),
            "bytes": input_path.stat().st_size,
            "sha256": hashlib.sha256(input_path.read_bytes()).hexdigest(),
        },
        "rig": {
            "armatures": len(armatures),
            "bones": sum(len(obj.data.bones) for obj in armatures),
            "mesh_objects": len(meshes),
            "skinned_meshes": [obj.name for obj in skinned],
            "actions": sorted(actions),
        },
        "deformation": deformation,
        "render": {
            "action": preview_action.name,
            "path": str(png_path),
            "width": scene.render.resolution_x,
            "height": scene.render.resolution_y,
        },
        "warnings": [
            "Numerical deformation does not replace visual shoulder, hip, knee, hand, and beard inspection."
        ],
    }
    json_path.write_text(json.dumps(record, indent=2), encoding="utf-8")
    if not required_ok:
        raise RuntimeError("one or more required animations are absent or static")


if __name__ == "__main__":
    main()
