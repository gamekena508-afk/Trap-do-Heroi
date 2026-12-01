extends Control
## Tela de morte: TRY AGAIN? (homenagem ao anúncio)

func _ready() -> void:
	UIManager.preencher_viewport(self)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var v := VBoxContainer.new()
	UIManager.centralizar(v, Vector2(600, 440))
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 24)
	add_child(v)
	var titulo := Label.new()
	titulo.text = "TRY AGAIN?"
	titulo.add_theme_font_size_override("font_size", 90)
	titulo.add_theme_color_override("font_color", Color("f0e6c8"))
	titulo.add_theme_color_override("font_outline_color", Color("c9463d"))
	titulo.add_theme_constant_override("outline_size", 16)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(titulo)
	var sub := Label.new()
	sub.text = "Você levou uma surra... mas manteve o loot!\n(-10% do ouro)"
	sub.add_theme_font_size_override("font_size", 26)
	sub.add_theme_color_override("font_color", Color("b8b0a6"))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)
	var yes := _botao("YES — voltar pra vila", Color("7ab648"))
	yes.pressed.connect(_tentar_de_novo)
	v.add_child(yes)
	var no := _botao("NO — menu", Color("c9463d"))
	no.pressed.connect(func():
		SaveManager.salvar()
		UIManager.fechar_tudo()
		UIManager.hud_visivel(false)
		get_tree().change_scene_to_file("res://scenes/menu.tscn")
	)
	v.add_child(no)
	EventBus.prova.emit("try_again")

func _botao(texto: String, cor: Color) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(420, 70)
	b.add_theme_font_size_override("font_size", 30)
	var sb := StyleBoxFlat.new()
	sb.bg_color = cor
	sb.set_corner_radius_all(12)
	b.add_theme_stylebox_override("normal", sb)
	var sbp := StyleBoxFlat.new()
	sbp.bg_color = cor.lightened(0.2)
	sbp.set_corner_radius_all(12)
	b.add_theme_stylebox_override("hover", sbp)
	return b

func _tentar_de_novo() -> void:
	UIManager.fechar_tudo()
	var h := get_tree().get_first_node_in_group("heroi")
	if h:
		h.renascer()
		h.position = Vector3(0, 0.2, 0)
	SaveManager.salvar()
	# volta pra vila sempre (respawn seguro)
	get_tree().change_scene_to_file("res://scenes/vila.tscn")
