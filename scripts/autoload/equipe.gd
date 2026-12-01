extends Node
## Estado persistente do grupo; selecao apenas pela vila.
signal mudou
const LIMITE := 2
const CATALOGO := {
	"guardiao": {"nome": "Guardiao", "papel": "guerreiro", "quest": 0, "dano": 6, "alcance": 2.0},
	"batedora": {"nome": "Batedora", "papel": "arqueira", "quest": 1, "dano": 4, "alcance": 6.0},
	"viajante": {"nome": "Viajante", "papel": "guerreiro", "quest": 2, "dano": 5, "alcance": 2.0},
}
var recrutados: Array[String] = []
var ativos: Array[String] = []
var vinculos: Dictionary = {}

func resetar() -> void:
	recrutados.clear()
	ativos.clear()
	vinculos.clear()
	mudou.emit()

func pode_recrutar(id: String) -> bool:
	if not CATALOGO.has(id):
		return false
	var quest := int(CATALOGO[id]["quest"])
	return quest == 0 or str(QuestDB.estados.get(quest, {}).get("estado", "")) == QuestDB.CONCLUIDA

func recrutar(id: String) -> bool:
	if recrutados.has(id) or not pode_recrutar(id):
		return false
	recrutados.append(id)
	vinculos[id] = 0
	mudou.emit()
	return true

func selecionar(id: String) -> bool:
	if not recrutados.has(id) or ativos.has(id) or ativos.size() >= LIMITE:
		return false
	ativos.append(id)
	mudou.emit()
	return true

func retirar(id: String) -> void:
	ativos.erase(id)
	mudou.emit()

func para_dicionario() -> Dictionary:
	return {"recrutados": recrutados.duplicate(), "ativos": ativos.duplicate(), "vinculos": vinculos.duplicate(true)}

func de_dicionario(d: Dictionary) -> void:
	resetar()
	for id in d.get("recrutados", []):
		if CATALOGO.has(str(id)) and not recrutados.has(str(id)):
			recrutados.append(str(id))
			vinculos[str(id)] = maxi(0, int(d.get("vinculos", {}).get(str(id), 0)))
	for id in d.get("ativos", []):
		if recrutados.has(str(id)) and not ativos.has(str(id)) and ativos.size() < LIMITE:
			ativos.append(str(id))
	mudou.emit()
