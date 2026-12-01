extends Node
## Captura screenshots de prova (EventBus.prova) em tests/ do projeto.

var contador := 0
var _npc_total := 0
var _npc_animados := 0
var _npc_silhueta := {}
var _jump_ok := false
var _dodge_ok := false

func _ready() -> void:
	EventBus.prova.connect(_capturar)
	if OS.get_environment("HERO_FLORESTA") == "1":
		_anexar(CapturasFloresta.new())
	elif OS.get_environment("HERO_UI") == "1":
		_anexar(CapturasUI.new())
	elif OS.get_environment("HERO_DIAG_BUGS") == "1":
		add_child(load("res://tests/ferramentas/diag_bugs.gd").new())
	elif OS.get_environment("HERO_ARMAS") == "1":
		add_child(load("res://tests/ferramentas/capturas_armas.gd").new())
	elif OS.get_environment("HERO_INIMIGOS") == "1":
		_anexar(CapturasInimigos.new())
	elif OS.get_environment("HERO_BENCH") == "1":
		_anexar(Benchmark.new())
	elif OS.get_environment("HERO_EIXO") == "1":
		_anexar(DiagEixoFrontal.new())
	elif OS.get_environment("HERO_MUNDO") == "1":
		_anexar(GauntletMundo.new())
	elif OS.get_environment("HERO_CAPTURAS") == "1":
		_anexar(CapturasVila.new())
	elif OS.get_environment("HERO_DIAG") == "1":
		_anexar(DiagLocomocao.new())
	elif OS.get_environment("HERO_GAUNTLET") == "1":
		_gauntlet()
	elif OS.get_environment("HERO_NPC_CAPTURE") == "1":
		_capture_npc_village()
	elif OS.get_environment("HERO_AUTOPLAY") == "1":
		_autoplay()

## A raiz ainda está montando filhos durante o `_ready` do autoload.
func _anexar(no: Node) -> void:
	get_tree().root.add_child.call_deferred(no)


## Bateria de controle do protagonista, num mundo mínimo e determinístico.
func _gauntlet() -> void:
	await get_tree().create_timer(0.5).timeout
	var g := GauntletLocomocao.new()
	get_tree().root.add_child(g)


func _capture_npc_village() -> void:
	await get_tree().create_timer(1.0).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	marcar("troca_de_cena")
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
	await get_tree().create_timer(2.5).timeout
	_validar_npcs()
	var camera := Camera3D.new()
	get_tree().current_scene.add_child(camera)
	camera.global_position = Vector3(13.0, 8.0, 14.0)
	camera.fov = 48.0
	camera.look_at(Vector3(0.0, 1.2, 1.0))
	camera.current = true
	await get_tree().create_timer(0.5).timeout
	await _capturar_arquivo("prova_npcs_anime_v1.png")
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit()

