extends Node
## Efeitos visuais de gameplay: números de dano, textos flutuantes, pickups.

func numero_dano(pos: Vector3, valor: int, cor: Color = Color.WHITE) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var l := Label3D.new()
	l.text = "-%d" % valor
	l.font_size = 96
	l.outline_size = 18
	l.modulate = cor
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	cena.add_child(l)
	l.global_position = pos + Vector3(randf_range(-0.3, 0.3), 1.8, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 1.4, 0), 0.7)
	tw.tween_property(l, "modulate:a", 0.0, 0.7).set_delay(0.2)
	tw.chain().tween_callback(l.queue_free)

func texto_flutuante(pos: Vector3, texto: String, cor: Color = Color.WHITE) -> void:
	var cena := get_tree().current_scene
	if cena == null:
		return
	var l := Label3D.new()
	l.text = texto
	l.font_size = 72
	l.outline_size = 14
	l.modulate = cor
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	cena.add_child(l)
	l.global_position = pos + Vector3(0, 1.6, 0)
	var tw := l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "global_position", l.global_position + Vector3(0, 1.0, 0), 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.9).set_delay(0.3)
	tw.chain().tween_callback(l.queue_free)

## Poeira curta no chão: saída do pulo, aterrissagem, esquiva e passada.
func poeira(pos: Vector3, quantidade: int = 6, cor: Color = Color("cbb79a")) -> void:
	var cena := get_tree().current_scene
	if cena == null or quantidade <= 0:
		return
	var particulas := GPUParticles3D.new()
	particulas.amount = quantidade
	particulas.lifetime = 0.55
	particulas.one_shot = true
	particulas.explosiveness = 0.92
	particulas.emitting = true
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0, 1, 0)
	mat.spread = 55.0
	mat.initial_velocity_min = 0.7
	mat.initial_velocity_max = 1.9
	mat.gravity = Vector3(0, -3.2, 0)
	mat.scale_min = 0.06
	mat.scale_max = 0.16
	mat.damping_min = 1.5
	mat.damping_max = 3.0
	mat.color = cor
	particulas.process_material = mat
	var quad := QuadMesh.new()
	quad.size = Vector2(0.5, 0.5)
	var visual := StandardMaterial3D.new()
	visual.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	visual.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	visual.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	visual.albedo_color = cor
	visual.vertex_color_use_as_albedo = true
	quad.material = visual
	particulas.draw_pass_1 = quad
	cena.add_child(particulas)
	particulas.global_position = pos + Vector3(0, 0.08, 0)
	var tw := particulas.create_tween()
	tw.tween_interval(1.2)
	tw.tween_callback(particulas.queue_free)

func _ready() -> void:
	EventBus.dano_no_inimigo.connect(func(pos, valor): numero_dano(pos, valor, Color("ffd75e")))
	EventBus.dano_no_heroi.connect(func(valor): numero_dano(_pos_heroi(), valor, Color("ff5e5e")))
	EventBus.inimigo_morto.connect(_on_morte)

func _pos_heroi() -> Vector3:
	var h := get_tree().get_first_node_in_group("heroi")
	return h.global_position if h else Vector3.ZERO

func _on_morte(xp: int, ouro: int, pos: Vector3, _variante: String) -> void:
	texto_flutuante(pos, "+%d XP  +%d ouro" % [xp, ouro], Color("7ab648"))

## Item de equipamento que cai no chão e é coletado ao encostar.
func spawn_pickup(pos: Vector3, item: Dictionary) -> Area3D:
	var cena := get_tree().current_scene
	if cena == null:
		InventoryManager.adicionar(item)
		return null
	var area := Area3D.new()
	area.position = pos + Vector3(0, 0.6, 0)
	area.collision_mask = 2  # coletado pelo herói (layer 2)
	var col := CollisionShape3D.new()
	var esf := SphereShape3D.new()
	esf.radius = 0.9
	col.shape = esf
	area.add_child(col)
	var visual: Node3D
	var tipo := str(item.get("tipo", ""))
	var cor_raridade: Color = ItemDB.CORES_RARIDADE[int(item.get("raridade", 0))]
	var glb := "res://assets/modelos/%s/%s.glb" % [tipo, tipo]
	if ResourceLoader.exists(glb) and tipo in ["arma", "torso", "elmo", "escudo"]:
		visual = ModelLib.carregar(glb, 0.5)
	else:
		var mi := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.35, 0.35, 0.35)
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor_raridade
		mat.emission_enabled = true
		mat.emission = mat.albedo_color
		mi.material_override = mat
		visual = mi
	area.add_child(visual)
	var rotulo := Label3D.new()
	rotulo.text = item["nome"]
	rotulo.font_size = 40
	rotulo.outline_size = 10
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.modulate = cor_raridade
	rotulo.position = Vector3(0, 0.7, 0)
	area.add_child(rotulo)
	cena.add_child(area)
	var tw := visual.create_tween().set_loops()
	tw.set_parallel(true)
	tw.tween_property(visual, "position:y", 0.35, 0.7)
	tw.tween_property(visual, "rotation:y", TAU, 1.4)
	tw.chain()
	tw.tween_property(visual, "position:y", 0.0, 0.7)
	area.body_entered.connect(func(body):
		if body is Heroi and not body.morto:
			if InventoryManager.adicionar(item):
				AudioManager.sfx("coin")
				EventBus.toast.emit("Pegou: %s" % item["nome"], cor_raridade)
				tw.kill()
				area.queue_free()
	)
	return area
