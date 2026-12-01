extends SceneTree
func _initialize() -> void:
	call_deferred("_testar")
func _testar() -> void:
	var equipe = root.get_node("Equipe")
	equipe.de_dicionario({"recrutados": ["guardiao", "batedora", "viajante", "invalido"], "ativos": ["guardiao", "guardiao", "batedora", "viajante"], "vinculos": {"guardiao": 2}})
	assert(equipe.recrutados.size() == 3)
	assert(equipe.ativos.size() == 2)
	assert(not equipe.selecionar("viajante"))
	var dados: Dictionary = equipe.para_dicionario()
	equipe.resetar()
	assert(equipe.ativos.is_empty())
	equipe.de_dicionario(dados)
	assert(equipe.ativos.size() == 2 and equipe.vinculos["guardiao"] == 2)
	equipe.retirar("guardiao")
	assert(equipe.selecionar("viajante"))
	print("EQUIPE: OK")
	quit()
