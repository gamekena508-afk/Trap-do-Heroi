class_name Heroi
extends CharacterBody3D
## Protagonista em 3ª pessoa.
##
## Autoridade única de estado: `_estado` decide quem escreve `velocity` e
## `rotation.y` em cada quadro. Nenhum tween deforma o modelo — todo pulo,
## esquiva, golpe e dano usa clip real do rig (ver `AnimLib`/`AnimMaquina`).

enum E { LOCOMOCAO, PULO, AR, POUSO, ESQUIVA, ATAQUE, DANO, MORTE }

# --- locomoção ---
const VEL_ANDAR := 2.4
const VEL_CORRER := 5.8
const VEL_SPRINT := 8.2
const ACEL_CHAO := 30.0
const FREIO_CHAO := 34.0
const ACEL_AR := 9.0
const FREIO_AR := 2.5
const GIRO := 16.0            ## rad/s do amortecimento exponencial do giro
const ZONA_MORTA := 0.12

# --- salto ---
const GRAVIDADE := 22.0
const MULT_QUEDA := 1.35      ## queda mais pesada que a subida: arco legível
const IMPULSO_PULO := 7.4
const VEL_TERMINAL := -30.0
const COIOTE := 0.12          ## janela após sair do chão em que o pulo vale
const BUFFER_PULO := 0.14     ## janela antes de tocar o chão em que o pulo fica guardado
const QUEDA_FORTE := 4.0      ## metros de queda que trocam o pouso normal pelo de três pontos

# --- esquiva ---
const DIST_ESQUIVA := 4.3
## Integral do perfil `1 - f^2.6` no intervalo [0,1] é 1 - 1/3.6 = 0.7222.
## O fator abaixo é o inverso: garante que a distância percorrida seja
## exatamente DIST_ESQUIVA, e não 1,9x ela como na primeira versão.
const NORMAL_PERFIL_ESQUIVA := 1.0 / 0.72222
const CD_ESQUIVA := 0.75
const IFRAME_INICIO := 0.10   ## fração da duração do clip
const IFRAME_FIM := 0.62

# --- combate ---
const COMBO := ["Golpe_A", "Golpe_B", "Golpe_C"]
const MULT_COMBO := [1.0, 1.15, 1.55]
const JANELA_GOLPE := [0.28, 0.55]   ## fração do clip em que o arco machuca
const JANELA_COMBO := 0.55           ## fração a partir da qual o próximo golpe encadeia
const CANCELA_APOS := 0.35           ## fração a partir da qual esquiva cancela o golpe
const ALCANCE_GOLPE := 2.4
const COS_ARCO := 0.5                # ~60 graus
const AVANCO_GOLPE := 1.5            ## empurrão curto para frente durante o golpe

# --- câmera ---
const CAM_ALTURA := 1.55
const CAM_DIST := 4.2
const CAM_PITCH_MIN := -58.0
const CAM_PITCH_MAX := 20.0
const VEL_CAM_ANALOGICO := 2.6
const CAM_FOV := 62.0
const CAM_FOV_CORRIDA := 70.0
const CAM_SEG := 0.28                ## folga do SpringArm para não entrar no corpo
const ALCANCE_MIRA := 18.0

var hp: float = 100.0
var camera_pivo: Node3D
var mola: SpringArm3D
var camera: Camera3D
var modelo: Node3D
var animation_player: AnimationPlayer
var anim: AnimMaquina
var arma_pivo: Node3D
var pontos := {}  # slot -> Node3D (arma, torso, elmo, escudo)
var morto := false
var sensibilidade := 0.0026
var alvo_travado: Node3D = null

var _estado: int = E.LOCOMOCAO
var _t_estado := 0.0                 ## tempo dentro do estado atual
var _dur_estado := 0.0               ## duração prevista do estado atual
var _golpe := 0
var _golpe_aplicado := false
var _encadear := false
var _combo_janela := 0.0
## Segundo Fôlego já foi gasto nesta ida ao mundo? Zera ao descansar/renascer.
var _folego_usado := false

# --- guarda (§12/§13) ---
## Bloqueio é SEGURAR. Os primeiros `JANELA_APARO` segundos da guarda são
## **aparo**: anulam o dano e atordoam quem bateu. Depois disso a guarda vira
## bloqueio comum, que só reduz. Sem essa distinção, segurar a tecla seria
## sempre a jogada certa e o combate perderia leitura.
const JANELA_APARO := 0.22
const REDUCAO_GUARDA := 0.45
var _guarda := false
var _t_guarda := 0.0
var _inicio_guarda := 0.0
var _roll_cd := 0.0
var _invulneravel := 0.0
var _dir_esquiva := Vector3.FORWARD
var _coiote := 0.0
var _buffer_pulo := 0.0
var _y_maximo := 0.0
var _giro_alvo := 0.0
var _interagiveis: Array = []
var _prompt: Label3D
var _hitstop := 0.0
var _tremor := 0.0
var _passo := 0.0

## Compatibilidade com validações e cenas antigas.
var _pulando: bool:
	get: return _estado == E.PULO or _estado == E.AR
var _rolando: float:
	get: return maxf(_dur_estado - _t_estado, 0.0) if _estado == E.ESQUIVA else 0.0
var _atacando: bool:
	get: return _estado == E.ATAQUE
var _gravidade_v: float:
	get: return velocity.y

# ---------------------------------------------------------------- construção