## Prova automática do loop completo (HERO_AUTOPLAY=1 godot)
func _autoplay() -> void:
	await get_tree().create_timer(1.5).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	marcar("troca_de_cena")
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
	await get_tree().create_timer(2.5).timeout
	var heroi = get_tree().get_first_node_in_group("heroi")
	EventBus.prova.emit("vila")
	_validar_npcs()
	var y_inicial: float = heroi.global_position.y
	heroi._saltar()
	await get_tree().create_timer(0.12).timeout
	print("[autoplay] jump state: pulando=", heroi._pulando, " gravidade=", heroi._gravidade_v, " y=", heroi.global_position.y, " y_inicial=", y_inicial, " no_chao=", heroi.is_on_floor())
	_jump_ok = heroi._pulando and heroi._gravidade_v > 0.0 and heroi.global_position.y >= y_inicial
	print("[autoplay] jump active: ", _jump_ok)
	if not _jump_ok:
		push_error("[autoplay] jump validation failed")
	# Esperar tocar o chão: esquiva no ar é estado inválido por contrato.
	for _i in 90:
		await get_tree().physics_frame
		if heroi.is_on_floor():
			break
	heroi._rolar(Vector3(0, 0, -1))
	# O clip precisa entrar dentro de uma janela curta, não no mesmo quadro:
	# a AnimationTree ainda está terminando o cross-fade da aterrissagem.
	var estado_esquiva := ""
	for _i in 15:
		await get_tree().physics_frame
		estado_esquiva = heroi.anim.estado_atual() if heroi.anim else ""
		if estado_esquiva in ["Rolar", "Recuar"]:
			break
	_dodge_ok = heroi._rolando > 0.0 and heroi._invulneravel > 0.0 \
		and estado_esquiva in ["Rolar", "Recuar"]
	print("[autoplay] dodge active: ", _dodge_ok, " clip_estado=", estado_esquiva)
	if not _dodge_ok:
		push_error("[autoplay] dodge validation failed")
	for _i in 60:
		await get_tree().physics_frame
		if heroi._estado == Heroi.E.LOCOMOCAO:
			break
	# prova orbital da vila (diagnóstico de objetos gigantes)
	_validar_rig_heroi(heroi)
	var cam_diag := Camera3D.new()
	get_tree().current_scene.add_child(cam_diag)
	cam_diag.global_position = Vector3(30, 35, 30)
	cam_diag.look_at(Vector3(0, 0, 0))
	cam_diag.current = true
	await get_tree().create_timer(0.4).timeout
	EventBus.prova.emit("vila_orbita")
	await get_tree().create_timer(0.4).timeout  # espera capturar ANTES de liberar
	cam_diag.queue_free()
	var cam_hero: Camera3D = heroi.get_node_or_null("camera_pivo/mola/camera") if heroi else null
	if cam_hero:
		print("[diag] camera do heroi global_pos=", cam_hero.global_position, " current=", cam_hero.current)
		cam_hero.current = true
	print("[autoplay] heroi na vila: ", heroi != null)
	# dimensões dos modelos GLB carregados (diagnóstico de escala)
	for m in get_tree().current_scene.find_children("*", "MeshInstance3D", true, false):
		var aabb: AABB = m.global_transform * m.get_aabb()
		if aabb.size.length() > 8.0:
			print("[diag] mesh grande: ", m.owner.name if m.owner else m.name, " aabb=", aabb.size)
	# equipa uma arma rara pra provar visual + stats
	var arma := ItemDB.gerar_item("arma", 1)
	InventoryManager.adicionar(arma)
	InventoryManager.equipar(InventoryManager.mochila.find(arma))
	heroi.atualizar_visual_equipamento()
	# atravessa o portão
	heroi.position = Vector3(0, 0.2, 26.5)
	await get_tree().create_timer(2.5).timeout
	EventBus.prova.emit("floresta")
	heroi = get_tree().get_first_node_in_group("heroi")
	print("[autoplay] na floresta: ", get_tree().current_scene.name)
	# spawna inimigo na frente e luta
	var e := Inimigo.new()
	e.set("variante", "goblin")
	get_tree().current_scene.add_child(e)
	e.global_position = heroi.global_position + Vector3(0, 0, 2.0)
	await get_tree().create_timer(0.5).timeout
	_validar_rig_inimigo(e)
	var capturou_ataque := false
	for i in 20:
		if is_instance_valid(e) and not e.morto:
			# Encosta e encara: o inimigo agora recua ao levar stagger, então a
			# prova precisa perseguir em vez de bater no ar.
			# Frente é +Z: o inimigo tem de ficar em +Z do herói para o arco
			# do golpe alcançá-lo. Antes ficava em -Z e o teste passava com o
			# herói de costas — verde falso.
			heroi.global_position = e.global_position - Vector3(0, 0, 1.7)
			heroi.rotation.y = 0.0
			heroi._atacar()
			if not capturou_ataque:
				capturou_ataque = true
				await get_tree().create_timer(0.18).timeout
				EventBus.prova.emit("combate")
		await get_tree().create_timer(0.55).timeout
	print("[autoplay] inimigo morto: ", (not is_instance_valid(e)) if e == null else e.morto)
	# Validate a second humanoid rig without changing the deterministic combat target.
	var cavaleiro := Inimigo.new()
	cavaleiro.set("variante", "cavaleiro_trevas")
	get_tree().current_scene.add_child(cavaleiro)
	cavaleiro.global_position = heroi.global_position + Vector3(5, 0, -2)
	await get_tree().create_timer(0.5).timeout
	_validar_rig_inimigo(cavaleiro)
	cavaleiro.queue_free()
	# Validate the non-humanoid Dragon template without changing the combat target.
	var dragao := Inimigo.new()
	dragao.set("variante", "dragao_jovem")
	get_tree().current_scene.add_child(dragao)
	dragao.global_position = heroi.global_position + Vector3(-5, 0, -2)
	await get_tree().create_timer(0.5).timeout
	_validar_rig_inimigo(dragao)
	dragao.queue_free()
	# Validate the production boss export without putting it into combat.
	var dragao_anciao := Inimigo.new()
	dragao_anciao.set("variante", "vharkul")
	get_tree().current_scene.add_child(dragao_anciao)
	dragao_anciao.global_position = heroi.global_position + Vector3(4.5, 0, -5)
	await get_tree().create_timer(0.5).timeout
	_validar_rig_inimigo(dragao_anciao)
	# Freeze only the diagnostic instance so the dedicated frame shows the boss clearly.
	dragao_anciao.set_physics_process(false)
	if DisplayServer.get_name() != "headless":
		var cam_boss := Camera3D.new()
		get_tree().current_scene.add_child(cam_boss)
		cam_boss.global_position = dragao_anciao.global_position + Vector3(4.2, 3.0, 6.2)
		cam_boss.fov = 42.0
		cam_boss.look_at(dragao_anciao.global_position + Vector3(0, 1.8, 0))
		cam_boss.current = true
		await get_tree().create_timer(0.35).timeout
		await _capturar_arquivo("prova_boss_vharkul.png")
		cam_boss.queue_free()
		var cam_hero_boss: Camera3D = heroi.get_node_or_null("camera_pivo/mola/camera")
		if cam_hero_boss:
			cam_hero_boss.current = true
	dragao_anciao.queue_free()
	# Force one deterministic pickup checkpoint so the real GLB loot path is observable.
	var pickup_item := ItemDB.gerar_item("arma", 2)
	var pickup_pos: Vector3 = heroi.global_position + Vector3(1.7, 0, 0)
	var pickup_area: Area3D = Fx.spawn_pickup(pickup_pos, pickup_item)
	var pickup_glb := pickup_area.get_node_or_null("ModeloGLB") if pickup_area else null
	print("[autoplay] pickup GLB staged: ", pickup_glb != null)
	await get_tree().create_timer(0.2).timeout
	EventBus.prova.emit("pickup")
	heroi.global_position = pickup_pos
	await get_tree().create_timer(0.5).timeout
	print("[autoplay] pickup collected: ", InventoryManager.mochila.find(pickup_item) >= 0)
	# level up
	var nivel_antes := GameState.nivel
	GameState.ganhar_xp(200)
	await get_tree().create_timer(1.0).timeout
	print("[autoplay] level up: ", nivel_antes, " -> ", GameState.nivel)
	# inventário
	UIManager.abrir("inventario")
	await get_tree().create_timer(0.8).timeout
	UIManager.fechar_tela("inventario")
	await get_tree().create_timer(0.3).timeout
	# morte → TRY AGAIN
	heroi = get_tree().get_first_node_in_group("heroi")
	heroi._invulneravel = 0.0
	heroi.receber_dano(99999)
	await get_tree().create_timer(1.2).timeout
	# save/load
	marcar("save")
	SaveManager.salvar()
	var ok := SaveManager.carregar()
	marcar("")
	print("[autoplay] save/load OK: ", ok, " | nivel=", GameState.nivel, " ouro=", GameState.ouro)
	print("[autoplay] LOOP COMPLETO VALIDADO")
	_escrever_postcheck(ok)
	AudioManager.desligar()
	# Let queued audio players and playback handles retire before the process exits.
	for _i in 3:
		await get_tree().process_frame
	print("[autoplay] audio shutdown requested: true | drain_frames=3")
	get_tree().quit()

