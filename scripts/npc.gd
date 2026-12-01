class_name Npc
extends CharacterBody3D
## NPC da vila (ferreiro, mercador, guarda, aldeão, vaca).
##
## Rotina real por horário: trabalha de dia, conversa na praça no fim da tarde,
## recolhe-se em casa à noite e dorme. Encara o jogador durante a conversa e
## reage a perigo. A seleção de clip é do `AnimMaquina`, não de `play()` solto.

enum E { PARADO, ANDANDO, TRABALHANDO, CONVERSANDO, DORMINDO, ASSUSTADO }

const VEL_ANDAR := 1.5
const VEL_APRESSADO := 3.0
const GRAVIDADE := 18.0
const CLIPS_BIBLIOTECA: PackedStringArray = [
	"Idle_Talking", "Greeting", "Idle_FoldArms", "Idle_Lantern", "Sitting_Idle",
	"Sleeping", "Chop_Tree", "Farm_Harvest", "Farm_Watering", "Fixing_Kneeling",
	"Idle_Hurt", "Confused", "Angry", "Yes", "Head_Nod", "Reject", "Push",
	"Walk_Formal", "Sprint",
]
const CLIPS_PROPRIOS: PackedStringArray = ["Idle_A", "Walk", "Jog"]

## Clip de trabalho por função.
##
## Escolhido para fazer sentido PARADO no ponto de trabalho de cada um. O
## mercador usava `Push` e parecia empurrar carroça invisível no meio da praça;
## o aldeão colhia lavoura no calçamento. Ambos foram trocados.
const TRABALHO_POR_TIPO := {
	"ferreiro": "Fixing_Kneeling",   # ajoelhado na bigorna
	"mercador": "Idle_FoldArms",     # de braços cruzados na porta da loja
	"guarda": "Idle_Shield",         # postura de guarda
	"aldeao": "Idle_Subtle",         # em pé, respirando
}

var tipo := "aldeao"
var prompt_texto := "Falar"
var animation_player: AnimationPlayer
var anim: AnimMaquina
var source_model_path := ""

var _modelo: Node3D
var _estado: int = E.PARADO
var _destino := Vector3.ZERO
var _tem_destino := false
var _casa := Vector3.ZERO
var _trabalho := Vector3.ZERO
var _praca := Vector3.ZERO
var _tem_rotina := false
var _atividade_atual := ""
var _olhar_para: Node3D = null
var _t_conversa := 0.0
var _emperrado := 0.0
var _ultima_pos := Vector3.ZERO
var _nome_label: Label3D
var _acessorios := 0

# ------------------------------------------------------------- construção

func _ready() -> void:
	add_to_group("npcs")
	collision_layer = 8
	collision_mask = 1
	floor_snap_length = 0.4
	if tipo == "vaca":
		prompt_texto = "Acariciar a vaca"
	else:
		add_to_group("interagivel")
	var col := CollisionShape3D.new()
	var caps := CapsuleShape3D.new()
	caps.radius = 0.35
	caps.height = 1.5
	col.shape = caps
	col.position = Vector3(0, 0.75, 0)
	add_child(col)
	RelogioMundo.hora_mudou.connect(_avaliar_agenda)
	CristaisManager.seguranca_mudou.connect(_ao_mudar_seguranca)
	_ultima_pos = global_position

