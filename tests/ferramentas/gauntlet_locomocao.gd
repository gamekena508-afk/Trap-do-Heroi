class_name GauntletLocomocao
extends Node
## Gauntlet de controle do protagonista (contrato da PARTE I / §38 do documento).
##
## Mede, num mundo mínimo e determinístico: oito direções, diagonal, input zero,
## paridade de distância a 30/60/120 passos de física, pulo com clip real,
## esquiva com clip real, combo de três golpes distintos e disputa de teclas.
##
## Uso: HERO_GAUNTLET=1 godot --headless  (roda no loop real, com os autoloads)

const SAIDA := "res://tests/postcheck_locomocao.json"
const ACOES := ["mover_frente", "mover_tras", "mover_esq", "mover_dir",
	"pular", "esquivar", "atacar", "andar", "mirar", "pocao", "interagir"]

var relatorio := {
	"schema_version": 1,
	"operation": "hero_locomotion_gauntlet",
	"casos": {},
}
var falhas: Array[String] = []

var _mundo: Node3D
var _heroi: Heroi


func _ready() -> void:
	_rodar()


func _rodar() -> void:
	relatorio["timestamp"] = Time.get_datetime_string_from_system(true)
	relatorio["runtime"] = OS.get_executable_path()
	await get_tree().process_frame
	# A cena principal (menu) monta a vila inteira no MESMO World3D. Sem
	# removê-la, o herói de teste nascia em cima da colisão da fonte (topo em
	# y = 1,0) e o gauntlet media queda em vez de locomoção.
	if get_tree().current_scene:
		get_tree().current_scene.free()
	UIManager.fechar_tudo()
	UIManager.hud_visivel(false)
	await get_tree().process_frame

	await _caso_eixo_frontal()
	await _caso_oito_direcoes()
	await _caso_input_zero()
	await _caso_paridade_fps()
	await _caso_pulo()
	await _caso_esquiva()
	await _caso_esquiva_no_ar()
	await _caso_combo()
	await _caso_spam()
	await _caso_sem_tpose()

	relatorio["falhas"] = falhas
	relatorio["status"] = "PASS" if falhas.is_empty() else "FAIL"
	var caminho := ProjectSettings.globalize_path(SAIDA)
	var f := FileAccess.open(caminho, FileAccess.WRITE)
	f.store_string(JSON.stringify(relatorio, "\t"))
	f.close()
	print("[gauntlet] relatorio: ", caminho)
	print("[gauntlet] status: ", relatorio["status"])
	for x in falhas:
		print("[gauntlet] FALHA: ", x)
	_derrubar()
	await get_tree().process_frame
	AudioManager.desligar()
	for _i in 3:
		await get_tree().process_frame
	get_tree().quit(0 if falhas.is_empty() else 1)


# ------------------------------------------------------------------- mundo

func _montar(hz: int = 60) -> void:
	_derrubar()
	Engine.physics_ticks_per_second = hz
	_mundo = Node3D.new()
	get_tree().root.add_child(_mundo)
	get_tree().current_scene = _mundo

	var chao := StaticBody3D.new()
	chao.collision_layer = 1
	chao.collision_mask = 0
	var forma := CollisionShape3D.new()
	var caixa := BoxShape3D.new()
	caixa.size = Vector3(400, 2, 400)
	forma.shape = caixa
	forma.position = Vector3(0, -1, 0)
	chao.add_child(forma)
	_mundo.add_child(chao)

	GameState.nova_partida()
	InventoryManager.resetar()
	_heroi = Heroi.new()
	_heroi.set_script(load("res://scripts/heroi.gd"))
	_mundo.add_child(_heroi)
	_heroi.global_position = Vector3.ZERO
	# Câmera olhando para -Z: W tem de virar -Z exatamente.
	_heroi.camera_pivo.rotation.y = 0.0
	# Assentar por tempo de mundo, não por número de quadros: a 120 Hz vinte
	# quadros são 0,17 s e o corpo ainda não encostou no chão.
	await _passos(int(hz * 0.5))


func _derrubar() -> void:
	_soltar_tudo()
	if is_instance_valid(_mundo):
		_mundo.free()
	_mundo = null
	_heroi = null


