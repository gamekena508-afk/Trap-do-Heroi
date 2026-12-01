class_name CapturasInimigos
extends Node
## Folha de contato dos inimigos: cada variante em pé, andando e atacando,
## num fundo neutro, para achar rig quebrado, escala errada e clipe ausente.
##
## Uso: HERO_INIMIGOS=1 xvfb-run godot --rendering-driver opengl3

const PASTA := "res://tests/provas/inimigos"
const VARIANTES := ["rato_guerreiro", "goblin", "orc", "cavaleiro_trevas",
	"cavaleiro_caos", "elfa_arqueira", "elfa_matriarca", "elfa_maga", "maga_fogo",
	"dragao_jovem", "vharkul"]

var relatorio := {"operation": "inventario_visual_inimigos", "variantes": {}}
var _mundo: Node3D
var _cam: Camera3D

func _ready() -> void:
	_rodar()

func _rodar() -> void:
	await get_tree().create_timer(0.6).timeout
	GameState.nova_partida()
	InventoryManager.resetar()
	if get_tree().current_scene:
		get_tree().current_scene.free()
	UIManager.fechar_tudo()
	UIManager.hud_visivel(false)
	RelogioMundo.pausado = true
	RelogioMundo.definir_hora(12.0)

	_mundo = Node3D.new()
	get_tree().root.add_child(_mundo)
	get_tree().current_scene = _mundo
	_mundo.add_child(WorldStyle.ambiente("vila"))
	var piso := MeshInstance3D.new()
	var plano := PlaneMesh.new()
	plano.size = Vector2(80, 80)
	piso.mesh = plano
	piso.material_override = VilaArte.mat(Color("6b7a52"))
	_mundo.add_child(piso)
	var chao := StaticBody3D.new()
	chao.collision_layer = 1
	var col := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(80, 2, 80)
	col.shape = caixa
	col.position = Vector3(0, -1, 0)
	chao.add_child(col)
	_mundo.add_child(chao)

	_cam = Camera3D.new()
	_cam.fov = 40.0
	_mundo.add_child(_cam)

	for variante in VARIANTES:
		await _retratar(variante)

	var caminho := ProjectSettings.globalize_path("res://tests/inventario_inimigos.json")
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(JSON.stringify(relatorio, "\t"))
	f.close()
	print("[inimigos] relatorio: ", caminho)
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0)

func _retratar(variante: String) -> void:
	var e := Inimigo.new()
	e.set_script(load("res://scripts/inimigo.gd"))
	e.set("variante", variante)
	_mundo.add_child(e)
	e.global_position = Vector3.ZERO
	await get_tree().create_timer(0.8).timeout

	var aabb := _aabb(e)
	var altura: float = maxf(aabb.size.y, 0.5)
	var dist: float = maxf(altura * 2.4, 3.0)
	relatorio["variantes"][variante] = {
		"tem_animation_player": e.animation_player != null,
		"tem_maquina": e.anim != null,
		"tem_esqueleto": e._modelo.find_child("Skeleton3D", true, false) != null,
		"clipes": e.animation_player.get_animation_list() if e.animation_player else [],
		"estados": e.anim.estados_ativos.keys() if e.anim else [],
		"escala_visual": e.escala_visual,
		"altura_medida_m": snappedf(altura, 0.01),
		"largura_medida_m": snappedf(aabb.size.x, 0.01),
		"pes_em_y": snappedf(aabb.position.y, 0.01),
		"aviso_em_y": snappedf(e._aviso.position.y, 0.01) if e._aviso else -1.0,
		"acessorios": _acessorios(e),
		"malhas": _malhas(e),
	}
	# parado
	_enquadrar(altura, dist)
	await get_tree().create_timer(0.3).timeout
	await _salvar("%s_parado.png" % variante)
	# andando: manda para um destino
	#
	# ⚠️ DEFEITO DO INSTRUMENTO, corrigido em 2026-08-28: a câmera era enquadrada
	# na ORIGEM enquanto o inimigo caminhava para (0, 0, 8). Ele chegava perto da
	# lente e a perspectiva de 40° inflava a cabeça — eu quase reportei isso como
	# defeito de esqueleto do goblin. A câmera agora acompanha o bicho, então o
	# tamanho na tela é o mesmo em toda pose e a comparação vale.
	e._ir_para(Inimigo.E.PATRULHA, 0.0)
	e._alvo_patrulha = Vector3(0, 0, 8)
	await get_tree().create_timer(0.9).timeout
	_enquadrar_em(e.global_position, altura, dist)
	await get_tree().create_timer(0.2).timeout
	await _salvar("%s_andando.png" % variante)
	# atacando
	e.global_position = Vector3.ZERO
	e._iniciar_ataque()
	await get_tree().create_timer(0.35).timeout
	_enquadrar(altura, dist)
	await get_tree().create_timer(0.15).timeout
	await _salvar("%s_atacando.png" % variante)
	e.free()

## Diagnóstico do BoneAttachment3D: quantos entraram, com que escala e onde a
## peça realmente parou no mundo. Sem isto, "sumiu da tela" não distingue
## "não anexou" de "anexou com escala zero" de "anexou dentro do corpo" — e essa
## confusão já custou três iterações cegas nesta sessão.
## Nome, contagem e peso de cada malha do modelo. Malha SEM `skin` num modelo
## rigado é peça solta: ela não acompanha o esqueleto e aparece deformada.
func _malhas(e: Node3D) -> Array:
	var fora := []
	if e._modelo == null:
		return fora
	for mi in e._modelo.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		fora.append({
			"nome": String(m.name),
			"vertices": m.mesh.get_faces().size() if m.mesh else 0,
			"tem_skin": m.skin != null,
			"visivel": m.visible,
		})
	return fora

func _acessorios(e: Node3D) -> Array:
	var fora := []
	for b in e.find_children("Acessorio_*", "BoneAttachment3D", true, false):
		var no: Node = b.get_child(0) if b.get_child_count() > 0 else null
		var ab := AABB()
		if no is Node3D:
			ab = _aabb(no as Node3D)
		fora.append({
			"nome": String(b.name),
			"osso": String(b.bone_name),
			"escala": str((no as Node3D).scale.snapped(Vector3.ONE * 0.001)) if no is Node3D else "",
			"tamanho_mundo_m": str(ab.size.snapped(Vector3.ONE * 0.01)),
			"centro_mundo": str(ab.get_center().snapped(Vector3.ONE * 0.01)),
		})
	return fora

func _enquadrar(altura: float, dist: float) -> void:
	_enquadrar_em(Vector3.ZERO, altura, dist)

## Mesmo enquadramento, ancorado onde o bicho está de verdade.
func _enquadrar_em(centro: Vector3, altura: float, dist: float) -> void:
	_cam.global_position = centro + Vector3(dist * 0.8, altura * 0.75, dist)
	_cam.look_at(centro + Vector3(0, altura * 0.45, 0))
	_cam.current = true

func _aabb(no: Node3D) -> AABB:
	var total := AABB()
	var primeiro := true
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.visible:
			continue
		var a: AABB = m.global_transform * m.get_aabb()
		if primeiro:
			total = a
			primeiro = false
		else:
			total = total.merge(a)
	return total

func _salvar(nome: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img == null:
		return
	var dir := ProjectSettings.globalize_path(PASTA)
	DirAccess.make_dir_recursive_absolute(dir)
	img.save_png("%s/%s" % [dir, nome])
	print("[prova] %s/%s" % [dir, nome])
