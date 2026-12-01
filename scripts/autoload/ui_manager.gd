extends CanvasLayer
## Gerencia telas de UI empilhadas. Cada tela é um Control construído por script.

var pilha: Array = []
var hud: Control = null

func _ready() -> void:
	layer = 10
	EventBus.heroi_morreu.connect(func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		abrir("try_again")
	)

func garantir_hud() -> void:
	if hud == null and is_inside_tree():
		var s = load("res://scripts/ui/hud.gd")
		if s:
			hud = s.new()
			add_child(hud)

func registrar_hud(h: Control) -> void:
	hud = h

func preencher_viewport(controle: Control) -> void:
	controle.position = Vector2.ZERO
	controle.size = get_viewport().get_visible_rect().size

## Margem mínima entre o painel e a borda da tela.
const MARGEM_TELA := 24.0

## Centraliza SEM deixar o painel maior que a tela.
##
## DEFEITO CORRIGIDO em 2026-08-26: num viewport real de 1280x720 os painéis
## (1150x780, 1120x720, 1180x760) estouravam a tela e ficavam cortados nos
## quatro lados — `tests/provas/ui/inventario_1280x720.png` da versão anterior.
func centralizar(controle: Control, tamanho: Vector2) -> void:
	var viewport_size := get_viewport().get_visible_rect().size
	var util := viewport_size - Vector2(MARGEM_TELA, MARGEM_TELA) * 2.0
	var final := Vector2(minf(tamanho.x, util.x), minf(tamanho.y, util.y))
	controle.position = (viewport_size - final) * 0.5
	controle.size = final
	controle.custom_minimum_size = final

## Quanto de tela sobra para o miolo de uma tela cheia, já descontando margem.
func area_util() -> Vector2:
	return get_viewport().get_visible_rect().size \
		- Vector2(MARGEM_TELA, MARGEM_TELA) * 2.0

func hud_visivel(v: bool) -> void:
	if hud:
		hud.visible = v

func abrir(nome: String) -> void:
	if tela_aberta(nome):
		return
	var tela := _criar_tela(nome)
	if tela == null:
		return
	tela.name = nome.to_pascal_case()
	add_child(tela)
	pilha.append(tela)
	# §38: navegação por teclado e controle. Sem um foco inicial, `ui_down` e o
	# direcional do controle não têm de onde começar e a tela fica inalcançável
	# para quem não usa mouse.
	_focar_primeiro.call_deferred(tela)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	AudioManager.sfx("click")
	EventBus.prova.emit("ui_" + nome)

## Põe o foco no primeiro controle utilizável da tela.
##
## Procura em profundidade e ignora o que está desabilitado — focar um botão
## cinza deixa o jogador preso, porque `ui_accept` nele não faz nada.
func _focar_primeiro(tela: Node) -> void:
	if not is_instance_valid(tela):
		return
	for c in tela.find_children("*", "Button", true, false):
		var b := c as Button
		if b.disabled or not b.is_visible_in_tree():
			continue
		b.focus_mode = Control.FOCUS_ALL
		b.grab_focus()
		return

func fechar_topo() -> void:
	if pilha.is_empty():
		return
	var t = pilha.pop_back()
	t.queue_free()
	if pilha.is_empty():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func fechar_tela(nome: String) -> void:
	for i in range(pilha.size() - 1, -1, -1):
		if pilha[i].name.begins_with(nome.to_pascal_case()):
			pilha[i].queue_free()
			pilha.remove_at(i)

func fechar_tudo() -> void:
	for t in pilha:
		t.queue_free()
	pilha.clear()

func tela_aberta(nome: String) -> bool:
	for t in pilha:
		if t.name.begins_with(nome.to_pascal_case()):
			return true
	return false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("inventario"):
		if tela_aberta("inventario"):
			fechar_tela("inventario")
		elif pilha.is_empty():
			abrir("inventario")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("mapa"):
		if tela_aberta("mapa"):
			fechar_tela("mapa")
		elif pilha.is_empty():
			abrir("mapa")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("codex"):
		if tela_aberta("codex_tela"):
			fechar_tela("codex_tela")
		elif pilha.is_empty():
			abrir("codex_tela")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("habilidades"):
		if tela_aberta("habilidades_tela"):
			fechar_tela("habilidades_tela")
		elif pilha.is_empty():
			abrir("habilidades_tela")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pausa"):
		if pilha.size() > 0 and not tela_aberta("try_again"):
			fechar_topo()
		elif not tela_aberta("try_again") and not tela_aberta("pausa"):
			abrir("pausa")
		get_viewport().set_input_as_handled()

func _criar_tela(nome: String) -> Control:
	var caminho := "res://scripts/ui/%s.gd" % nome
	if ResourceLoader.exists(caminho):
		var s = load(caminho)
		if s:
			return s.new()
	return null
