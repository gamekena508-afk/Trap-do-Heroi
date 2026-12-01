extends Node
## Sistema de diálogo: painel com moldura, retrato ao vivo do NPC, nome, texto
## em streaming, escolhas, histórico, câmera de conversa e voz.
##
## Os textos ficam em `res://dados/dialogos.json`, fora do código.

signal aberto(tipo: String)
signal fechado
signal linha_exibida(tipo: String, no: String, texto: String)

const ARQUIVO := "res://dados/dialogos.json"
const VELOCIDADE_TEXTO := 46.0   ## caracteres por segundo
const LARGURA_RETRATO := 260

var ativo := false
var historico: Array[Dictionary] = []

var _dados := {}
var _npc: Node3D = null
var _tipo := ""
var _no := ""
var _camada: CanvasLayer
var _painel: PanelContainer
var _lbl_nome: Label
var _lbl_texto: RichTextLabel
var _caixa_opcoes: VBoxContainer
var _retrato: TextureRect
var _subviewport: SubViewport
var _camera_retrato: Camera3D
var _dica: Label
var _revelando := false
var _opcoes_atuais: Array = []
var _foco := 0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_carregar()

func _carregar() -> void:
	if not FileAccess.file_exists(ARQUIVO):
		push_warning("[dialogo] arquivo ausente: %s" % ARQUIVO)
		return
	var texto := FileAccess.get_file_as_string(ARQUIVO)
	var parseado = JSON.parse_string(texto)
	if typeof(parseado) == TYPE_DICTIONARY:
		_dados = parseado
	else:
		push_error("[dialogo] JSON inválido em %s" % ARQUIVO)

func tem_dialogo(tipo: String) -> bool:
	return _dados.has(tipo)

# ------------------------------------------------------------------ abrir

func abrir(npc: Node3D) -> void:
	var tipo := str(npc.get("tipo"))
	if not _dados.has(tipo) or ativo:
		return
	_npc = npc
	_tipo = tipo
	ativo = true
	_construir()
	_montar_retrato(npc)
	aberto.emit(tipo)
	_ir_para_no(str(_dados[tipo].get("raiz", "saudacao")))

func fechar() -> void:
	if not ativo:
		return
	ativo = false
	VozNpc.cancelar()
	if is_instance_valid(_npc) and _npc.has_method("encerrar_conversa"):
		_npc.encerrar_conversa()
	_npc = null
	if is_instance_valid(_camada):
		_camada.queue_free()
	_camada = null
	fechado.emit()

# ------------------------------------------------------------------- UI

func _construir() -> void:
	_camada = CanvasLayer.new()
	_camada.layer = 40
	add_child(_camada)

	var raiz := Control.new()
	raiz.set_anchors_preset(Control.PRESET_FULL_RECT)
	raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_camada.add_child(raiz)

	_painel = PanelContainer.new()
	_painel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_painel.offset_left = 90
	_painel.offset_right = -90
	_painel.offset_top = -300
	_painel.offset_bottom = -40
	_painel.add_theme_stylebox_override("panel", UITema.painel_pergaminho())
	raiz.add_child(_painel)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 18)
	_painel.add_child(linha)

	var moldura := PanelContainer.new()
	moldura.custom_minimum_size = Vector2(LARGURA_RETRATO, LARGURA_RETRATO)
	moldura.add_theme_stylebox_override("panel", UITema.moldura_retrato())
	linha.add_child(moldura)
	_retrato = TextureRect.new()
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_retrato.custom_minimum_size = Vector2(LARGURA_RETRATO - 16, LARGURA_RETRATO - 16)
	moldura.add_child(_retrato)

	var coluna := VBoxContainer.new()
	coluna.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	coluna.add_theme_constant_override("separation", 10)
	linha.add_child(coluna)

	_lbl_nome = UITema.titulo("", 34)
	coluna.add_child(_lbl_nome)

	_lbl_texto = RichTextLabel.new()
	_lbl_texto.bbcode_enabled = true
	_lbl_texto.fit_content = false
	_lbl_texto.scroll_active = false
	_lbl_texto.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lbl_texto.custom_minimum_size = Vector2(0, 96)
	_lbl_texto.add_theme_font_size_override("normal_font_size", 26)
	_lbl_texto.add_theme_color_override("default_color", UITema.TINTA)
	coluna.add_child(_lbl_texto)

	_caixa_opcoes = VBoxContainer.new()
	_caixa_opcoes.add_theme_constant_override("separation", 6)
	coluna.add_child(_caixa_opcoes)

	_dica = UITema.corpo("[E] avançar   ·   [ESC] sair   ·   setas escolhem", 18)
	_dica.modulate.a = 0.75
	coluna.add_child(_dica)

## Retrato ao vivo: uma câmera dentro de um SubViewport que compartilha o mundo
## principal, enquadrando o rosto real do NPC animado.
func _montar_retrato(npc: Node3D) -> void:
	_subviewport = SubViewport.new()
	_subviewport.size = Vector2i(320, 320)
	_subviewport.transparent_bg = true
	_subviewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_subviewport.world_3d = get_tree().root.world_3d
	_subviewport.own_world_3d = false
	_camada.add_child(_subviewport)
	_camera_retrato = Camera3D.new()
	_camera_retrato.fov = 34.0
	_camera_retrato.near = 0.05
	_subviewport.add_child(_camera_retrato)
	_atualizar_camera_retrato()
	_retrato.texture = _subviewport.get_texture()

