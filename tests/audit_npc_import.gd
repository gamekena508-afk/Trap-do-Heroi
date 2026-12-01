extends SceneTree

const MODELS := {
	"aldeao": "res://assets/modelos/aldeao/aldeao_rigged_anime.glb",
	"anao": "res://assets/modelos/anao/anao_rigged_anime.glb",
}

func _initialize() -> void:
	for role in MODELS:
		var path: String = MODELS[role]
		var scene := load(path) as PackedScene
		var model := scene.instantiate() as Node3D
		root.add_child(model)
		var bounds := ModelLib.aabb_local_de(model)
		print("[npc-audit] role=", role, " bounds=", bounds, " meshes=", model.find_children("*", "MeshInstance3D", true, false).size())
		for mesh_node in model.find_children("*", "MeshInstance3D", true, false):
			var mesh := mesh_node as MeshInstance3D
			print("[npc-audit] mesh=", mesh.name, " local_aabb=", mesh.get_aabb(), " transform=", mesh.transform)
		model.queue_free()
	quit()
