#!/usr/bin/env python3
"""Import a character GLB in a disposable Blender scene and record basic proof."""

import hashlib
import json
import sys
from pathlib import Path

import bpy
from mathutils import Vector


def look_at(obj: bpy.types.Object, target: Vector) -> None:
    obj.rotation_euler = (target - obj.location).to_track_quat("-Z", "Y").to_euler()


def main() -> None:
    args = sys.argv[sys.argv.index("--") + 1 :]
    if len(args) != 3:
        raise SystemExit("usage: blender -b --python audit_character_glb.py -- INPUT OUTPUT_JSON OUTPUT_PNG")

    input_path, json_path, png_path = map(Path, args)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=str(input_path))

    meshes = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
    armatures = [obj for obj in bpy.context.scene.objects if obj.type == "ARMATURE"]
    if not meshes:
        raise RuntimeError("GLB imported without mesh objects")

    corners = [obj.matrix_world @ Vector(corner) for obj in meshes for corner in obj.bound_box]
    low = Vector((min(v.x for v in corners), min(v.y for v in corners), min(v.z for v in corners)))
    high = Vector((max(v.x for v in corners), max(v.y for v in corners), max(v.z for v in corners)))
    center = (low + high) * 0.5
    size = high - low

    scene = bpy.context.scene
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

    for name, location, energy, size_light in (
        ("Key", center + Vector((-size.x, -size.y - 3.0, size.z)), 1100.0, 4.0),
        ("Fill", center + Vector((size.x, -size.y - 1.5, size.z * 0.4)), 650.0, 3.0),
        ("Rim", center + Vector((0.0, size.y + 2.0, size.z)), 900.0, 3.0),
    ):
        data = bpy.data.lights.new(name, "AREA")
        data.energy = energy
        data.shape = "DISK"
        data.size = size_light
        light = bpy.data.objects.new(name, data)
        scene.collection.objects.link(light)
        light.location = location
        look_at(light, center)

    png_path.parent.mkdir(parents=True, exist_ok=True)
    json_path.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.render.render(write_still=True)

    record = {
        "schema_version": 1,
        "operation": "audit_unrigged_character_glb",
        "status": "succeeded",
        "runtime": f"Blender {bpy.app.version_string}",
        "input": {
            "path": str(input_path),
            "bytes": input_path.stat().st_size,
            "sha256": hashlib.sha256(input_path.read_bytes()).hexdigest(),
        },
        "geometry": {
            "mesh_objects": len(meshes),
            "vertices": sum(len(obj.data.vertices) for obj in meshes),
            "polygons": sum(len(obj.data.polygons) for obj in meshes),
            "materials": sum(len(obj.data.materials) for obj in meshes),
            "dimensions_xyz": [round(value, 6) for value in size],
        },
        "rig": {
            "armatures": len(armatures),
            "bones": sum(len(obj.data.bones) for obj in armatures),
            "actions": sorted(action.name for action in bpy.data.actions),
        },
        "render": {
            "path": str(png_path),
            "width": scene.render.resolution_x,
            "height": scene.render.resolution_y,
        },
        "warnings": [
            "This audit does not prove deformation; rigged idle/walk/run/turn/attack checks remain required."
        ],
    }
    json_path.write_text(json.dumps(record, indent=2), encoding="utf-8")


if __name__ == "__main__":
    main()
