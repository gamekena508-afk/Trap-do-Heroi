extends Node3D
## Menu inicial: logo sobre a vila 3D ao vivo, no mesmo vocabulário visual do
## jogo. A câmera fica num percurso escolhido, não numa órbita cega.

const PONTOS := [
	[Vector3(16.0, 6.5, 24.0), Vector3(0.0, 2.4, 4.0)],
	[Vector3(-20.0, 8.0, 16.0), Vector3(-4.0, 2.0, -2.0)],
	[Vector3(0.0, 7.0, 34.0), Vector3(0.0, 4.0, 22.0)],
]

var _cam: Camera3D
var _t := 0.0
var _indice := 0

func _ready() -> void:
	# O menu mostra a vila de dia, cheia de luz, sem depender do relógio salvo.
	RelogioMundo.pausado = true
	RelogioMundo.definir_hora(9.5)
	var vila := Node3D.new()
	vila.set_script(load("res://scripts/vila.gd"))
	vila.set("modo_menu", true)
	# Pré-carregamento com tela de carregamento honesta, ligável em Opções.
	#
	# MEDIDO: o primeiro toque em cada malha custa ~130 ms, e distribuir esse
	# custo em quadros melhorou a vila mas piorou a floresta, onde ele disputa
	# quadro com a geração de chunk. Pagar tudo de uma vez, com o jogador
	# olhando uma barra, é o único momento em que travar é honesto.
	#
	# Desligado, o jogo entra na hora e engole os engasgos. A escolha é do dono.
	if bool(Config.ler("precarregar", true)):
		var tela := CanvasLayer.new()
		tela.set_script(load("res://scripts/ui/carregando.gd"))
		add_child(tela)
	else:
		Aquecimento.preparar_em_fila(self, "floresta", 1)
	add_child(vila)
	_cam = Camera3D.new()
	_cam.fov = 55.0
	add_child(_cam)
	_cam.current = true
	_aplicar_camera(0.0)
	_ui()
	AudioManager.definir_contexto("menu", true)
	AudioManager.tocar_musica(true)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	EventBus.prova.emit("menu_inicial")

func _process(delta: float) -> void:
	_t += delta * 0.1
	if _t >= 1.0:
		_t = 0.0
		_indice = (_indice + 1) % PONTOS.size()
	_aplicar_camera(_t)

func _aplicar_camera(t: float) -> void:
	var atual: Array = PONTOS[_indice]
	var proximo: Array = PONTOS[(_indice + 1) % PONTOS.size()]
	var suave := smoothstep(0.0, 1.0, clampf((t - 0.82) / 0.18, 0.0, 1.0))
	var pos: Vector3 = (atual[0] as Vector3).lerp(proximo[0], suave)
	var alvo: Vector3 = (atual[1] as Vector3).lerp(proximo[1], suave)
	# Deriva lenta dentro do mesmo enquadramento, para não ficar estático.
	pos += Vector3(sin(_t * TAU) * 1.2, 0.0, cos(_t * TAU) * 1.2)
	_cam.global_position = pos
	_cam.look_at(alvo)

func _ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var ui := Control.new()
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(ui)

	# véu que separa a interface do cenário sem apagá-lo
	var veu := ColorRect.new()
	veu.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	veu.custom_minimum_size = Vector2(560, 0)
	veu.size = Vector2(560, get_viewport().get_visible_rect().size.y)
	veu.color = Color(0.06, 0.05, 0.04, 0.55)
	ui.add_child(veu)

	var logo := TextureRect.new()
	if false and ResourceLoader.exists("res://assets/referencias/logo.png"):
		logo.texture = load("res://assets/referencias/logo.png")
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.position = Vector2(40, 40)
	logo.size = Vector2(480, 320)
	logo.pivot_offset = Vector2(240, 160)
	ui.add_child(logo)
	var titulo := Label.new()
	titulo.text = "Trap do Herói"
	titulo.add_theme_font_size_override("font_size", 56)
	titulo.position = Vector2(50, 140)
	ui.add_child(titulo)
	if not bool(Config.ler("reduzir_movimento", false)):
		var tw := logo.create_tween().set_loops()
		tw.tween_property(logo, "scale", Vector2(1.03, 1.03), 1.4).set_trans(Tween.TRANS_SINE)
		tw.tween_property(logo, "scale", Vector2.ONE, 1.4).set_trans(Tween.TRANS_SINE)

	var painel := PanelContainer.new()
	painel.position = Vector2(40, 380)
	painel.custom_minimum_size = Vector2(480, 0)
	painel.add_theme_stylebox_override("panel", UITema.painel_hud(UITema.METAL, 18))
	ui.add_child(painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	painel.add_child(v)

	var primeiro: Button = null
	for s in SaveManager.SLOTS:
		var resumo := SaveManager.resumo(s)
		if resumo.is_empty():
			continue
		var b := UITema.botao("Continuar — slot %d (nível %d, dia %d)"
			% [s + 1, int(resumo["nivel"]), int(resumo["dia"])], 444)
		b.pressed.connect(func():
			if SaveManager.carregar(s):
				_iniciar_jogo()
			else:
				EventBus.toast.emit("Save ilegível no slot %d." % (s + 1),
					UITema.SANGUE))
		v.add_child(b)
		if primeiro == null:
			primeiro = b

	var novo := UITema.botao("Novo jogo", 444)
	novo.pressed.connect(_confirmar_novo)
	v.add_child(novo)
	if primeiro == null:
		primeiro = novo

	var cfg := UITema.botao("Configurações", 444)
	cfg.pressed.connect(func(): UIManager.abrir("opcoes"))
	v.add_child(cfg)
	var cred := UITema.botao("Créditos", 444)
	cred.pressed.connect(func(): UIManager.abrir("creditos"))
	v.add_child(cred)
	var sair := UITema.botao("Sair", 444)
	sair.pressed.connect(func(): get_tree().quit())
	v.add_child(sair)
	primeiro.grab_focus()

	var rodape := UITema.hud_texto("Trap do Herói — Carvalho", 18, UITema.PERGAMINHO)
	rodape.position = Vector2(40, get_viewport().get_visible_rect().size.y - 46)
	ui.add_child(rodape)

## Novo jogo por cima de um save existente pede confirmação explícita.
func _confirmar_novo() -> void:
	var existe := false
	for s in SaveManager.SLOTS:
		if not SaveManager.resumo(s).is_empty():
			existe = true
	if not existe:
		_novo_jogo()
		return
	var dialogo := ConfirmationDialog.new()
	dialogo.title = "Novo jogo"
	dialogo.dialog_text = "Já existe partida salva. Começar de novo usa o slot 1 e apaga o que estiver nele."
	dialogo.ok_button_text = "Começar mesmo assim"
	dialogo.cancel_button_text = "Voltar"
	add_child(dialogo)
	dialogo.confirmed.connect(_novo_jogo)
	dialogo.popup_centered(Vector2i(560, 200))

func _novo_jogo() -> void:
	SaveManager.slot_atual = 0
	SaveManager.apagar(0)
	GameState.nova_partida()
	InventoryManager.resetar()
	ReceitaDB.resetar()
	_iniciar_jogo()

func _iniciar_jogo() -> void:
	AudioManager.sfx("click")
	AudioManager.definir_contexto("menu", false)
	RelogioMundo.pausado = false
	UIManager.fechar_tudo()
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