func chamar_modelo(glb: String, cor: Color) -> void:
	_modelo = Node3D.new()
	add_child(_modelo)
	var caminho_modelo := glb
	source_model_path = caminho_modelo
	if ResourceLoader.exists(caminho_modelo):
		# MEDIDO no caso `bugs_do_pai`: com 0.8 a vaca entrou com
		# 1,19 × 0,80 × 0,69 m — um bezerro. O 0.8 servia para a cápsula
		# procedural antiga, não para o modelo rigado.
		# Vaca real: ~1,4 m de cernelha.
		var altura := 1.4 if tipo == "vaca" else (1.4 if tipo == "ferreiro" else 1.8)
		var m: Node3D = ModelLib.carregar(caminho_modelo, altura)
		_modelo.add_child(m)
		animation_player = m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_configurar_animacoes()
	else:
		var mi := MeshInstance3D.new()
		var caps := CapsuleMesh.new()
		caps.radius = 0.32
		caps.height = 1.3
		mi.mesh = caps
		var mat := StandardMaterial3D.new()
		mat.albedo_color = cor
		mi.material_override = mat
		mi.position = Vector3(0, 0.85, 0)
		_modelo.add_child(mi)
		if tipo == "vaca":
			_modelo.scale = Vector3(1.4, 1.0, 1.8)
	# Silhueta própria por função, por osso — sem gerar um corpo por papel.
	_acessorios = AcessorioLib.equipar_npc(_modelo, tipo)
	_nome_label = Label3D.new()
	_nome_label.text = _nome_bonito()
	_nome_label.font_size = 40
	_nome_label.outline_size = 10
	_nome_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_nome_label.modulate = Color("f0e6c8")
	_nome_label.position = Vector3(0, 2.1, 0)
	# O nome é AJUDA DE INTERAÇÃO, não decoração de cenário. Visto de longe, oito
	# etiquetas flutuando poluem o quadro e competem com o que importa; a praça
	# capturada às 13 h tinha seis delas sobre as casas.
	#
	# Some com a distância, com margem para o sumiço não ser um corte seco.
	_nome_label.visibility_range_end = 14.0
	_nome_label.visibility_range_end_margin = 5.0
	_nome_label.visibility_range_fade_mode = \
		GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
	# Vaca não tem nome próprio para anunciar.
	_nome_label.visible = tipo != "vaca"
	add_child(_nome_label)

## Mapa de estados do NPC: clips de vida de vila, sem combate.
func _mapa_estados() -> Dictionary:
	var m := {
		"Falar": "Idle_Talking",
		"Saudar": "Greeting",
		"Dormir": "Sleeping",
		"Sentar": "Sitting_Idle",
		"Assustado": "Idle_Hurt",
		"Confuso": "Confused",
		"Bravo": "Angry",
		"Concordar": "Yes",
		"Negar": "Reject",
	}
	var trabalho: String = TRABALHO_POR_TIPO.get(tipo, "Farm_Harvest")
	m["Trabalhar"] = trabalho
	return m

func _configurar_animacoes() -> void:
	if animation_player == null:
		return
	for nome in ["Idle_A", "Idle", "Rest_Pose", "Walk", "Jog"]:
		if animation_player.has_animation(nome):
			animation_player.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	var chave_rig := "%s|%s" % [source_model_path, tipo]
	if animation_player.has_animation("Idle_A"):
		var proprios := PackedStringArray(CLIPS_PROPRIOS)
		proprios.append_array(PackedStringArray(["Idle_Talking", "Greeting"]))
		AnimLib.preparar(animation_player, chave_rig, proprios, CLIPS_BIBLIOTECA)
		anim = AnimMaquina.construir(animation_player,
			[["Idle_A", 0.0], ["Walk", VEL_ANDAR], ["Jog", VEL_APRESSADO]],
			_mapa_estados(), chave_rig)
	elif animation_player.has_animation("Idle") and animation_player.has_animation("Walk"):
		# Rig de QUADRÚPEDE (vaca, template Horse do Mesh2Motion): os clipes se
		# chamam `Idle`, `Walk`, `Trot`, `Run` e **não** existe `Idle_A`. Injetar
		# a biblioteca humana aqui deformaria o bicho, então só os clipes do
		# próprio rig entram.
		AnimLib.preparar(animation_player, chave_rig,
			PackedStringArray(["Idle", "Walk", "Trot", "Run"]),
			PackedStringArray())
		var pontos := [["Idle", 0.0], ["Walk", VEL_ANDAR]]
		if animation_player.has_animation("%s/Trot" % AnimLib.LIB):
			pontos.append(["Trot", VEL_APRESSADO])
		anim = AnimMaquina.construir(animation_player, pontos,
			{"Ocioso": "Idle"}, chave_rig)
	if anim == null:
		for nome in ["Idle_A", "Idle", "Rest_Pose"]:
			if animation_player != null and animation_player.has_animation(nome):
				animation_player.play(nome)
				break

