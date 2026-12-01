class_name Biomas
extends RefCounted
## Definição dos biomas do mundo procedural.
##
## Cada bioma tem paleta, densidade de vegetação, tipo de adereço, inimigos,
## clima e som. A escolha é determinística: mesma seed e mesmo chunk sempre
## resultam no mesmo bioma.

const DEF := {
	"floresta": {
		"nome": "Floresta de Eldur",
		"grama": [Color("1f3b2c"), Color("3f7140")],
		"folha": [Color("2e6b2e"), Color("46874a")],
		"tronco": Color("5e4326"),
		"nevoa": Color("5c7a6a"),
		"arvores": [10, 16], "pedras": [2, 4], "tufos": 110,
		"inimigos": ["rato_guerreiro", "rato_arqueiro", "goblin"],
		"chance_bau": 0.10, "escala_arvore": 1.0,
	},
	"campo": {
		"nome": "Planície de Vento",
		"grama": [Color("53663a"), Color("8b9455")],
		"folha": [Color("5a7f42"), Color("7d9c52")],
		"tronco": Color("6b5334"),
		"nevoa": Color("bcc08d"),
		"arvores": [2, 5], "pedras": [1, 3], "tufos": 190,
		"inimigos": ["rato_guerreiro", "goblin"],
		"chance_bau": 0.08, "escala_arvore": 1.15,
	},
	"montanha": {
		"nome": "Serra Partida",
		"grama": [Color("3f3f45"), Color("6d6a66")],
		"folha": [Color("41604a"), Color("55765a")],
		"tronco": Color("4a4038"),
		"nevoa": Color("9aa4ad"),
		"arvores": [2, 4], "pedras": [8, 14], "tufos": 40,
		"inimigos": ["orc", "goblin", "demi_humano"],
		"chance_bau": 0.14, "escala_arvore": 0.8,
	},
	"pantano": {
		"nome": "Charco Corrompido",
		"grama": [Color("242e22"), Color("46503a")],
		"folha": [Color("2a4030"), Color("3c5a3a")],
		"tronco": Color("32291f"),
		"nevoa": Color("4a5a44"),
		"arvores": [8, 14], "pedras": [1, 3], "tufos": 70,
		"inimigos": ["demi_humano", "rato_arqueiro", "orc"],
		"chance_bau": 0.12, "escala_arvore": 1.25,
	},
	"ruinas": {
		"nome": "Ruínas de Pedra Alta",
		"grama": [Color("3a3a34"), Color("6a6558")],
		"folha": [Color("40643f"), Color("587c4c")],
		"tronco": Color("564736"),
		"nevoa": Color("9c9482"),
		"arvores": [1, 3], "pedras": [4, 7], "tufos": 50,
		"inimigos": ["cavaleiro_trevas", "orc", "cavaleiro_vermelho"],
		"chance_bau": 0.22, "escala_arvore": 0.9,
	},
	"covil": {
		"nome": "Covil de Vharkul",
		"grama": [Color("241a1e"), Color("4a2f2c")],
		"folha": [Color("35302c"), Color("4a4038")],
		"tronco": Color("2a2320"),
		"nevoa": Color("6a4038"),
		"arvores": [0, 2], "pedras": [6, 12], "tufos": 20,
		"inimigos": ["cavaleiro_caos", "cavaleiro_vermelho", "orc"],
		"chance_bau": 0.30, "escala_arvore": 0.7,
	},
}

const ORDEM := ["floresta", "campo", "montanha", "pantano", "ruinas", "covil"]

## Bioma de um chunk: distância manda na dificuldade, ruído manda na variedade.
static func de_chunk(c: Vector2i, tamanho: float, seed_mundo: int) -> String:
	var centro := Vector2(c.x * tamanho, c.y * tamanho)
	var d := centro.length()
	if d > 300.0:
		return "covil"
	var rng := RandomNumberGenerator.new()
	# Ruído em blocos de 3x3 chunks: bioma não troca a cada passo.
	rng.seed = hash([seed_mundo, floori(c.x / 3.0), floori(c.y / 3.0)])
	var r := rng.randf()
	if d < 90.0:
		return "floresta"
	if d < 170.0:
		return "floresta" if r < 0.45 else ("campo" if r < 0.75 else "montanha")
	if d < 250.0:
		return "montanha" if r < 0.3 else ("pantano" if r < 0.65 else "ruinas")
	return "ruinas" if r < 0.5 else "pantano"

static func dados(nome: String) -> Dictionary:
	return DEF.get(nome, DEF["floresta"])

static func nome_bonito(nome: String) -> String:
	return str(dados(nome).get("nome", nome.capitalize()))