func _ready() -> void:
	add_to_group("heroi")
	collision_layer = 2
	collision_mask = 1
	floor_snap_length = 0.35
	floor_max_angle = deg_to_rad(50.0)
	var col := CollisionShape3D.new()
	var caps := CapsuleShape3D.new()
	caps.radius = 0.4
	caps.height = 1.7
	col.shape = caps
	col.position = Vector3(0, 0.85, 0)
	add_child(col)
	_construir_camera()
	_construir_modelo()
	_aplicar_equipamentos()
	hp = GameState.hp_max() if GameState.hp_atual < 0.0 else minf(GameState.hp_atual, GameState.hp_max())
	EventBus.hp_heroi_mudou.emit(hp, GameState.hp_max())
	EventBus.heroi_renasceu.emit()
	_prompt = Label3D.new()
	_prompt.font_size = 48
	_prompt.outline_size = 10
	_prompt.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_prompt.visible = false
	add_child(_prompt)
	_prompt.position = Vector3(0, 2.3, 0)
	_giro_alvo = rotation.y
	sensibilidade = float(Config.ler("sensibilidade", 0.0026))

func _construir_camera() -> void:
	camera_pivo = Node3D.new()
	camera_pivo.name = "CameraPivo"
	camera_pivo.position = Vector3(0, CAM_ALTURA, 0)
	camera_pivo.top_level = true
	add_child(camera_pivo)
	mola = SpringArm3D.new()
	mola.name = "Mola"
	mola.spring_length = CAM_DIST
	mola.margin = CAM_SEG
	mola.collision_mask = 1
	mola.rotation_degrees.x = -14.0
	camera_pivo.add_child(mola)
	camera = Camera3D.new()
	camera.name = "Camera"
	mola.add_child(camera)
	camera.fov = CAM_FOV
	camera.near = 0.08
	mola.add_excluded_object(get_rid())
	camera.current = true

func _construir_modelo() -> void:
	modelo = Node3D.new()
	modelo.name = "Modelo"
	add_child(modelo)
	var glb := "res://assets/modelos/heroi/heroi_rigged.glb"
	var rigged := ResourceLoader.exists(glb)
	if not rigged:
		glb = "res://assets/modelos/heroi/heroi.glb"
	if ResourceLoader.exists(glb):
		# The promoted Mesh2Motion export is already Y-up; do not rotate it into the ground.
		var m := ModelLib.carregar(glb, 1.8)
		modelo.add_child(m)
		animation_player = m.find_child("AnimationPlayer", true, false) as AnimationPlayer
		_configurar_animacoes()
	else:
		_placeholder()
	# Prefer a real hand bone so equipment follows imported animation poses.
	pontos["arma"] = _ponto_bone("hand_r", Vector3(0.45, 1.0, 0.15))
	pontos["torso"] = _ponto(Vector3(0, 1.1, 0))
	pontos["elmo"] = _ponto(Vector3(0, 1.75, 0))
	pontos["escudo"] = _ponto_bone("hand_l", Vector3(-0.45, 1.0, 0.1))

## Clips reais transferidos da biblioteca Mesh2Motion (mesmo esqueleto de 66
## ossos). Sem isso o pulo caía em `Idle_A` e a esquiva caía em `Jog`.
const CLIPS_BIBLIOTECA: PackedStringArray = [
	"Jump_Start", "Jump_Air", "Jump_Land", "Land_Three_Point",
	"Roll", "Backflip", "Dodge_Left", "Dodge_Right",
	"Sprint", "Run_Anime", "Walk_Backwards", "Strafe_left", "Strafe_right",
	"Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C",
	"Sword_Attack_Air", "Sword_Block",
	"Hit_Chest", "Hit_Head", "Hit_Knockback",
	"Interact", "Consume", "Victory", "Idle_Sword", "PickUp", "Chest_Open",
]
const CLIPS_PROPRIOS: PackedStringArray = [
	"Idle_A", "Walk", "Jog", "Death_A", "Sword_Regular_Combo",
]

func _configurar_animacoes() -> void:
	if animation_player == null:
		return
	for nome in ["Idle_A", "Jog", "Walk"]:
		if animation_player.has_animation(nome):
			animation_player.get_animation(nome).loop_mode = Animation.LOOP_LINEAR
	AnimLib.preparar(animation_player, "heroi", CLIPS_PROPRIOS, CLIPS_BIBLIOTECA)
	anim = AnimMaquina.construir(animation_player, [
		["Idle_A", 0.0], ["Walk", VEL_ANDAR], ["Jog", VEL_CORRER], ["Sprint", VEL_SPRINT],
	], AnimMaquina.ESTADOS, "heroi")
	if anim == null:
		# Rig sem biblioteca: mantém o comportamento antigo em vez de travar.
		animation_player.play("Idle_A")

func _ponto(pos: Vector3) -> Node3D:
	var p := Node3D.new()
	p.position = pos
	modelo.add_child(p)
	return p

func _ponto_bone(nome: String, fallback: Vector3) -> Node3D:
	var skeleton := modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton and skeleton.find_bone(nome) >= 0:
		var attachment := BoneAttachment3D.new()
		attachment.name = "Ponto_%s" % nome
		attachment.bone_name = nome
		skeleton.add_child(attachment)
		return attachment
	return _ponto(fallback)

func _placeholder() -> void:
	var corpo := MeshInstance3D.new()
	var caps := CapsuleMesh.new()
	caps.radius = 0.32
	caps.height = 1.3
	corpo.mesh = caps
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("d9a066")  # pele morena clara
	corpo.material_override = mat
	corpo.position = Vector3(0, 0.85, 0)
	modelo.add_child(corpo)
	# cabelo vermelho
	var cabelo := MeshInstance3D.new()
	var esf := SphereMesh.new()
	esf.radius = 0.24
	esf.height = 0.34
	cabelo.mesh = esf
	var mmat := StandardMaterial3D.new()
	mmat.albedo_color = Color("d43a2f")
	cabelo.material_override = mmat
	cabelo.position = Vector3(0, 1.72, 0)
	modelo.add_child(cabelo)
	# porrete placeholder na mão
	arma_pivo = Node3D.new()
	arma_pivo.position = Vector3(0.45, 1.0, 0.15)
	modelo.add_child(arma_pivo)
	var clube := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.06
	cil.bottom_radius = 0.09
	cil.height = 0.9
	clube.mesh = cil
	var cmat := StandardMaterial3D.new()
	cmat.albedo_color = Color("6e4a2a")
	clube.material_override = cmat
	clube.rotation_degrees.z = -20.0
	clube.position = Vector3(0, 0.3, 0)
	arma_pivo.add_child(clube)