# ---------------------------------------------------------------- rotina

## Define os três pontos da agenda deste NPC.
func definir_rotina(casa: Vector3, trabalho: Vector3, praca: Vector3) -> void:
	_casa = casa
	_trabalho = trabalho
	_praca = praca
	_tem_rotina = true
	_avaliar_agenda(RelogioMundo.hora)

## Agenda por faixa de horário. O destino é sempre um ponto válido do mapa.
func _avaliar_agenda(hora: float) -> void:
	if not _tem_rotina or tipo == "vaca" or _estado == E.CONVERSANDO:
		return
	var destino := _trabalho
	var atividade := "Trabalhar"
	if hora >= 21.0 or hora < 6.5:
		destino = _casa
		atividade = "Dormir"
	elif hora < 8.0:
		destino = _casa
		atividade = ""
	elif hora >= 12.0 and hora < 13.5:
		destino = _praca
		atividade = "Sentar"
	elif hora >= 18.0 and hora < 21.0:
		destino = _praca
		atividade = "Falar"
	if CristaisManager.fator_ameaca() >= 1.0 and not CristaisManager.area_segura():
		destino = _casa
		atividade = ""
	_destino = destino
	_tem_destino = true
	_atividade_atual = atividade

func _ao_mudar_seguranca(_segura: bool) -> void:
	_avaliar_agenda(RelogioMundo.hora)

func _ao_perigo() -> void:
	_estado = E.ASSUSTADO
	if anim and anim.tem("Assustado"):
		anim.ir_para("Assustado")
	_destino = _casa
	_tem_destino = true

# ------------------------------------------------------------------- laço

func _physics_process(delta: float) -> void:
	if tipo == "vaca":
		_passo_vaca(delta)
		return
	if _t_conversa > 0.0:
		_t_conversa -= delta
		if _t_conversa <= 0.0 and _estado == E.CONVERSANDO:
			_estado = E.PARADO
			_olhar_para = null
			_avaliar_agenda(RelogioMundo.hora)

	if _estado == E.CONVERSANDO:
		_frear(delta)
		if is_instance_valid(_olhar_para):
			_encarar(_olhar_para.global_position, delta)
	elif _tem_destino and global_position.distance_to(_destino) > 1.0:
		_caminhar(delta)
	else:
		_frear(delta)
		_chegou()

	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = -1.0
	move_and_slide()
	_detectar_emperramento(delta)
	if anim:
		var v := Vector2(velocity.x, velocity.z).length()
		anim.definir_velocidade(v, delta)
		if v > 0.25 and _estado != E.CONVERSANDO:
			anim.ir_para(AnimMaquina.LOCOMOCAO)

func _caminhar(delta: float) -> void:
	_estado = E.ANDANDO
	var apressado := CristaisManager.fator_ameaca() >= 1.0 or _estado == E.ASSUSTADO
	var vel := VEL_APRESSADO if apressado else VEL_ANDAR
	var para := _destino - global_position
	para.y = 0.0
	var dir := para.normalized()
	# Desvio simples: se há obstáculo à frente, contorna pelo lado mais livre.
	dir = _desviar(dir)
	var v := Vector2(velocity.x, velocity.z).move_toward(
		Vector2(dir.x, dir.z) * vel, 10.0 * delta)
	velocity.x = v.x
	velocity.z = v.y
	_encarar(global_position + dir, delta)

