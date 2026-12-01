extends Node3D
## Interacao na vila: recrutar e alternar a equipe, sem interferir nos NPCs antigos.
var prompt_texto := "Formar equipe"
var janela: AcceptDialog
var conteudo: VBoxContainer

func _ready() -> void:
	add_to_group("interagivel")
	var placa := Label3D.new()
	placa.text = "Equipe"
	placa.position.y = 1.8
	placa.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(placa)
	janela = AcceptDialog.new()
	janela.title = "Companheiros — Vila Carvalho"
	janela.ok_button_text = "Voltar"
	janela.confirmed.connect(_fechar)
	janela.canceled.connect(_fechar)
	add_child(janela)
	conteudo = VBoxContainer.new()
	conteudo.custom_minimum_size = Vector2(460, 160)
	janela.add_child(conteudo)

func interagir() -> void:
	_atualizar()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	janela.popup_centered(Vector2i(500, 300))

func _fechar() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _atualizar() -> void:
	for filho in conteudo.get_children():
		conteudo.remove_child(filho)
		filho.queue_free()
	var titulo := Label.new()
	titulo.text = "Equipe: %d/2" % Equipe.ativos.size()
	conteudo.add_child(titulo)
	for id in Equipe.CATALOGO:
		var b := Button.new()
		var dados: Dictionary = Equipe.CATALOGO[id]
		var acao := "Recrutar"
		if Equipe.ativos.has(id):
			acao = "Retirar"
		elif Equipe.recrutados.has(id):
			acao = "Selecionar"
			b.disabled = Equipe.ativos.size() >= Equipe.LIMITE
		else:
			b.disabled = not Equipe.pode_recrutar(id)
			if b.disabled:
				acao = "Conclua a missao %d" % int(dados["quest"])
		b.text = "%s (%s) — %s" % [dados["nome"], dados["papel"], acao]
		b.pressed.connect(_alternar.bind(str(id)))
		conteudo.add_child(b)

func _alternar(id: String) -> void:
	if Equipe.ativos.has(id):
		Equipe.retirar(id)
	elif Equipe.recrutados.has(id):
		Equipe.selecionar(id)
	else:
		Equipe.recrutar(id)
	SaveManager.salvar()
	_atualizar()