func _aplicar_equipamentos() -> void:
	# porrete inicial some quando uma arma é equipada
	if arma_pivo:
		arma_pivo.visible = InventoryManager.equipado["arma"] == null
	# remove equipamentos antigos visuais
	for slot in pontos:
		for f in pontos[slot].get_children():
			f.queue_free()
	for slot in InventoryManager.equipado:
		var it = InventoryManager.equipado[slot]
		if it == null:
			continue
		var glb := "res://assets/modelos/%s/%s.glb" % [slot, slot]
		var altura_arma := 0.72
		# A malha da arma vem da FAMÍLIA (§13), não do slot: sem isto, o machado
		# e a lança seriam espada na tela e só mudariam nos números — que é
		# exatamente a "progressão só de número" que o documento reprova.
		if slot == "arma":
			var perfil := Maestria.perfil()
			if ResourceLoader.exists(str(perfil["glb"])):
				glb = str(perfil["glb"])
			altura_arma = {"espada": 0.72, "machado": 1.05, "lanca": 1.85}.get(
				Maestria.familia_atual, 0.72)
		var no: Node3D = Node3D.new()
		if ResourceLoader.exists(glb):
			var alturas := {"arma": altura_arma, "torso": 0.6, "elmo": 0.35, "escudo": 0.55}
			var m := ModelLib.carregar(glb, alturas.get(slot, 0.5))
			# MEDIDO em `tests/provas/armas/machado.png`: o `preparar_asset.py`
			# apoia a peça em Y=0, então o pivô do GLB fica no PÉ da arma e o
			# machado ficou arrastando a lâmina no chão. A empunhadura é uma
			# fração da altura, e ela muda por família — um cabo de lança não se
			# segura no mesmo ponto que um de machado.
			if slot == "arma":
				var fracao: float = {"espada": 0.18, "machado": 0.62, "lanca": 0.42}.get(
					Maestria.familia_atual, 0.18)
				m.position.y = -altura_arma * fracao
			no.add_child(m)
		else:
			var mi := MeshInstance3D.new()
			var box := BoxMesh.new()
			box.size = Vector3(0.12, 0.7, 0.12) if slot == "arma" else Vector3(0.4, 0.45, 0.25)
			mi.mesh = box
			var mat := StandardMaterial3D.new()
			mat.albedo_color = ItemDB.CORES_RARIDADE[int(it.get("raridade", 0))]
			mi.material_override = mat
			no.add_child(mi)
		pontos[slot].add_child(no)

func atualizar_visual_equipamento() -> void:
	_aplicar_equipamentos()

# ------------------------------------------------------------------ entrada

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if alvo_travado != null or Dialogo.ativo:
			return
		camera_pivo.rotation.y -= event.relative.x * sensibilidade
		mola.rotation.x = clampf(mola.rotation.x - event.relative.y * sensibilidade * 0.8,
			deg_to_rad(CAM_PITCH_MIN), deg_to_rad(CAM_PITCH_MAX))

func _direcao_desejada() -> Vector3:
	var eixo := Input.get_vector("mover_esq", "mover_dir", "mover_frente", "mover_tras")
	if eixo.length() < ZONA_MORTA:
		return Vector3.ZERO
	# A diagonal é normalizada, mas a intensidade analógica é preservada.
	var forca: float = minf(eixo.length(), 1.0)
	var base := Basis(Vector3.UP, camera_pivo.rotation.y)
	var d := base * Vector3(eixo.x, 0.0, eixo.y)
	d.y = 0.0
	return d.normalized() * forca

# ------------------------------------------------------------------- laço

func _physics_process(delta: float) -> void:
	_atualizar_camera(delta)
	if morto:
		velocity.x = move_toward(velocity.x, 0.0, FREIO_CHAO * delta)
		velocity.z = move_toward(velocity.z, 0.0, FREIO_CHAO * delta)
		_aplicar_gravidade(delta)
		move_and_slide()
		return

	if Dialogo.ativo:
		# Conversa é estado bloqueante: nada de andar, atacar ou girar câmera.
		velocity.x = move_toward(velocity.x, 0.0, FREIO_CHAO * delta)
		velocity.z = move_toward(velocity.z, 0.0, FREIO_CHAO * delta)
		_aplicar_gravidade(delta)
		move_and_slide()
		if anim:
			anim.definir_velocidade(0.0, delta)
			if _estado == E.LOCOMOCAO:
				anim.ir_para(AnimMaquina.LOCOMOCAO)
		if Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_encarar_npc(delta)
		return

	if _hitstop > 0.0:
		_hitstop -= delta
		# Congela pelo TIME SCALE, não por `active = false`: desligar a árvore
		# devolvia o esqueleto à pose de descanso e piscava a T-pose no acerto.
		if anim:
			anim.definir_escala_tempo(0.0)
		velocity = Vector3(0, velocity.y, 0)
		move_and_slide()
		return
	# Fora do ataque e do hit stop, o ritmo volta ao normal. A cadência da arma
	# é ajuste de golpe, não estado permanente.
	if _estado != E.ATAQUE and anim and not is_equal_approx(anim.escala_tempo(), 1.0):
		anim.definir_escala_tempo(1.0)

	# Câmera no analógico direito (§38). O mouse mexe por evento relativo; o
	# analógico é estado contínuo, então precisa do delta — misturar os dois no
	# mesmo caminho faria a sensibilidade depender do FPS.
	var giro := Input.get_vector("cam_esq", "cam_dir", "cam_cima", "cam_baixo")
	# A inclinação vive na `mola`, não no pivô — o mesmo nó que o mouse usa.
	# Girar o pivô em X inclinaria o eixo de direção do personagem junto.
	if giro.length() > 0.15 and camera_pivo and mola and not Dialogo.ativo \
			and alvo_travado == null:
		camera_pivo.rotation.y -= giro.x * VEL_CAM_ANALOGICO * delta
		mola.rotation.x = clampf(mola.rotation.x - giro.y * VEL_CAM_ANALOGICO * delta,
			deg_to_rad(CAM_PITCH_MIN), deg_to_rad(CAM_PITCH_MAX))
	_roll_cd = maxf(_roll_cd - delta, 0.0)
	_invulneravel = maxf(_invulneravel - delta, 0.0)
	_combo_janela = maxf(_combo_janela - delta, 0.0)
	_coiote = maxf(_coiote - delta, 0.0)
	_buffer_pulo = maxf(_buffer_pulo - delta, 0.0)
	_t_estado += delta

	if UIManager.pilha.is_empty() and not Dialogo.ativo \
			and not DisplayServer.is_touchscreen_available():
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	var no_chao := is_on_floor()
	if no_chao:
		_coiote = COIOTE
	var dir := _direcao_desejada()

	_ler_comandos(dir, no_chao)
	_passo_estado(dir, delta, no_chao)
	_aplicar_gravidade(delta)

	var antes_no_chao := no_chao
	move_and_slide()
	if not antes_no_chao and is_on_floor():
		_aterrissar()
	if not is_on_floor():
		_y_maximo = maxf(_y_maximo, global_position.y)

	_atualizar_animacao(delta)
	_atualizar_prompt()
	if Input.is_action_just_pressed("interagir") and _interagiveis.size() > 0:
		_interagir()