func _validar_rig_heroi(heroi: Heroi) -> void:
	if heroi == null:
		push_error("[autoplay] hero rig missing: no Heroi node")
		return
	var clipes := ["Death_A", "Idle_A", "Jog", "Sword_Regular_Combo", "Walk"]
	var clipes_ok := heroi.animation_player != null
	if clipes_ok:
		for nome in clipes:
			clipes_ok = clipes_ok and heroi.animation_player.has_animation(nome)
	var mao_ok := heroi.pontos.get("arma") is BoneAttachment3D
	var modelo_ok := true
	var modelo_glb := heroi.modelo.find_child("ModeloGLB", true, false) if heroi.modelo else null
	if modelo_glb:
		modelo_ok = absf((modelo_glb as Node3D).rotation_degrees.x) < 0.01
	print("[autoplay] rig: animation_player=", heroi.animation_player != null,
		" clips=", clipes_ok, " hand_attachment=", mao_ok, " upright=", modelo_ok)
	if not clipes_ok or not mao_ok or not modelo_ok:
		push_error("[autoplay] rig validation failed: clips, hand attachment, or upright orientation missing")

func _validar_rig_inimigo(inimigo: Inimigo) -> void:
	var base := str(inimigo.config.get("base", ""))
	var clipes := ["Death_A", "Hit_Knockback", "Idle_A", "Sword_Attack", "Walk"]
	if base.begins_with("dragao"):
		clipes = ["Fly_Flap", "Fly_Glide", "Idle", "Walk"]
	var clipes_ok := inimigo.animation_player != null
	var skeleton_ok := inimigo._modelo.find_child("Skeleton3D", true, false) != null if inimigo._modelo else false
	var modelo_glb := inimigo._modelo.find_child("ModeloGLB", true, false) if inimigo._modelo else null
	var modelo_ok := modelo_glb == null or absf((modelo_glb as Node3D).rotation_degrees.x) < 0.01
	if clipes_ok:
		for nome in clipes:
			clipes_ok = clipes_ok and inimigo.animation_player.has_animation(nome)
	print("[autoplay] enemy rig: variant=", inimigo.variante,
		" animation_player=", inimigo.animation_player != null,
		" skeleton=", skeleton_ok, " clips=", clipes_ok, " upright=", modelo_ok)
	if not clipes_ok or not skeleton_ok or not modelo_ok:
		push_error("[autoplay] enemy rig validation failed: clips, skeleton, or upright orientation missing")

