extends Control
## Configurações reais: vídeo, áudio, controles e acessibilidade.
## Tudo que muda aqui vai para `Config` e persiste em `user://config.json`.

const TAM := Vector2(920, 700)

var abas: TabContainer

func _ready() -> void:
	UIManager.centralizar(self, TAM)
	var painel := PanelContainer.new()
	painel.set_anchors_preset(Control.PRESET_FULL_RECT)
	painel.add_theme_stylebox_override("panel", UITema.painel_pergaminho())
	add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)
	col.add_child(UITema.titulo("Configurações", 36))
	col.add_child(UITema.filete())

	abas = TabContainer.new()
	abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	abas.custom_minimum_size = Vector2(0,
		clampf(UIManager.area_util().y - 190.0, 220.0, 480.0))
	col.add_child(abas)
	abas.add_child(_aba_video())
	abas.add_child(_aba_audio())
	abas.add_child(_aba_controles())
	abas.add_child(_aba_acessibilidade())

	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 10)
	col.add_child(rodape)
	var restaurar := UITema.botao("Restaurar padrões", 260)
	restaurar.pressed.connect(func():
		Config.restaurar_padroes()
		UIManager.fechar_tela("opcoes")
		UIManager.abrir("opcoes"))
	rodape.add_child(restaurar)
	var espaco := Control.new()
	espaco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rodape.add_child(espaco)
	var fechar := UITema.botao("Voltar", 200)
	fechar.pressed.connect(func(): UIManager.fechar_tela("opcoes"))
	rodape.add_child(fechar)
	fechar.grab_focus()

# ------------------------------------------------------------------- abas

func _caixa(titulo: String) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.name = titulo
	v.add_theme_constant_override("separation", 12)
	return v

func _aba_video() -> VBoxContainer:
	var v := _caixa("Vídeo")
	v.add_child(_opcoes("Qualidade das sombras",
		["Baixa (1024)", "Média (2048)", "Alta (4096)"],
		int(Config.ler("qualidade_sombra", 2)),
		func(i): Config.escrever("qualidade_sombra", i)))
	v.add_child(_alternar("Tela cheia", DisplayServer.window_get_mode()
			== DisplayServer.WINDOW_MODE_FULLSCREEN,
		func(on): DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN if on
			else DisplayServer.WINDOW_MODE_WINDOWED)))
	v.add_child(_alternar("Sincronia vertical",
		DisplayServer.window_get_vsync_mode() != DisplayServer.VSYNC_DISABLED,
		func(on): DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED if on else DisplayServer.VSYNC_DISABLED)))
	v.add_child(_deslizante("Duração do dia (minutos)", 2.0, 60.0, 1.0,
		float(Config.ler("duracao_dia_min", 20.0)),
		func(x): Config.escrever("duracao_dia_min", x)))
	return v

func _aba_audio() -> VBoxContainer:
	var v := _caixa("Áudio")
	v.add_child(_deslizante("Música", 0.0, 1.0, 0.05,
		float(Config.ler("volume_musica", 0.55)),
		func(x): Config.escrever("volume_musica", x)))
	v.add_child(_deslizante("Efeitos", 0.0, 1.0, 0.05,
		float(Config.ler("volume_sfx", 0.75)),
		func(x): Config.escrever("volume_sfx", x)))
	v.add_child(_deslizante("Vozes dos NPCs", 0.0, 1.0, 0.05,
		float(Config.ler("volume_voz", 0.9)),
		func(x): Config.escrever("volume_voz", x)))
	var estado := "disponível" if VozNpc.disponivel else "indisponível"
	v.add_child(UITema.corpo("Serviço de voz: %s (%s)" % [VozNpc.endpoint, estado],
		18, UITema.TINTA_CLARA))
	if not VozNpc.ultimo_motivo.is_empty():
		v.add_child(UITema.corpo("Último aviso: %s" % VozNpc.ultimo_motivo, 16,
			UITema.SANGUE))
	return v

func _aba_controles() -> VBoxContainer:
	var v := _caixa("Controles")
	v.add_child(_deslizante("Sensibilidade do mouse", 0.0008, 0.006, 0.0002,
		float(Config.ler("sensibilidade", 0.0026)),
		func(x): Config.escrever("sensibilidade", x)))
	v.add_child(_alternar("Inverter eixo vertical", bool(Config.ler("inverter_y", false)),
		func(on): Config.escrever("inverter_y", on)))
	v.add_child(_alternar("Mostrar barra de controles",
		bool(Config.ler("mostrar_controles", true)),
		func(on): Config.escrever("mostrar_controles", on)))
	v.add_child(UITema.filete())
	v.add_child(UITema.titulo("Teclas", 24))
	for par in [["Mover", "W A S D"], ["Pular", "Espaço"], ["Esquiva", "Shift / K"],
			["Atacar", "J / botão esquerdo"], ["Mirar", "F / botão do meio"],
			["Interagir", "E"], ["Itens", "1 2 3 · roda do mouse"],
			["Poção rápida", "Q"], ["Mochila", "Tab / I"], ["Mapa", "M"],
			["Pausa", "Esc"]]:
		var linha := HBoxContainer.new()
		var nome := UITema.corpo(str(par[0]), 20)
		nome.custom_minimum_size = Vector2(240, 0)
		linha.add_child(nome)
		linha.add_child(UITema.corpo(str(par[1]), 20, UITema.TINTA_CLARA))
		v.add_child(linha)
	return v