## Traduz teclas em intenção, respeitando quem é dono do estado.
func _ler_comandos(dir: Vector3, no_chao: bool) -> void:
	if Input.is_action_just_pressed("pular"):
		_buffer_pulo = BUFFER_PULO
	if Input.is_action_just_pressed("mirar"):
		_alternar_mira()

	# A guarda só existe em pé: no ar, na esquiva ou no meio do golpe ela abriria
	# uma janela de invencibilidade barata.
	var quer_guarda: bool = Input.is_action_pressed("bloquear") \
			and _estado in [E.LOCOMOCAO, E.POUSO]
	if quer_guarda and not _guarda:
		_inicio_guarda = _t_estado
		_t_guarda = 0.0
		if anim and anim.tem("Bloqueio"):
			anim.ir_para("Bloqueio")
	_guarda = quer_guarda
	# `_ler_comandos` não recebe delta; o cronômetro da guarda anda com o tempo
	# de estado, que já é atualizado no `_physics_process`.
	if _guarda:
		# `_t_estado` zera a cada troca de estado; sem o piso em 0 a guarda
		# ficaria eternamente "dentro da janela de aparo" depois de um pouso.
		_t_guarda = maxf(_t_estado - _inicio_guarda, 0.0)

	match _estado:
		E.LOCOMOCAO, E.POUSO:
			if _buffer_pulo > 0.0 and _coiote > 0.0:
				_saltar()
			elif Input.is_action_just_pressed("esquivar") and _roll_cd <= 0.0:
				_rolar(dir)
			elif Input.is_action_just_pressed("atacar"):
				_atacar()
		E.PULO, E.AR:
			if Input.is_action_just_pressed("atacar") and anim and anim.tem("Golpe_Ar"):
				_golpe_aereo()
		E.ATAQUE:
			var f := _t_estado / maxf(_dur_estado, 0.001)
			if Input.is_action_just_pressed("atacar") and f >= JANELA_COMBO:
				_encadear = true
			elif Input.is_action_just_pressed("esquivar") and f >= CANCELA_APOS and _roll_cd <= 0.0:
				_rolar(dir)
		E.ESQUIVA:
			if Input.is_action_just_pressed("atacar") and _t_estado >= _dur_estado * 0.6:
				_atacar()
	if Input.is_action_just_pressed("pocao") and _estado != E.MORTE:
		_usar_pocao()
	_ler_hotbar()

## Três itens utilizáveis: teclas 1/2/3 usam direto, roda do mouse seleciona.
func _ler_hotbar() -> void:
	for i in InventoryManager.HOTBAR_TAM:
		if Input.is_action_just_pressed("hotbar_%d" % (i + 1)):
			InventoryManager.selecionar_hotbar(i)
			InventoryManager.usar_hotbar(i)
	if Input.is_action_just_pressed("hotbar_anterior"):
		InventoryManager.girar_hotbar(-1)
	elif Input.is_action_just_pressed("hotbar_proximo"):
		InventoryManager.girar_hotbar(1)