func _desviar(dir: Vector3) -> Vector3:
	var espaco := get_world_3d().direct_space_state
	var origem := global_position + Vector3(0, 0.9, 0)
	var consulta := PhysicsRayQueryParameters3D.create(origem, origem + dir * 1.6, 1)
	consulta.exclude = [get_rid()]
	if espaco.intersect_ray(consulta).is_empty():
		return dir
	for lado in [1.0, -1.0]:
		var alternativa := dir.rotated(Vector3.UP, lado * 0.9)
		var q := PhysicsRayQueryParameters3D.create(origem, origem + alternativa * 1.6, 1)
		q.exclude = [get_rid()]
		if espaco.intersect_ray(q).is_empty():
			return alternativa
	return dir.rotated(Vector3.UP, PI)

## Caminho bloqueado por tempo demais: desiste do destino e reavalia.
func _detectar_emperramento(delta: float) -> void:
	if _estado != E.ANDANDO:
		_emperrado = 0.0
		return
	if global_position.distance_to(_ultima_pos) < 0.02:
		_emperrado += delta
	else:
		_emperrado = 0.0
	_ultima_pos = global_position
	if _emperrado > 2.5:
		_emperrado = 0.0
		_tem_destino = false
		_estado = E.PARADO

func _chegou() -> void:
	if _estado == E.ANDANDO or _estado == E.PARADO:
		match _atividade_atual:
			"Dormir":
				_estado = E.DORMINDO
			"Trabalhar":
				_estado = E.TRABALHANDO
			_:
				_estado = E.PARADO
		if anim and _atividade_atual != "" and anim.tem(_atividade_atual):
			anim.ir_para(_atividade_atual)

func _frear(delta: float) -> void:
	var v := Vector2(velocity.x, velocity.z).move_toward(Vector2.ZERO, 12.0 * delta)
	velocity.x = v.x
	velocity.z = v.y

func _encarar(alvo: Vector3, delta: float) -> void:
	var para := alvo - global_position
	para.y = 0.0
	if para.length() < 0.05:
		return
	rotation.y = lerp_angle(rotation.y, atan2(para.x, para.z), 1.0 - exp(-8.0 * delta))

func _passo_vaca(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVIDADE * delta
	else:
		velocity.y = -1.0
	move_and_slide()
	if animation_player == null and _modelo != null:
		# Keep the missing-asset fallback visibly alive instead of a rigid placeholder.
		_modelo.position.y = sin(Time.get_ticks_msec() * 0.002) * 0.018

# --------------------------------------------------------------- interação

func _nome_bonito() -> String:
	match tipo:
		"ferreiro": return "Ferreiro Brunno"
		"mercador": return "Mercador Tobi"
		"guarda": return "Guarda Rui"
		"vaca": return "Muuu"
	return "Aldeão"

func interagir() -> void:
	AudioManager.sfx("click")
	if tipo == "vaca":
		Fx.texto_flutuante(global_position, "Muuuu!", Color("f0ede6"))
		return
	_estado = E.CONVERSANDO
	_t_conversa = 6.0
	_olhar_para = get_tree().get_first_node_in_group("heroi")
	if anim:
		if anim.tem("Saudar"):
			anim.ir_para("Saudar")
		elif anim.tem("Falar"):
			anim.ir_para("Falar")
	Dialogo.abrir(self)

## Chamado pelo sistema de diálogo enquanto a conversa segue.
func manter_conversa(segundos: float) -> void:
	_estado = E.CONVERSANDO
	_t_conversa = maxf(_t_conversa, segundos)
	if anim and anim.tem("Falar"):
		anim.ir_para("Falar")

func encerrar_conversa() -> void:
	_t_conversa = 0.0
	_estado = E.PARADO
	_olhar_para = null
	_avaliar_agenda(RelogioMundo.hora)

## Abre a tela ligada à função, quando existir.
func abrir_servico() -> void:
	match tipo:
		"ferreiro":
			UIManager.abrir("ferreiro")
		"mercador":
			UIManager.abrir("loja")
		"guarda":
			UIManager.abrir("quests")