func _passos(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _soltar_tudo() -> void:
	for a in ACOES:
		if InputMap.has_action(a):
			Input.action_release(a)


func _segurar(acoes: Array, quadros: int) -> void:
	for a in acoes:
		Input.action_press(a)
	await _passos(quadros)


func _estado_anim() -> String:
	if _heroi == null or _heroi.anim == null:
		return ""
	return _heroi.anim.estado_atual()


# ------------------------------------------------------- 0. eixo frontal

## Trava o eixo frontal. MEDIDO por captura em 2026-08-26
## (`tests/provas/eixo_camera_em_Z_positivo.png`): com rotation.y = 0 a câmera
## em +Z vê o rosto, logo a frente do modelo é `+basis.z`.
## Se alguém trocar o sinal de novo, este caso quebra antes de virar bug de jogo.
func _caso_eixo_frontal() -> void:
	await _montar()
	_heroi.rotation.y = 0.0
	await get_tree().physics_frame
	var f: Vector3 = _heroi.frente()
	var giro_alvo := Vector3(0, 0, -1)   # anda para -Z
	_heroi._girar_para(giro_alvo, 1.0)
	await _passos(20)
	var f_depois: Vector3 = _heroi.frente()
	relatorio["casos"]["eixo_frontal"] = {
		"frente_com_rotacao_zero": [snappedf(f.x, 0.001), snappedf(f.y, 0.001),
			snappedf(f.z, 0.001)],
		"frente_apos_girar_para_menos_z": [snappedf(f_depois.x, 0.001),
			snappedf(f_depois.y, 0.001), snappedf(f_depois.z, 0.001)],
		"alinhamento": snappedf(f_depois.dot(giro_alvo), 0.001),
	}
	if f.dot(Vector3(0, 0, 1)) < 0.99:
		falhas.append("frente() com rotacao zero nao aponta para +Z (%s)" % f)
	if f_depois.dot(giro_alvo) < 0.98:
		falhas.append("o corpo nao encara a direcao para onde anda (dot=%.3f)"
			% f_depois.dot(giro_alvo))

	# O golpe tem de acertar quem está NA FRENTE e errar quem está atrás.
	var alvo_frente := _spawn_alvo(_heroi.global_position + f_depois * 1.6)
	var alvo_atras := _spawn_alvo(_heroi.global_position - f_depois * 1.6)
	await _passos(6)
	var hp_frente_antes: float = alvo_frente.hp
	var hp_atras_antes: float = alvo_atras.hp
	_heroi._atacar()
	await _passos(40)
	relatorio["casos"]["eixo_frontal"]["dano_na_frente"] = \
		snappedf(hp_frente_antes - alvo_frente.hp, 0.01)
	relatorio["casos"]["eixo_frontal"]["dano_atras"] = \
		snappedf(hp_atras_antes - alvo_atras.hp, 0.01)
	if alvo_frente.hp >= hp_frente_antes:
		falhas.append("o golpe nao acertou o inimigo que estava na frente")
	if alvo_atras.hp < hp_atras_antes:
		falhas.append("o golpe acertou o inimigo que estava atras")
	_soltar_tudo()

func _spawn_alvo(pos: Vector3) -> Inimigo:
	var e := Inimigo.new()
	e.set_script(load("res://scripts/inimigo.gd"))
	e.set("variante", "cavaleiro_caos")   # HP alto: não morre no teste
	_mundo.add_child(e)
	e.global_position = pos
	return e

# -------------------------------------------------------------- 1. direções

const DIRECOES := {
	"frente": [["mover_frente"], Vector3(0, 0, -1)],
	"tras": [["mover_tras"], Vector3(0, 0, 1)],
	"esquerda": [["mover_esq"], Vector3(-1, 0, 0)],
	"direita": [["mover_dir"], Vector3(1, 0, 0)],
	"frente_esq": [["mover_frente", "mover_esq"], Vector3(-1, 0, -1)],
	"frente_dir": [["mover_frente", "mover_dir"], Vector3(1, 0, -1)],
	"tras_esq": [["mover_tras", "mover_esq"], Vector3(-1, 0, 1)],
	"tras_dir": [["mover_tras", "mover_dir"], Vector3(1, 0, 1)],
}

func _caso_oito_direcoes() -> void:
	var res := {}
	var distancias: Array[float] = []
	for nome in DIRECOES:
		await _montar()
		var esperado: Vector3 = (DIRECOES[nome][1] as Vector3).normalized()
		var p0 := _heroi.global_position
		var chao0 := _heroi.is_on_floor()
		await _segurar(DIRECOES[nome][0], 60)   # 1,0 s
		var d := _heroi.global_position - p0
		_soltar_tudo()
		var plano := Vector3(d.x, 0, d.z)
		var alinhamento := plano.normalized().dot(esperado) if plano.length() > 0.01 else 0.0
		res[nome] = {
			"y_inicial": snappedf(p0.y, 0.001),
			"y_final": snappedf(_heroi.global_position.y, 0.001),
			"no_chao_no_inicio": chao0,
			"estado_final": _estado_anim(),
			"distancia": snappedf(plano.length(), 0.001),
			"alinhamento": snappedf(alinhamento, 0.0001),
			"desvio_y": snappedf(absf(d.y), 0.001),
		}
		distancias.append(plano.length())
		if alinhamento < 0.999:
			falhas.append("direcao %s desalinhada (dot=%.4f)" % [nome, alinhamento])
		if plano.length() < 3.0:
			falhas.append("direcao %s andou pouco (%.2f m)" % [nome, plano.length()])
		if absf(d.y) > 0.2:
			falhas.append("direcao %s teve deriva vertical (%.3f m)" % [nome, absf(d.y)])
	var menor: float = distancias.min()
	var maior: float = distancias.max()
	var espalhamento := (maior - menor) / maxf(maior, 0.001)
	res["diagonal_vs_cardinal"] = snappedf(espalhamento, 0.0001)
	if espalhamento > 0.02:
		falhas.append("diagonal e cardinal com velocidades diferentes (%.2f%%)"
			% (espalhamento * 100.0))
	relatorio["casos"]["oito_direcoes"] = res


# ------------------------------------------------------------ 2. input zero

func _caso_input_zero() -> void:
	await _montar()
	await _segurar(["mover_frente"], 45)
	_soltar_tudo()
	var p0 := _heroi.global_position
	var quadros_ate_parar := 0
	for i in 60:
		await get_tree().physics_frame
		quadros_ate_parar += 1
		if Vector2(_heroi.velocity.x, _heroi.velocity.z).length() < 0.02:
			break
	var deslizou := (_heroi.global_position - p0)
	deslizou.y = 0.0
	var estado := _estado_anim()
	var blend: float = _heroi.anim.velocidade_animada() if _heroi.anim else -1.0
	relatorio["casos"]["input_zero"] = {
		"metros_ate_parar": snappedf(deslizou.length(), 0.001),
		"segundos_ate_parar": snappedf(quadros_ate_parar / 60.0, 0.001),
		"estado_final": estado,
		"blend_final": snappedf(blend, 0.001),
	}
	if deslizou.length() > 0.6:
		falhas.append("patinou %.2f m ao soltar a tecla" % deslizou.length())
	if quadros_ate_parar > 24:
		falhas.append("demorou %d quadros para parar" % quadros_ate_parar)
	if estado != AnimMaquina.LOCOMOCAO:
		falhas.append("nao voltou para a locomocao ao parar (estado=%s)" % estado)
	await _passos(20)
	if _heroi.anim and _heroi.anim.velocidade_animada() > 0.35:
		falhas.append("blend de locomocao nao voltou ao idle (%.2f)"
			% _heroi.anim.velocidade_animada())


# ---------------------------------------------------------- 3. paridade FPS

func _caso_paridade_fps() -> void:
	var res := {}
	var medidas: Array[float] = []
	for hz in [30, 60, 120]:
		await _montar(hz)
		var p0 := _heroi.global_position
		await _segurar(["mover_frente"], hz)   # sempre 1,0 s de mundo
		var d := _heroi.global_position - p0
		_soltar_tudo()
		var plano := Vector3(d.x, 0, d.z).length()
		res[str(hz)] = snappedf(plano, 0.001)
		medidas.append(plano)
	Engine.physics_ticks_per_second = 60
	var menor: float = medidas.min()
	var maior: float = medidas.max()
	var erro := (maior - menor) / maxf(maior, 0.001)
	res["erro_relativo"] = snappedf(erro, 0.0001)
	relatorio["casos"]["paridade_fps"] = res
	if erro > 0.03:
		falhas.append("distancia varia %.2f%% entre 30/60/120 Hz" % (erro * 100.0))


# ----------------------------------------------------------------- 4. pulo

func _caso_pulo() -> void:
	await _montar()
	var y0 := _heroi.global_position.y
	var sequencia: Array[String] = []
	var no_ar_com_idle := false
	Input.action_press("pular")
	await get_tree().physics_frame
	Input.action_release("pular")
	var apice := y0
	for i in 90:
		await get_tree().physics_frame
		var e := _estado_anim()
		if sequencia.is_empty() or sequencia[-1] != e:
			sequencia.append(e)
		apice = maxf(apice, _heroi.global_position.y)
		if not _heroi.is_on_floor() and (e == AnimMaquina.LOCOMOCAO or e == ""):
			no_ar_com_idle = true
		if _heroi.is_on_floor() and i > 10 and e == AnimMaquina.LOCOMOCAO:
			break
	relatorio["casos"]["pulo"] = {
		"altura_apice": snappedf(apice - y0, 0.001),
		"sequencia_estados": sequencia,
		"usou_idle_no_ar": no_ar_com_idle,
		"voltou_ao_chao": _heroi.is_on_floor(),
	}
	if apice - y0 < 0.9:
		falhas.append("pulo baixo demais (%.2f m)" % (apice - y0))
	if no_ar_com_idle:
		falhas.append("houve quadro no ar com estado de locomocao/idle")
	if not sequencia.has("Pulo"):
		falhas.append("nao entrou no clip Jump_Start (estado Pulo)")
	if not sequencia.has("Ar"):
		falhas.append("nao entrou no clip Jump_Air (estado Ar)")
	if not (sequencia.has("Pouso") or sequencia.has("Pouso_Forte")):
		falhas.append("nao entrou em clip de aterrissagem")
	if not _heroi.is_on_floor():
		falhas.append("nao voltou ao chao depois do pulo")

	# Pulo duplo é proibido.
	await _montar()
	_heroi._saltar()
	await _passos(10)
	var y_antes := _heroi.global_position.y
	var vy_antes := _heroi.velocity.y
	Input.action_press("pular")
	await get_tree().physics_frame
	Input.action_release("pular")
	await _passos(3)
	var subiu_de_novo := _heroi.velocity.y > vy_antes + 1.0
	relatorio["casos"]["pulo"]["pulo_duplo_bloqueado"] = not subiu_de_novo
	if subiu_de_novo:
		falhas.append("pulo duplo no ar nao foi bloqueado")
	_soltar_tudo()


# -------------------------------------------------------------- 5. esquiva

func _caso_esquiva() -> void:
	var res := {}
	var distancias: Array[float] = []
	for hz in [30, 60, 120]:
		await _montar(hz)
		Input.action_press("mover_frente")
		await _passos(int(hz * 0.4))
		var p0 := _heroi.global_position
		Input.action_press("esquivar")
		# O sinal `physics_frame` chega ANTES do passo de física, então soltar
		# aqui apagaria a direção justamente no quadro que inicia a esquiva.
		await _passos(3)
		_soltar_tudo()
		var estados: Array[String] = []
		var iframes := 0
		var d := Vector3.ZERO
		for i in int(hz * 1.6):
			await get_tree().physics_frame
			var e := _estado_anim()
			if estados.is_empty() or estados[-1] != e:
				estados.append(e)
			if _heroi._invulneravel > 0.0:
				iframes += 1
			if _heroi._estado != Heroi.E.ESQUIVA and i > 2:
				d = _heroi.global_position - p0
				break
		d.y = 0.0
		distancias.append(d.length())
		res[str(hz)] = {
			"distancia_total": snappedf(d.length(), 0.001),
			"estados": estados,
			"quadros_invulneravel": iframes,
		}
		if estados.has("Jog") or estados.has("Walk"):
			falhas.append("esquiva a %d Hz caiu em clip de corrida" % hz)
		if not estados.has("Rolar"):
			falhas.append("esquiva com direcao a %d Hz nao usou o rolamento (estados=%s)"
				% [hz, estados])
		if iframes == 0:
			falhas.append("esquiva a %d Hz sem invulnerabilidade" % hz)
		if d.length() < Heroi.DIST_ESQUIVA * 0.75 or d.length() > Heroi.DIST_ESQUIVA * 1.3:
			falhas.append("esquiva a %d Hz percorreu %.2f m (alvo %.2f m)"
				% [hz, d.length(), Heroi.DIST_ESQUIVA])
	var menor: float = distancias.min()
	var maior: float = distancias.max()
	var erro := (maior - menor) / maxf(maior, 0.001)
	res["erro_relativo_distancia"] = snappedf(erro, 0.0001)
	Engine.physics_ticks_per_second = 60
	relatorio["casos"]["esquiva"] = res
	if erro > 0.06:
		falhas.append("distancia da esquiva varia %.2f%% entre 30/60/120 Hz"
			% (erro * 100.0))

	# Esquiva parado usa o mortal para trás e recua de verdade.
	await _montar()
	var p1 := _heroi.global_position
	Input.action_press("esquivar")
	await get_tree().physics_frame
	Input.action_release("esquivar")
	var estado_parado := ""
	for i in 45:
		await get_tree().physics_frame
		if estado_parado == "" and _estado_anim() != AnimMaquina.LOCOMOCAO:
			estado_parado = _estado_anim()
	var deslocou := (_heroi.global_position - p1)
	deslocou.y = 0.0
	relatorio["casos"]["esquiva"]["parado"] = {
		"estado": estado_parado,
		"distancia": snappedf(deslocou.length(), 0.001),
	}
	if estado_parado != "Recuar" and estado_parado != "Rolar":
		falhas.append("esquiva sem direcao nao usou clip real (%s)" % estado_parado)
	if deslocou.length() < 1.0:
		falhas.append("esquiva sem direcao quase nao deslocou (%.2f m)" % deslocou.length())
	_soltar_tudo()


func _caso_esquiva_no_ar() -> void:
	await _montar()
	_heroi._saltar()
	await _passos(12)
	var estado_antes := _estado_anim()
	_heroi._rolar(Vector3(0, 0, -1))
	await get_tree().physics_frame
	var estado_depois := _estado_anim()
	relatorio["casos"]["esquiva_no_ar_bloqueada"] = {
		"estado_antes": estado_antes,
		"estado_depois": estado_depois,
		"bloqueada": estado_depois != "Rolar" and estado_depois != "Recuar",
	}
	if estado_depois == "Rolar" or estado_depois == "Recuar":
		falhas.append("esquiva no ar nao foi bloqueada")
	_soltar_tudo()


# ---------------------------------------------------------------- 6. combo

func _caso_combo() -> void:
	await _montar()
	var vistos: Array[String] = []
	for golpe in 3:
		Input.action_press("atacar")
		await get_tree().physics_frame
		Input.action_release("atacar")
		# Espera o golpe REALMENTE começar antes de anotar: sair cedo demais
		# fazia a amostragem pular o segundo clip e acusar falha errada.
		var entrou := false
		for i in 30:
			await get_tree().physics_frame
			if _heroi._estado == Heroi.E.ATAQUE:
				entrou = true
				break
		if not entrou:
			falhas.append("golpe %d nao entrou no estado de ataque" % (golpe + 1))
			break
		for i in 30:
			await get_tree().physics_frame
			var e := _estado_anim()
			if e.begins_with("Golpe"):
				if not vistos.has(e):
					vistos.append(e)
				break
		# deixa o golpe terminar, mas dentro da janela de combo
		for i in 40:
			await get_tree().physics_frame
			if _heroi._estado != Heroi.E.ATAQUE:
				break
	relatorio["casos"]["combo"] = {
		"golpes_distintos": vistos,
		"quantidade": vistos.size(),
		"janela_combo_s": Heroi.JANELA_COMBO,
	}
	if vistos.size() < 3:
		falhas.append("combo nao usa tres clips distintos (%s)" % [vistos])
	_soltar_tudo()


# ------------------------------------------------- 8. nunca volta à T-pose

## Compara a pose de CADA osso com a pose de descanso, quadro a quadro, durante
## o combo inteiro — inclusive no quadro do hit stop.
##
## O Pai relatou "às vezes pisca pra T-pose ao atacar". A causa era o hit stop
## desligar `AnimationTree.active`, o que devolve o esqueleto ao rest pose.
## Este caso quebra se alguém desligar a árvore de novo.
func _caso_sem_tpose() -> void:
	await _montar()
	var esqueleto := _heroi.modelo.find_child("Skeleton3D", true, false) as Skeleton3D
	if esqueleto == null:
		falhas.append("sem Skeleton3D para medir a pose")
		return
	# Alvo na frente, para o golpe ACERTAR e disparar o hit stop.
	var alvo := _spawn_alvo(_heroi.global_position + _heroi.frente() * 1.5)
	await _passos(8)

	var quadros := 0
	var quadros_em_descanso := 0
	var hitstop_visto := false
	var arvore_desligada := false
	var escalas: Array[float] = []
	for golpe in 3:
		Input.action_press("atacar")
		await get_tree().physics_frame
		Input.action_release("atacar")
		for i in 45:
			await get_tree().physics_frame
			quadros += 1
			if _heroi._hitstop > 0.0:
				hitstop_visto = true
			if _heroi.anim and _heroi.anim.tree and not _heroi.anim.tree.active:
				arvore_desligada = true
			if _heroi.anim:
				var e: float = _heroi.anim.escala_tempo()
				if not escalas.has(e):
					escalas.append(e)
			if _em_pose_de_descanso(esqueleto):
				quadros_em_descanso += 1
			if _heroi._estado == Heroi.E.LOCOMOCAO and i > 6:
				break
	if is_instance_valid(alvo):
		alvo.free()
	relatorio["casos"]["sem_tpose"] = {
		"quadros_medidos": quadros,
		"quadros_em_pose_de_descanso": quadros_em_descanso,
		"hitstop_aconteceu": hitstop_visto,
		"arvore_foi_desligada": arvore_desligada,
		"escalas_de_tempo_vistas": escalas,
	}
	if quadros < 30:
		falhas.append("combo curto demais para medir a T-pose (%d quadros)" % quadros)
	if not hitstop_visto:
		falhas.append("o hit stop nao aconteceu; o teste nao cobriu o caso relatado")
	if arvore_desligada:
		falhas.append("AnimationTree foi desligada — isso devolve o esqueleto à T-pose")
	if quadros_em_descanso > 0:
		falhas.append("o esqueleto ficou na pose de descanso em %d quadro(s)"
			% quadros_em_descanso)
	_soltar_tudo()

## Verdadeiro quando TODOS os ossos estão exatamente na pose de descanso, que é
## o sintoma da T-pose. Um osso fora já basta para não ser.
func _em_pose_de_descanso(esqueleto: Skeleton3D) -> bool:
	for i in esqueleto.get_bone_count():
		var descanso: Transform3D = esqueleto.get_bone_rest(i)
		var atual: Quaternion = esqueleto.get_bone_pose_rotation(i)
		if atual.angle_to(descanso.basis.get_rotation_quaternion()) > 0.02:
			return false
	return true

# ----------------------------------------------------------------- 7. spam

func _caso_spam() -> void:
	await _montar()
	var p0 := _heroi.global_position
	var estados := {}
	var y_min := p0.y
	var y_max := p0.y
	for i in 240:
		for a in ["mover_frente", "mover_esq", "mover_dir", "mover_tras",
				"pular", "esquivar", "atacar"]:
			if randf() < 0.35:
				Input.action_press(a)
			else:
				Input.action_release(a)
		await get_tree().physics_frame
		var e := _estado_anim()
		estados[e] = int(estados.get(e, 0)) + 1
		y_min = minf(y_min, _heroi.global_position.y)
		y_max = maxf(y_max, _heroi.global_position.y)
	_soltar_tudo()
	await _passos(60)
	var final := _estado_anim()
	relatorio["casos"]["spam"] = {
		"estados_visitados": estados.keys(),
		"y_min": snappedf(y_min, 0.001),
		"y_max": snappedf(y_max, 0.001),
		"estado_final": final,
		"vivo": is_instance_valid(_heroi),
	}
	if y_min < -1.5:
		falhas.append("spam de teclas afundou o heroi no chao (y=%.2f)" % y_min)
	if final != AnimMaquina.LOCOMOCAO:
		falhas.append("apos o spam o heroi nao voltou para a locomocao (%s)" % final)