## Único ponto que escreve velocidade horizontal e giro.
func _passo_estado(dir: Vector3, delta: float, no_chao: bool) -> void:
	match _estado:
		E.LOCOMOCAO:
			_mover_livre(dir, delta, true)
			if not no_chao and _coiote <= 0.0:
				_ir_para(E.AR, 0.6)
		E.PULO:
			_mover_livre(dir, delta, false)
			if velocity.y <= 0.0 or _t_estado >= _dur_estado:
				_ir_para(E.AR, 0.6)
		E.AR:
			_mover_livre(dir, delta, false)
		E.POUSO:
			# Freio curto: a passada não continua depois do impacto.
			_frear(delta, FREIO_CHAO * 0.8)
			_girar_para(dir, delta)
			if _t_estado >= _dur_estado:
				_ir_para(E.LOCOMOCAO, 0.0)
		E.ESQUIVA:
			var f: float = clampf(_t_estado / maxf(_dur_estado, 0.001), 0.0, 1.0)
			# Perfil de velocidade adiantado: sai rápido e desacelera no fim.
			var perfil := 1.0 - ease(f, 2.6)
			var v := (DIST_ESQUIVA / _dur_estado) * NORMAL_PERFIL_ESQUIVA * perfil
			velocity.x = _dir_esquiva.x * v
			velocity.z = _dir_esquiva.z * v
			_invulneravel = maxf(_invulneravel,
				delta * 2.0 if f >= IFRAME_INICIO and f <= IFRAME_FIM else 0.0)
			if _t_estado >= _dur_estado:
				_ir_para(E.LOCOMOCAO, 0.0)
		E.ATAQUE:
			var fa: float = clampf(_t_estado / maxf(_dur_estado, 0.001), 0.0, 1.0)
			if fa < JANELA_GOLPE[0]:
				# Passo curto para frente: dá peso ao golpe sem virar deslize.
				var passo := frente()
				velocity.x = passo.x * AVANCO_GOLPE
				velocity.z = passo.z * AVANCO_GOLPE
			else:
				_frear(delta, FREIO_CHAO)
			if alvo_travado != null and fa < JANELA_GOLPE[0]:
				_encarar_alvo(delta)
			if not _golpe_aplicado and fa >= JANELA_GOLPE[0] and fa <= JANELA_GOLPE[1]:
				_golpe_aplicado = true
				_aplicar_golpe(MULT_COMBO[mini(_golpe, MULT_COMBO.size() - 1)])
			if _t_estado >= _dur_estado:
				if _encadear and _golpe + 1 < _passos_combo():
					_golpe += 1
					_iniciar_golpe()
				else:
					# Janela curta depois do golpe: quem aperta logo continua o
					# combo, quem espera recomeça do primeiro.
					_combo_janela = 0.45 if _golpe + 1 < _passos_combo() else 0.0
					_ir_para(E.LOCOMOCAO, 0.0)
		E.DANO:
			_frear(delta, FREIO_CHAO * 0.5)
			if _t_estado >= _dur_estado:
				_ir_para(E.LOCOMOCAO, 0.0)
		E.MORTE:
			_frear(delta, FREIO_CHAO)

func _mover_livre(dir: Vector3, delta: float, no_chao: bool) -> void:
	var vel_max: float = VEL_ANDAR if Input.is_action_pressed("andar") else VEL_CORRER
	var alvo := Vector2(dir.x, dir.z) * vel_max
	var atual := Vector2(velocity.x, velocity.z)
	var acelerando := alvo.length() > atual.length()
	var taxa: float
	if no_chao:
		taxa = ACEL_CHAO if acelerando else FREIO_CHAO
	else:
		taxa = ACEL_AR if acelerando else FREIO_AR
	atual = atual.move_toward(alvo, taxa * delta)
	velocity.x = atual.x
	velocity.z = atual.y
	if alvo_travado != null and no_chao:
		_encarar_alvo(delta)
	else:
		_girar_para(dir, delta)

func _frear(delta: float, taxa: float) -> void:
	var atual := Vector2(velocity.x, velocity.z)
	atual = atual.move_toward(Vector2.ZERO, taxa * delta)
	velocity.x = atual.x
	velocity.z = atual.y

## Giro visual separado da direção instantânea de velocidade, com amortecimento
## exponencial (mesmo resultado a 30, 60 ou 120 passos de física por segundo).
func _girar_para(dir: Vector3, delta: float) -> void:
	if dir.length() > ZONA_MORTA:
		_giro_alvo = atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, _giro_alvo, 1.0 - exp(-GIRO * delta))

func _encarar_alvo(delta: float) -> void:
	if not is_instance_valid(alvo_travado):
		alvo_travado = null
		return
	var para := alvo_travado.global_position - global_position
	para.y = 0.0
	if para.length() < 0.05:
		return
	_giro_alvo = atan2(para.x, para.z)
	rotation.y = lerp_angle(rotation.y, _giro_alvo, 1.0 - exp(-GIRO * delta))

func _aplicar_gravidade(delta: float) -> void:
	if is_on_floor() and _estado != E.PULO:
		velocity.y = -1.0
		return
	var g := GRAVIDADE * (MULT_QUEDA if velocity.y < 0.0 else 1.0)
	velocity.y = maxf(velocity.y - g * delta, VEL_TERMINAL)

func _ir_para(novo: int, duracao: float) -> void:
	if _estado == novo:
		return
	_estado = novo
	_t_estado = 0.0
	_dur_estado = maxf(duracao, 0.0001)

## Frente do personagem.
##
## MEDIDO em 2026-08-26 com `tests/provas/eixo_camera_em_Z_positivo.png`:
## com `rotation.y = 0`, a câmera colocada em +Z enxerga o ROSTO. Logo a frente
## dos modelos Mesh2Motion deste projeto é `+basis.z`, e não `-basis.z` como a
## versão anterior assumia — o golpe saía pelas costas e o cone de visão do
## inimigo olhava para trás. Único ponto de verdade do eixo frontal.
func frente() -> Vector3:
	return global_transform.basis.z

# ---------------------------------------------------------------- animação

func _atualizar_animacao(delta: float) -> void:
	if anim == null:
		return
	var v := Vector2(velocity.x, velocity.z).length()
	anim.definir_velocidade(v if _estado == E.LOCOMOCAO else 0.0, delta)
	match _estado:
		E.LOCOMOCAO:
			anim.ir_para(AnimMaquina.LOCOMOCAO)
			_passos(v, delta)
		E.AR:
			anim.ir_para("Ar")

## Passada sincronizada com a velocidade no chão: sem som parado, sem
## metralhadora correndo.
func _passos(v: float, delta: float) -> void:
	if v < 0.6 or not is_on_floor():
		_passo = 0.0
		return
	_passo -= delta * v
	if _passo <= 0.0:
		_passo = 1.55
		AudioManager.sfx("passo")
		Fx.poeira(global_position, 2)

# ----------------------------------------------------------------- ações

func _saltar() -> void:
	_buffer_pulo = 0.0
	_coiote = 0.0
	_y_maximo = global_position.y
	velocity.y = IMPULSO_PULO
	var d: float = anim.duracao("Pulo", 0.32) if anim else 0.32
	_ir_para(E.PULO, d)
	if anim:
		anim.ir_para("Pulo")
	AudioManager.sfx("pulo")
	Fx.poeira(global_position, 6)

