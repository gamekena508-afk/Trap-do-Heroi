extends Control
## Créditos do jogo.

func _ready() -> void:
	UIManager.preencher_viewport(self)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.7)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var v := VBoxContainer.new()
	UIManager.centralizar(v, Vector2(700, 400))
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	for linha in [
		"HERO HERO",
		"Um RPG de ação feito com o Pai 👑",
		"",
		"Engine: Godot 4.7",
		"Arte 3D e animações: equipe Hero Hero",
		"Uma aventura original de Eldur",
		"Inspirado no anúncio do Hero Hero Clicker",
		"Vila Carvalho · Eldur · 2026",
	]:
		var l := Label.new()
		l.text = linha
		l.add_theme_font_size_override("font_size", 34 if linha == "HERO HERO" else 24)
		l.add_theme_color_override("font_color", Color("e8b23a") if linha == "HERO HERO" else Color("f0e6c8"))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	var b := Button.new()
	b.text = "Voltar"
	b.custom_minimum_size = Vector2(240, 56)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("7ab648")
	sb.set_corner_radius_all(10)
	b.add_theme_stylebox_override("normal", sb)
	b.pressed.connect(func(): UIManager.fechar_tela("creditos"))
	v.add_child(b)
