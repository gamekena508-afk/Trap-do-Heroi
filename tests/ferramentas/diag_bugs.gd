class_name DiagBugs
extends Node
## Diagnóstico dos defeitos relatados pelo Pai em 2026-08-26 jogando de verdade.
## Mede antes de consertar: quantos monstros existem e a que distância, até onde
## vai o chão visível, quantas árvores são colhíveis e qual voz cada NPC usa.

var rel := {"operation": "diagnostico_bugs_relatados"}

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	await get_tree().create_timer(0.8).timeout
	GameState.nova_partida()
	InventoryManager.resetar()

	# ---------------- vila: vozes de NPC
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
	await get_tree().create_timer(2.5).timeout
	var vozes := {}
	for n in get_tree().get_nodes_in_group("npcs"):
		if not is_instance_valid(n):
			continue
		var t := str(n.tipo)
		var d = VozNpc.perfil(t) if VozNpc.has_method("perfil") else null
		vozes[t] = {
			"tem_perfil": d != null,
			"perfil": str(d) if d != null else "",
		}
	rel["vozes_npc"] = vozes
	rel["metodos_voz"] = _metodos(VozNpc)

	# ---------------- floresta: monstros, chão e árvores
	GameState.veio_da_floresta = false
	get_tree().change_scene_to_file("res://scenes/floresta.tscn")
	await get_tree().create_timer(4.0).timeout
	var mundo := get_tree().current_scene
	var heroi: Node3D = null
	for h in get_tree().get_nodes_in_group("heroi"):
		heroi = h
		break
	rel["heroi_pos"] = str(heroi.global_position.snapped(Vector3.ONE * 0.1)) if heroi else "ausente"

	var inimigos := get_tree().get_nodes_in_group("inimigos")
	var dists := []
	var visiveis := 0
	for e in inimigos:
		if not is_instance_valid(e) or heroi == null:
			continue
		var d: float = heroi.global_position.distance_to(e.global_position)
		dists.append(snappedf(d, 0.1))
		if e._modelo and e._modelo.visible:
			visiveis += 1
	dists.sort()
	rel["inimigos"] = {
		"total_na_cena": inimigos.size(),
		"com_modelo_visivel": visiveis,
		"distancias_m": dists,
		"mais_perto_m": dists[0] if dists.size() > 0 else -1.0,
		"chunks_carregados": mundo.chunks.size() if "chunks" in mundo else -1,
		"raio_chunks": mundo.RAIO_CHUNKS if "RAIO_CHUNKS" in mundo else -1,
		"clareira_raio_m": mundo.CLAREIRA if "CLAREIRA" in mundo else -1.0,
		"dist_simulacao_rala": Inimigo.DIST_SIMULACAO_RALA,
	}

	# chão: até onde a MALHA visível vai, e até onde a COLISÃO vai
	var terreno := mundo.find_child("Terreno", true, false) as MeshInstance3D
	var lado := 0.0
	if terreno and terreno.mesh is PlaneMesh:
		lado = (terreno.mesh as PlaneMesh).size.x
	var forma := ""
	for corpo in mundo.find_children("*", "StaticBody3D", false, false):
		for f in corpo.find_children("*", "CollisionShape3D", true, false):
			if f.shape:
				forma = f.shape.get_class()
				break
		if forma != "":
			break
	rel["chao"] = {
		"malha_visivel_lado_m": lado,
		"malha_alcance_do_centro_m": lado * 0.5,
		"forma_de_colisao": forma,
		"colisao_infinita": forma == "WorldBoundaryShape3D",
	}

	# árvores colhíveis
	var recursos := []
	for r in get_tree().get_nodes_in_group("recursos"):
		if not is_instance_valid(r) or heroi == null:
			continue
		recursos.append(snappedf(heroi.global_position.distance_to(r.global_position), 0.1))
	recursos.sort()
	rel["recursos"] = {
		"no_grupo_recursos": recursos.size(),
		"distancias_m": recursos.slice(0, 10),
		"por_chunk_configurado": mundo.ARVORES_COLHIVEIS if "ARVORES_COLHIVEIS" in mundo else -1,
		"interagiveis_perto_do_heroi": heroi._interagiveis.size() if heroi else -1,
	}
	rel["grupos_na_cena"] = _grupos()

	var caminho := ProjectSettings.globalize_path("res://tests/diag_bugs.json")
	var f2 := FileAccess.open(caminho, FileAccess.WRITE)
	f2.store_string(JSON.stringify(rel, "\t"))
	f2.close()
	print("[diag] relatorio: ", caminho)
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0)

func _metodos(o: Object) -> Array:
	var fora := []
	for m in o.get_method_list():
		var n := str(m["name"])
		if not n.begins_with("_") and not n.begins_with("get_") \
				and not n.begins_with("set_") and not n.begins_with("is_"):
			fora.append(n)
	return fora

func _grupos() -> Dictionary:
	var g := {}
	for nome in ["inimigos", "recursos", "npcs", "heroi", "interagivel", "baus"]:
		g[nome] = get_tree().get_nodes_in_group(nome).size()
	return g