func _golpe_aereo() -> void:
	if anim == null:
		return
	anim.ir_para("Golpe_Ar")
	AudioManager.sfx("swing")
	_aplicar_golpe(MULT_COMBO[0] * 1.2)

func _aterrissar() -> void:
	var queda := _y_maximo - global_position.y
	_y_maximo = global_position.y
	if _estado == E.MORTE:
		return
	var forte: bool = queda >= QUEDA_FORTE and anim != null and anim.tem("Pouso_Forte")
	var estado_anim: String = "Pouso_Forte" if forte else "Pouso"
	var d: float = anim.duracao(estado_anim, 0.28) if anim else 0.28
	# O pouso não trava o jogador: só a fatia inicial do clip é bloqueante.
	d = minf(d, 0.34 if not forte else 0.55)
	if _estado == E.AR or _estado == E.PULO:
		_ir_para(E.POUSO, d)
		if anim:
			anim.ir_para(estado_anim)
	AudioManager.sfx("pouso")
	Fx.poeira(global_position, 10 if forte else 5)
	if forte:
		_tremor = 0.25

func _rolar(dir: Vector3) -> void:
	if _roll_cd > 0.0 or _estado == E.MORTE:
		return
	if not is_on_floor() and _coiote <= 0.0:
		return  # esquiva no ar é estado inválido
	_roll_cd = CD_ESQUIVA * (1.0 + Habilidades.bonus("cd_esquiva_pct"))
	var para_tras: bool = dir.length() <= ZONA_MORTA
	var estado_anim: String = "Rolar"
	if para_tras and anim and anim.tem("Recuar"):
		estado_anim = "Recuar"
		_dir_esquiva = -frente()   # mortal curto para trás
	elif para_tras:
		# Sem clip de mortal: rola para frente, na direção que o corpo encara.
		_dir_esquiva = frente()
	else:
		_dir_esquiva = dir.normalized()
		_giro_alvo = atan2(_dir_esquiva.x, _dir_esquiva.z)
		rotation.y = _giro_alvo
	var d: float = anim.duracao(estado_anim, 0.6) if anim else 0.6
	d = clampf(d, 0.42, 0.9)
	_ir_para(E.ESQUIVA, d)
	_invulneravel = d * IFRAME_FIM
	if anim:
		anim.ir_para(estado_anim)
	AudioManager.sfx("esquiva")
	Fx.poeira(global_position, 8)

func _atacar() -> void:
	if _estado == E.MORTE:
		return
	if _estado == E.ATAQUE:
		_encadear = true
		return
	if _combo_janela > 0.0 and _golpe + 1 < _passos_combo():
		_golpe += 1
	else:
		_golpe = 0
	_combo_janela = 0.0
	_iniciar_golpe()

func _iniciar_golpe() -> void:
	_encadear = false
	_golpe_aplicado = false
	var estado_anim: String = COMBO[mini(_golpe, COMBO.size() - 1)]
	if anim == null or not anim.tem(estado_anim):
		estado_anim = ""
	var d: float = anim.duracao(estado_anim, 0.55) if (anim and estado_anim != "") else 0.55
	# A cadência da família estica ou encurta o golpe. O clipe é o mesmo, então
	# a animação acompanha por escala de tempo — sem isso o machado ficaria
	# lento no dano e rápido na tela, e a leitura mentiria.
	d = clampf(d * _cadencia_arma(), 0.38, 1.4)
	_ir_para(E.ATAQUE, d)
	if anim and estado_anim != "":
		anim.ir_para(estado_anim)
		anim.definir_escala_tempo(1.0 / maxf(_cadencia_arma(), 0.01))
	AudioManager.sfx("swing")
	if arma_pivo == null and pontos["arma"].get_child_count() > 0:
		arma_pivo = pontos["arma"]

func _aplicar_golpe(mult: float) -> void:
	var arco := frente()
	var dano := GameState.dano_base() * mult * InventoryManager.mult_dano() \
		* float(Maestria.perfil()["dano_mult"]) * randf_range(0.9, 1.1)
	# Árvore de habilidades (§13). Tudo entra AQUI, num lugar só: espalhar
	# `if Habilidades.tem(...)` pelo combate transformaria cada nó novo numa
	# caçada por pontos de aplicação.
	var ultimo: bool = _golpe + 1 >= _passos_combo()
	if ultimo:
		dano *= 1.0 + Habilidades.bonus("dano_final_combo_pct")
	var critico := false
	if randf() < Habilidades.bonus("critico_pct"):
		dano *= 1.8
		critico = true
	var limite_exec := Habilidades.bonus("execucao_limite")
	var acertou := false
	for e in get_tree().get_nodes_in_group("inimigos"):
		if not is_instance_valid(e) or e.morto:
			continue
		var para: Vector3 = e.global_position - global_position
		para.y = 0.0
		if para.length() <= _alcance_arma() * e.escala_visual \
				and arco.dot(para.normalized()) > _arco_arma():
			# Execução: o ápice da Lâmina. Só vale em quem NÃO é chefe — matar
			# o Vharkul de um golpe a 20 % apagaria a luta de fases inteira.
			if limite_exec > 0.0 and not bool(e.config.get("chefe", false)) \
					and e.hp <= e.hp_max * limite_exec:
				e.receber_dano(int(ceil(e.hp)))
				EventBus.toast.emit("Execução!", Color("e2483c"))
			else:
				e.receber_dano(int(round(dano)))
			if critico:
				EventBus.dano_no_inimigo.emit(e.global_position, 0)
			acertou = true
	# Árvore e moita também levam golpe: derrubar com a arma é o gesto que o
	# jogador tenta primeiro. `[E]` continua valendo para quem prefere.
	for r in get_tree().get_nodes_in_group("recursos"):
		if not is_instance_valid(r) or not r.has_method("receber_golpe"):
			continue
		var pr: Vector3 = r.global_position - global_position
		pr.y = 0.0
		if pr.length() <= _alcance_arma() + 0.9 \
				and arco.dot(pr.normalized()) > _arco_arma():
			if r.receber_golpe():
				acertou = true
			break
	if acertou:
		# Só golpe que ACERTA treina: bater no ar não faz ninguém melhorar.
		Maestria.registrar_acerto()
		# Hit stop curto: dá impacto sem alterar a escala global de tempo.
		_hitstop = 0.05 + 0.02 * _golpe
		_tremor = 0.16