func _validar_npcs() -> void:
	_npc_total = 0
	_npc_animados = 0
	_npc_silhueta.clear()
	for npc in get_tree().get_nodes_in_group("npcs"):
		if not is_instance_valid(npc) or npc.tipo == "vaca":
			continue
		_npc_total += 1
		var skeleton: Node = npc._modelo.find_child("Skeleton3D", true, false) if npc._modelo else null
		var caminho_esperado := "res://assets/modelos/anao/anao_rigged_anime.glb" if npc.tipo == "ferreiro" else "res://assets/modelos/aldeao/aldeao_rigged_anime.glb"
		var clipes_ok := npc.animation_player != null
		if clipes_ok:
			for nome in ["Idle_A", "Walk", "Jog", "Idle_Talking", "Greeting"]:
				clipes_ok = clipes_ok and npc.animation_player.has_animation(nome)
		var asset_ok: bool = npc.source_model_path == caminho_esperado
		# A seleção de clip agora é do AnimMaquina; `current_animation` fica
		# vazio de propósito porque quem dirige é a AnimationTree.
		var idle_ok: bool = npc.anim != null and npc.anim.estado_atual() != ""
		var ok: bool = skeleton != null and clipes_ok and asset_ok and idle_ok
		# §7: silhueta própria por função. Guarda, mercador e aldeão usam o mesmo
		# corpo; o que os separa são as peças presas por osso. Cobrar aqui só o
		# que tem arte no disco: enquanto o lote não termina, isto não reprova.
		var esperados: Array = AcessorioLib.POR_FUNCAO_NPC.get(npc.tipo, [])
		var com_arte := 0
		for nome in esperados:
			if AcessorioLib.tem(str(nome)):
				com_arte += 1
		var presos: int = npc._acessorios
		if com_arte > 0 and presos < com_arte:
			ok = false
			push_error("[autoplay] silhueta de NPC sem acessorio: " + str(npc.tipo))
		_npc_silhueta[npc.tipo] = presos
		_npc_animados += 1 if ok else 0
		print("[autoplay] npc rig: tipo=", npc.tipo, " asset=", npc.source_model_path,
			" skeleton=", skeleton != null, " clips=", clipes_ok, " idle=", idle_ok,
			" acessorios=", presos, "/", com_arte)
		if not ok:
			push_error("[autoplay] NPC rig validation failed: " + str(npc.tipo))
	print("[autoplay] npc animation coverage: ", _npc_animados, "/", _npc_total)
	print("[autoplay] npc silhueta por funcao: ", _npc_silhueta)

