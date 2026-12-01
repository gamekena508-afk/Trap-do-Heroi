extends Node
## Barramento de eventos global (desacopla gameplay de UI).

signal dano_no_inimigo(pos: Vector3, valor: int)
signal dano_no_heroi(valor: int)
signal inimigo_morto(xp: int, ouro: int, pos: Vector3, nome_variante: String)
signal level_up(nivel: int)
signal ouro_mudou(ouro: int)
signal materiais_mudou(qtd: int)
signal item_pegado(item: Dictionary)
signal heroi_morreu
signal heroi_renasceu
signal prova(nome: String)
signal hp_heroi_mudou(hp: float, hp_max: float)
signal pocoes_mudou(qtd: int)
signal toast(texto: String, cor: Color)
signal quest_progresso(id: int, atual: int, meta: int, titulo: String)
signal alvo_travado(alvo: Node3D)
signal hotbar_mudou
signal boss_ativo(nome: String, hp: float, hp_max: float)
signal boss_fase(nome: String, fase: int, total: int)
signal aparo_certo(pos: Vector3)
signal boss_encerrado
signal objetivo_mudou(texto: String)
signal area_descoberta(chave: String)

## Ações registradas em código (evita serialização frágil no project.godot)
func _ready() -> void:
	_tecla("mover_frente", [KEY_W, KEY_UP])
	_tecla("mover_tras", [KEY_S, KEY_DOWN])
	_tecla("mover_esq", [KEY_A, KEY_LEFT])
	_tecla("mover_dir", [KEY_D, KEY_RIGHT])
	_tecla("atacar", [KEY_J])
	_tecla("pular", [KEY_SPACE])
	_tecla("esquivar", [KEY_SHIFT, KEY_K])
	_tecla("andar", [KEY_ALT])
	_tecla("mirar", [KEY_F])
	_tecla("hotbar_1", [KEY_1])
	_tecla("hotbar_2", [KEY_2])
	_tecla("hotbar_3", [KEY_3])
	_tecla("mapa", [KEY_M])
	_tecla("habilidades", [KEY_H])
	_tecla("codex", [KEY_C])
	var roda_cima := InputEventMouseButton.new()
	roda_cima.button_index = MOUSE_BUTTON_WHEEL_UP
	_add_acao("hotbar_anterior", roda_cima)
	var roda_baixo := InputEventMouseButton.new()
	roda_baixo.button_index = MOUSE_BUTTON_WHEEL_DOWN
	_add_acao("hotbar_proximo", roda_baixo)
	# Bloqueio é SEGURAR, não apertar: o jogador precisa poder ficar na guarda.
	_tecla("bloquear", [KEY_L])
	_tecla("interagir", [KEY_E])
	_tecla("inventario", [KEY_TAB, KEY_I])
	_tecla("pausa", [KEY_ESCAPE])
	_tecla("pocao", [KEY_Q])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	_add_acao("atacar", mb)
	var mm := InputEventMouseButton.new()
	mm.button_index = MOUSE_BUTTON_MIDDLE
	_add_acao("mirar", mm)
	var md := InputEventMouseButton.new()
	md.button_index = MOUSE_BUTTON_RIGHT
	_add_acao("bloquear", md)

	# ------------------------------------------------------------- controle
	#
	# §38 pedia teste com controle e o mapa era só teclado e mouse. Layout de
	# ação padrão (Xbox), que é o que a maioria dos controles reporta:
	#   A pular · X atacar · B esquivar · Y interagir
	#   LB guarda · RB mirar · Start pausa · Select mapa
	#   analógico esquerdo anda · direito gira a câmera
	_botao("pular", JOY_BUTTON_A)
	_botao("atacar", JOY_BUTTON_X)
	_botao("esquivar", JOY_BUTTON_B)
	_botao("interagir", JOY_BUTTON_Y)
	_botao("bloquear", JOY_BUTTON_LEFT_SHOULDER)
	_botao("mirar", JOY_BUTTON_RIGHT_SHOULDER)
	_botao("pausa", JOY_BUTTON_START)
	_botao("mapa", JOY_BUTTON_BACK)
	_botao("inventario", JOY_BUTTON_DPAD_UP)
	_botao("habilidades", JOY_BUTTON_DPAD_LEFT)
	_botao("codex", JOY_BUTTON_DPAD_RIGHT)
	_botao("pocao", JOY_BUTTON_DPAD_DOWN)
	# Analógico esquerdo: as MESMAS ações do WASD, para a leitura de direção
	# continuar sendo uma só (`Input.get_vector`) e a diagonal continuar
	# normalizada do mesmo jeito.
	_eixo("mover_esq", JOY_AXIS_LEFT_X, -1.0)
	_eixo("mover_dir", JOY_AXIS_LEFT_X, 1.0)
	_eixo("mover_frente", JOY_AXIS_LEFT_Y, -1.0)
	_eixo("mover_tras", JOY_AXIS_LEFT_Y, 1.0)
	# Analógico direito: câmera. Ações próprias, lidas por `get_vector` no herói.
	_eixo("cam_esq", JOY_AXIS_RIGHT_X, -1.0)
	_eixo("cam_dir", JOY_AXIS_RIGHT_X, 1.0)
	_eixo("cam_cima", JOY_AXIS_RIGHT_Y, -1.0)
	_eixo("cam_baixo", JOY_AXIS_RIGHT_Y, 1.0)

## Botão de controle numa ação já existente.
func _botao(acao: String, botao: int) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao)
	var ev := InputEventJoypadButton.new()
	ev.button_index = botao
	_add_acao(acao, ev)

## Eixo do analógico numa ação já existente. `sentido` separa esquerda de
## direita no mesmo eixo.
func _eixo(acao: String, eixo: int, sentido: float) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao)
	var ev := InputEventJoypadMotion.new()
	ev.axis = eixo
	ev.axis_value = sentido
	_add_acao(acao, ev)

func _tecla(acao: String, teclas: Array) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao)
	for k in teclas:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		_add_acao(acao, ev)

func _add_acao(acao: String, ev: InputEvent) -> void:
	if not InputMap.has_action(acao):
		InputMap.add_action(acao)
	InputMap.action_add_event(acao, ev)