func _interagir() -> void:
	if anim and anim.tem("Interagir") and _estado == E.LOCOMOCAO:
		anim.ir_para("Interagir")
	_interagiveis[0].interagir()

func receber_dano(valor: int) -> void:
	if _invulneravel > 0.0 or morto:
		return
	if _aparando():
		_aparar(valor)
		return
	var reducao := InventoryManager.reducao_dano()
	if _guarda:
		reducao += REDUCAO_GUARDA + Habilidades.bonus("reducao_bloqueio_pct")
	var reduzido := int(round(float(valor) * (1.0 - clampf(reducao, 0.0, 0.9))))
	hp -= reduzido
	GameState.hp_atual = hp
	EventBus.dano_no_heroi.emit(reduzido)
	EventBus.hp_heroi_mudou.emit(hp, GameState.hp_max())
	AudioManager.sfx("hit")
	_tremor = 0.22
	if hp <= 0.0:
		# Segundo Fôlego: ápice da Trilha. Uma vez por descanso, não por luta —
		# recarregar a cada combate viraria vida infinita.
		if Habilidades.tem("segundo_folego") and not _folego_usado:
			_folego_usado = true
			hp = 1.0
			GameState.hp_atual = hp
			_invulneravel = maxf(_invulneravel, 1.2)
			EventBus.hp_heroi_mudou.emit(hp, GameState.hp_max())
			EventBus.toast.emit("Segundo Fôlego!", Color("9fe8b0"))
			AudioManager.sfx("levelup")
		else:
			_morrer()
			return
	if _estado in [E.LOCOMOCAO, E.POUSO, E.ATAQUE] and anim:
		var pesado: bool = reduzido >= GameState.hp_max() * 0.18 and anim.tem("Repelido")
		var estado_anim: String = "Repelido" if pesado else "Dano"
		if anim.tem(estado_anim):
			var d: float = clampf(anim.duracao(estado_anim, 0.4), 0.25, 0.8)
			_ir_para(E.DANO, d)
			anim.ir_para(estado_anim)
			_invulneravel = maxf(_invulneravel, 0.25)

## Perfil da família de arma (§13). Alcance, arco e cadência saem daqui, não de
## constantes espalhadas — trocar de arma tem de mudar como o combate é jogado.
## Quantos golpes o combo tem HOJE. A espada em maestria Veterano ganha um a
## mais; o clipe do golpe extra é o último, reaproveitado de propósito.
##
## ⚠️ Existiam quatro leituras de `COMBO.size()` espalhadas — encadeamento,
## janela e fim de combo. Com o passivo, três delas passariam a mentir e o
## quarto golpe simplesmente não sairia. Todas passam por aqui agora.
func _passos_combo() -> int:
	return COMBO.size() + int(Maestria.bonus("combo_extra"))

func _alcance_arma() -> float:
	return ALCANCE_GOLPE * float(Maestria.perfil()["alcance_mult"]) \
		+ Maestria.bonus("alcance_bonus_m")

func _arco_arma() -> float:
	return float(Maestria.perfil()["arco_cos"])

func _cadencia_arma() -> float:
	return float(Maestria.perfil()["cadencia_mult"])

## Guarda vale como bloqueio comum?
func bloqueando() -> bool:
	return _guarda

## Está dentro da janela de aparo? "Leitura" alarga essa janela.
func _aparando() -> bool:
	if not _guarda:
		return false
	return _t_guarda <= JANELA_APARO * (1.0 + Habilidades.bonus("janela_aparo_pct"))

## Aparo certo: dano zero, atacante atordoado, e o ápice da Guarda devolve dano.
func _aparar(valor: int) -> void:
	_invulneravel = maxf(_invulneravel, 0.30)
	_tremor = 0.18
	AudioManager.sfx("bloqueio")
	EventBus.aparo_certo.emit(global_position)
	EventBus.toast.emit("Aparo!", Color("9fd6e8"))
	var devolve := Habilidades.bonus("contragolpe_pct")
	for e in get_tree().get_nodes_in_group("inimigos"):
		if not is_instance_valid(e) or e.morto:
			continue
		var para: Vector3 = e.global_position - global_position
		para.y = 0.0
		if para.length() > ALCANCE_GOLPE * e.escala_visual + 0.8:
			continue
		# Atordoa somando poise de uma vez: reusa a regra que o inimigo já tem,
		# em vez de inventar um segundo caminho de stagger.
		e.receber_dano(1)
		if devolve > 0.0:
			e.receber_dano(int(round(float(valor) * devolve)))
		break

func _morrer() -> void:
	morto = true
	_ir_para(E.MORTE, 4.0)
	if anim:
		anim.ir_para(AnimMaquina.MORTE)
	GameState.ganhar_ouro(-int(GameState.ouro * 0.1))
	EventBus.heroi_morreu.emit()
	AudioManager.sfx("morte")

## Descansar (renascer, dormir, tocar cristal) recarrega o Segundo Fôlego.
func descansar() -> void:
	_folego_usado = false

func renascer() -> void:
	morto = false
	_folego_usado = false
	_ir_para(E.LOCOMOCAO, 0.0)
	if anim:
		anim.ir_para(AnimMaquina.LOCOMOCAO)
	hp = GameState.hp_max()
	GameState.hp_atual = -1.0
	modelo.rotation = Vector3.ZERO
	modelo.scale = Vector3.ONE
	velocity = Vector3.ZERO
	EventBus.hp_heroi_mudou.emit(hp, GameState.hp_max())