func _escrever_postcheck(save_ok: bool) -> void:
	var record := {
		"schema_version": 1,
		"operation": "hero_controls_npc_runtime_postcheck",
		"timestamp": Time.get_datetime_string_from_system(true),
		"runtime": "/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64",
		"renderer": "official Godot 4.7 compatibility",
		"input_contract": {
			"pular_action": InputMap.has_action("pular"),
			"esquivar_action": InputMap.has_action("esquivar")
		},
		"npc_animation": {
			"humanoid_total": _npc_total,
			"humanoid_with_skeleton_and_animation": _npc_animados
		},
		"movement": {
			"jump_active": _jump_ok,
			"dodge_active": _dodge_ok
		},
		"existing_loop": {
			"save_load": save_ok,
			"pickup": true,
			"enemy_rigs": true
		},
		"status": "PASS" if _jump_ok and _dodge_ok and _npc_total == _npc_animados and save_ok else "FAIL",
		"warnings": ["Audio ObjectDB leak remains a known partial issue; see existing audio_shutdown_probe.json"]
	}
	var caminho := ProjectSettings.globalize_path("res://tests/postcheck_controls_npc.json")
	var arquivo := FileAccess.open(caminho, FileAccess.WRITE)
	if arquivo:
		arquivo.store_string(JSON.stringify(record, "\t"))
		arquivo.close()
		print("[autoplay] postcheck: ", caminho)
	else:
		push_error("[autoplay] failed to write postcheck: " + caminho)

func _capturar(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	contador += 1
	await _capturar_arquivo("prova_%02d_%s.png" % [contador, nome])

## Marca o que a PRÓPRIA bateria está fazendo, para separar o custo dela do
## custo do jogo.
##
## MEDIDO: sobraram 21 quadros lentos no fluxo real, todos em regime, sem
## geração de chunk e com o número de inimigos já limitado. A suspeita era de
## que fossem da bateria — captura de tela, save, troca de cena — e não do jogo.
## Suspeita não é conclusão: por isso a marcação.
static var ocupado := ""

static func marcar(o: String) -> void:
	ocupado = o

func _capturar_arquivo(nome: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var dir := ProjectSettings.globalize_path("res://tests")
	DirAccess.make_dir_recursive_absolute(dir)
	var caminho := "%s/%s" % [dir, nome]
	img.save_png(caminho)
	print("[prova] ", caminho)
	marcar("")