func _atualizar_camera_retrato() -> void:
	if not is_instance_valid(_npc) or _camera_retrato == null:
		return
	var altura := 1.55
	if str(_npc.get("tipo")) == "ferreiro":
		altura = 1.2
	var cabeca: Vector3 = _npc.global_position + Vector3(0, altura, 0)
	# Frente do modelo é +Z (ver `Heroi.frente`): antes o retrato pegava a nuca.
	var frente: Vector3 = _npc.global_transform.basis.z
	_camera_retrato.global_position = cabeca + frente * 0.95 + Vector3(0.18, 0.1, 0)
	_camera_retrato.look_at(cabeca, Vector3.UP)

# ---------------------------------------------------------------- navegação

func _ir_para_no(id: String) -> void:
	if not ativo or not _dados.has(_tipo):
		return
	var nos: Dictionary = _dados[_tipo].get("nos", {})
	if not nos.has(id):
		fechar()
		return
	_no = id
	var no: Dictionary = nos[id]
	var nome := str(_dados[_tipo].get("nome", _tipo.capitalize()))
	var texto := str(no.get("texto", ""))
	_lbl_nome.text = nome
	historico.append({"nome": nome, "texto": texto})
	linha_exibida.emit(_tipo, id, texto)
	if is_instance_valid(_npc) and _npc.has_method("manter_conversa"):
		_npc.manter_conversa(texto.length() / VELOCIDADE_TEXTO + 4.0)
	VozNpc.falar(str(_dados[_tipo].get("voz", _tipo)), texto)
	_revelar(texto)
	_montar_opcoes(no.get("opcoes", []))

## Texto em streaming: aparece progressivamente e pode ser pulado.
func _revelar(texto: String) -> void:
	_lbl_texto.text = texto
	_lbl_texto.visible_ratio = 0.0
	_revelando = true
	var duracao: float = maxf(texto.length() / VELOCIDADE_TEXTO, 0.2)
	var tw := create_tween()
	tw.tween_property(_lbl_texto, "visible_ratio", 1.0, duracao)
	tw.tween_callback(func(): _revelando = false)

func _completar_texto() -> void:
	_lbl_texto.visible_ratio = 1.0
	_revelando = false

func _montar_opcoes(opcoes: Array) -> void:
	for f in _caixa_opcoes.get_children():
		f.queue_free()
	_opcoes_atuais = []
	_foco = 0
	for o in opcoes:
		if not _condicao_ok(o.get("se", {})):
			continue
		_opcoes_atuais.append(o)
	for i in _opcoes_atuais.size():
		var o: Dictionary = _opcoes_atuais[i]
		var b := UITema.botao(str(o.get("texto", "...")))
		b.pressed.connect(_escolher.bind(i))
		_caixa_opcoes.add_child(b)
	if _opcoes_atuais.size() > 0:
		_caixa_opcoes.get_child(0).grab_focus()

func _condicao_ok(se) -> bool:
	if typeof(se) != TYPE_DICTIONARY or se.is_empty():
		return true
	if se.has("nivel_min") and GameState.nivel < int(se["nivel_min"]):
		return false
	if se.has("quest_concluida"):
		var id := int(se["quest_concluida"])
		if str(GameState.quests.get(id, "")) != "done":
			return false
	if se.has("noite") and bool(se["noite"]) != RelogioMundo.e_noite():
		return false
	# §16: "progressão de diálogos após eventos e bosses". O ato da campanha é
	# derivado do estado do mundo, então uma linha marcada com `ato_min: 4` só
	# aparece depois que Vharkul cai — sem ninguém precisar lembrar de acender
	# uma bandeira quando o chefe morre.
	if se.has("ato_min") and Campanha.ato() < int(se["ato_min"]):
		return false
	if se.has("ato_max") and Campanha.ato() > int(se["ato_max"]):
		return false
	return true

func _escolher(indice: int) -> void:
	if indice < 0 or indice >= _opcoes_atuais.size():
		return
	var o: Dictionary = _opcoes_atuais[indice]
	AudioManager.sfx("click")
	match str(o.get("acao", "")):
		"fechar":
			fechar()
			return
		"servico":
			var npc := _npc
			fechar()
			if is_instance_valid(npc) and npc.has_method("abrir_servico"):
				npc.abrir_servico()
			return
	if o.has("ir"):
		_ir_para_no(str(o["ir"]))
	else:
		fechar()

# ------------------------------------------------------------------ laço

func _process(_delta: float) -> void:
	if ativo:
		_atualizar_camera_retrato()

func _input(evento: InputEvent) -> void:
	if not ativo or not (evento is InputEventKey) or not evento.pressed:
		return
	var tecla := (evento as InputEventKey).physical_keycode
	if tecla == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		fechar()
	elif tecla == KEY_E or tecla == KEY_ENTER or tecla == KEY_SPACE:
		get_viewport().set_input_as_handled()
		if _revelando:
			_completar_texto()
		elif _opcoes_atuais.size() == 1:
			_escolher(0)
		elif _opcoes_atuais.is_empty():
			fechar()
	elif tecla == KEY_DOWN or tecla == KEY_UP:
		if _opcoes_atuais.size() > 1:
			get_viewport().set_input_as_handled()
			_foco = wrapi(_foco + (1 if tecla == KEY_DOWN else -1), 0, _opcoes_atuais.size())
			_caixa_opcoes.get_child(_foco).grab_focus()
	elif tecla >= KEY_1 and tecla <= KEY_9:
		var i := tecla - KEY_1
		if i < _opcoes_atuais.size():
			get_viewport().set_input_as_handled()
			_escolher(i)
