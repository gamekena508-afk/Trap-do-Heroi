extends Control
## Pausa: continuar, salvar em slot, configurações, diário e sair para o menu.

const TAM := Vector2(520, 620)

func _ready() -> void:
	UIManager.preencher_viewport(self)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", UITema.painel_pergaminho(26))
	UIManager.centralizar(painel, TAM)
	add_child(painel)

	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	painel.add_child(v)

	var titulo := UITema.titulo("Pausa", 42)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titulo)
	var estado := UITema.corpo("Dia %d  ·  %s  ·  nível %d" % [
		RelogioMundo.dia, RelogioMundo.hora_formatada(), GameState.nivel],
		20, UITema.TINTA_CLARA)
	estado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(estado)
	v.add_child(UITema.filete())

	var continuar := UITema.botao("Continuar", 460)
	continuar.pressed.connect(func(): UIManager.fechar_topo())
	v.add_child(continuar)

	var mochila := UITema.botao("Mochila", 460)
	mochila.pressed.connect(func(): UIManager.abrir("inventario"))
	v.add_child(mochila)

	var diario := UITema.botao("Diário de missões", 460)
	diario.pressed.connect(func(): UIManager.abrir("quests"))
	v.add_child(diario)

	var mapa := UITema.botao("Mapa", 460)
	mapa.pressed.connect(func(): UIManager.abrir("mapa"))
	v.add_child(mapa)

	var opcoes := UITema.botao("Configurações", 460)
	opcoes.pressed.connect(func(): UIManager.abrir("opcoes"))
	v.add_child(opcoes)

	v.add_child(UITema.filete())
	v.add_child(UITema.corpo("Salvar em:", 20, UITema.TINTA_CLARA))
	var slots := HBoxContainer.new()
	slots.add_theme_constant_override("separation", 8)
	v.add_child(slots)
	for s in SaveManager.SLOTS:
		var resumo := SaveManager.resumo(s)
		var rotulo := "Slot %d\nvazio" % (s + 1)
		if not resumo.is_empty():
			rotulo = "Slot %d\nnv %d · dia %d" % [s + 1, int(resumo["nivel"]),
				int(resumo["dia"])]
		var b := UITema.botao(rotulo, 148)
		b.pressed.connect(func():
			if SaveManager.salvar(s):
				EventBus.toast.emit("Salvo no slot %d." % (s + 1), UITema.VERDE)
			else:
				EventBus.toast.emit("Não consegui salvar: %s"
					% SaveManager.ultimo_erro, UITema.SANGUE)
			UIManager.fechar_tela("pausa")
			UIManager.abrir("pausa"))
		slots.add_child(b)

	v.add_child(UITema.filete())
	var sair := UITema.botao("Salvar e sair para o menu", 460)
	sair.pressed.connect(func():
		SaveManager.salvar()
		UIManager.fechar_tudo()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	v.add_child(sair)
	continuar.grab_focus()