func _aba_acessibilidade() -> VBoxContainer:
	var v := _caixa("Acessibilidade")
	v.add_child(_deslizante("Escala da interface", 0.8, 1.6, 0.05,
		float(Config.ler("ui_escala", 1.0)),
		func(x): Config.escrever("ui_escala", x)))
	v.add_child(_alternar("Reduzir movimento e flashes",
		bool(Config.ler("reduzir_movimento", false)),
		func(on): Config.escrever("reduzir_movimento", on)))
	v.add_child(_alternar("Pré-carregar ao abrir o jogo",
		bool(Config.ler("precarregar", true)),
		func(on): Config.escrever("precarregar", on)))
	v.add_child(UITema.corpo(
		"Ligado: alguns segundos de carregamento no início, sem engasgo depois.\n"
		+ "Desligado: entra na hora, com travadinhas ao chegar em lugar novo.",
		15, UITema.TINTA_CLARA))
	v.add_child(_alternar("Alto contraste", bool(Config.ler("contraste_alto", false)),
		func(on): Config.escrever("contraste_alto", on)))
	v.add_child(_alternar("Mostrar relógio do mundo",
		bool(Config.ler("mostrar_relogio", true)),
		func(on): Config.escrever("mostrar_relogio", on)))
	v.add_child(UITema.corpo(
		"A escala da interface e o relógio valem no próximo carregamento da HUD.",
		17, UITema.TINTA_CLARA))
	return v

# ------------------------------------------------------------- componentes

## Rótulo fixo de 300 px estourava a linha em 1280 de largura.
func _largura_rotulo() -> float:
	return clampf(UIManager.area_util().x * 0.3, 190.0, 300.0)

func _deslizante(rotulo: String, minimo: float, maximo: float, passo: float,
		valor: float, ao_mudar: Callable) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	var nome := UITema.corpo(rotulo, 21)
	nome.custom_minimum_size = Vector2(_largura_rotulo(), 0)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linha.add_child(nome)
	var s := HSlider.new()
	s.min_value = minimo
	s.max_value = maximo
	s.step = passo
	s.value = valor
	s.custom_minimum_size = Vector2(clampf(UIManager.area_util().x * 0.3, 180.0, 320.0), 30)
	linha.add_child(s)
	var lbl := UITema.corpo(_formatar(valor), 20, UITema.TINTA_CLARA)
	lbl.custom_minimum_size = Vector2(90, 0)
	linha.add_child(lbl)
	s.value_changed.connect(func(x):
		lbl.text = _formatar(x)
		ao_mudar.call(x))
	return linha

func _formatar(v: float) -> String:
	if v < 0.02:
		return "%.4f" % v
	if v >= 10.0:
		return "%d" % int(round(v))
	return "%.2f" % v

func _alternar(rotulo: String, valor: bool, ao_mudar: Callable) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	var nome := UITema.corpo(rotulo, 21)
	nome.custom_minimum_size = Vector2(_largura_rotulo(), 0)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linha.add_child(nome)
	var b := UITema.botao("Ligado" if valor else "Desligado", 180)
	b.toggle_mode = true
	b.button_pressed = valor
	b.toggled.connect(func(on):
		b.text = "Ligado" if on else "Desligado"
		ao_mudar.call(on))
	linha.add_child(b)
	return linha

func _opcoes(rotulo: String, itens: Array, selecionado: int,
		ao_mudar: Callable) -> HBoxContainer:
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	var nome := UITema.corpo(rotulo, 21)
	nome.custom_minimum_size = Vector2(_largura_rotulo(), 0)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	linha.add_child(nome)
	var ob := OptionButton.new()
	for i in itens.size():
		ob.add_item(str(itens[i]), i)
	ob.selected = clampi(selecionado, 0, itens.size() - 1)
	ob.custom_minimum_size = Vector2(280, 40)
	ob.add_theme_font_size_override("font_size", 20)
	ob.item_selected.connect(func(i): ao_mudar.call(i))
	linha.add_child(ob)
	return linha