func _usar_pocao() -> void:
	if GameState.pocoes <= 0:
		EventBus.toast.emit("Sem poções! Compre no mercador.", Color("c9463d"))
		return
	if hp >= GameState.hp_max():
		return
	GameState.pocoes -= 1
	hp = minf(hp + GameState.hp_max() * 0.5, GameState.hp_max())
	GameState.hp_atual = hp
	EventBus.pocoes_mudou.emit(GameState.pocoes)
	EventBus.hp_heroi_mudou.emit(hp, GameState.hp_max())
	AudioManager.sfx("pocao")
	if anim and anim.tem("Beber") and _estado == E.LOCOMOCAO:
		anim.ir_para("Beber")
	Fx.texto_flutuante(global_position, "+%d HP" % int(GameState.hp_max() * 0.5), Color("7ab648"))

# ------------------------------------------------------------------ câmera

func _atualizar_camera(delta: float) -> void:
	if camera_pivo == null:
		return
	var alvo_pos := global_position + Vector3(0, CAM_ALTURA, 0)
	if camera_pivo.global_position.distance_to(alvo_pos) > 6.0:
		# Teleporte, troca de cena ou renascimento: corta em vez de arrastar.
		camera_pivo.global_position = alvo_pos
	else:
		# Segue o corpo com atraso curto: tira o tranco do passo sem perder o alvo.
		camera_pivo.global_position = camera_pivo.global_position.lerp(
			alvo_pos, 1.0 - exp(-26.0 * delta))
	if alvo_travado != null and is_instance_valid(alvo_travado):
		var para := alvo_travado.global_position - camera_pivo.global_position
		var y := atan2(-para.x, -para.z)
		camera_pivo.rotation.y = lerp_angle(camera_pivo.rotation.y, y,
			1.0 - exp(-9.0 * delta))
		var pitch: float = clampf(atan2(para.y, Vector2(para.x, para.z).length()) - 0.12,
			deg_to_rad(CAM_PITCH_MIN), deg_to_rad(CAM_PITCH_MAX))
		mola.rotation.x = lerp_angle(mola.rotation.x, pitch, 1.0 - exp(-9.0 * delta))
	elif alvo_travado != null:
		alvo_travado = null
	if not Dialogo.ativo and mola.spring_length < CAM_DIST - 0.01:
		mola.spring_length = lerpf(mola.spring_length, CAM_DIST, 1.0 - exp(-6.0 * delta))
	var v := Vector2(velocity.x, velocity.z).length()
	var fov_alvo: float = lerpf(CAM_FOV, CAM_FOV_CORRIDA, clampf(v / VEL_CORRER, 0.0, 1.0))
	camera.fov = lerpf(camera.fov, fov_alvo, 1.0 - exp(-5.0 * delta))
	if _tremor > 0.0:
		_tremor = maxf(_tremor - delta, 0.0)
		camera.h_offset = randf_range(-1.0, 1.0) * _tremor * 0.06
		camera.v_offset = randf_range(-1.0, 1.0) * _tremor * 0.06
	elif camera.h_offset != 0.0 or camera.v_offset != 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

## Câmera de conversa: o protagonista e a câmera olham para quem fala.
func _encarar_npc(delta: float) -> void:
	if _interagiveis.is_empty() or not is_instance_valid(_interagiveis[0]):
		return
	var alvo: Node3D = _interagiveis[0]
	var para := alvo.global_position - global_position
	para.y = 0.0
	if para.length() < 0.05:
		return
	_giro_alvo = atan2(para.x, para.z)
	rotation.y = lerp_angle(rotation.y, _giro_alvo, 1.0 - exp(-8.0 * delta))
	var meio := (global_position + alvo.global_position) * 0.5 + Vector3(0, 1.4, 0)
	var lado := para.normalized().cross(Vector3.UP) * 2.4
	var pos_cam := meio + lado + Vector3(0, 0.35, 0)
	camera_pivo.global_position = camera_pivo.global_position.lerp(pos_cam,
		1.0 - exp(-6.0 * delta))
	var olhar := alvo.global_position + Vector3(0, 1.5, 0) - camera_pivo.global_position
	camera_pivo.rotation.y = lerp_angle(camera_pivo.rotation.y,
		atan2(-olhar.x, -olhar.z), 1.0 - exp(-6.0 * delta))
	mola.spring_length = lerpf(mola.spring_length, 2.0, 1.0 - exp(-6.0 * delta))

func _alternar_mira() -> void:
	if alvo_travado != null:
		alvo_travado = null
		EventBus.alvo_travado.emit(null)
		return
	var melhor: Node3D = null
	var melhor_peso := -1.0
	var frente := -camera.global_transform.basis.z
	for e in get_tree().get_nodes_in_group("inimigos"):
		if not is_instance_valid(e) or e.morto:
			continue
		var para: Vector3 = e.global_position - global_position
		var d := para.length()
		if d > ALCANCE_MIRA:
			continue
		var peso := frente.dot(para.normalized()) - d / ALCANCE_MIRA * 0.35
		if peso > melhor_peso:
			melhor_peso = peso
			melhor = e
	if melhor != null and melhor_peso > 0.0:
		alvo_travado = melhor
		EventBus.alvo_travado.emit(melhor)

# --------------------------------------------------------------- interação

func _atualizar_prompt() -> void:
	_interagiveis.clear()
	var melhor: Node3D = null
	var melhor_d := 3.0
	for n in get_tree().get_nodes_in_group("interagivel"):
		if not is_instance_valid(n):
			continue
		var d: float = n.global_position.distance_to(global_position)
		if d < melhor_d:
			melhor_d = d
			melhor = n
	if melhor:
		_interagiveis.append(melhor)
		_prompt.text = "[E] %s" % melhor.prompt_texto
		_prompt.visible = true
	else:
		_prompt.visible = false
