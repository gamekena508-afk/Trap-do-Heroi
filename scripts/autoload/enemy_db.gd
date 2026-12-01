extends Node
## Configurações de todas as variantes de inimigos (1 modelo base = N variantes).
## Recolor em runtime: material override por instância.
##
## Campos de IA (todos opcionais, com padrão no `Inimigo`):
##   classe        corpo_a_corpo | distancia | voador
##   poise         dano acumulado que causa atordoamento (0 = 18% do HP)
##   alcance       distância de golpe, em metros, antes da escala
##   antecipacao   fração do clip usada como telegrafo
##   cd_ataque     segundos entre golpes
##   territorio    raio máximo de perseguição a partir do ponto de origem
##   visao_graus   abertura do cone de visão
##   audicao       fração do aggro em que ouve o jogador correndo
## Altura alvo do MODELO em metros, antes da escala da variante. Sem isto todo
## bicho era normalizado para 1,8 m e o Dragão Ancião ficava do tamanho de um
## homem (medido: 2,06 m em `tests/inventario_inimigos.json`).
const ALTURA_POR_BASE := {
	"rato": 1.05,
	"elfa": 1.72,
	# MEDIDO em `tests/inventario_inimigos.json`: com 1.95 e escala 1.5 o orc
	# entrou com **3,51 m** — gigante, não orc. A altura do modelo é a do bicho
	# em pé; a escala é tempero, não o tamanho.
	"orc": 2.05,
	"elfa_maga": 1.70,
	"maga_fogo": 1.68,
	"goblin": 1.55,
	"cavaleiro": 1.85,
	"dragao_jovem": 3.20,
	"dragao_anciao": 6.00,
}

## Bases que ainda NÃO têm esqueleto. Ficam registradas para não sumirem do
## jogo, mas o sorteio do mundo não as usa: monstro congelado é defeito visível.
##
## 2026-08-26: `rato` saiu desta lista. Foi rigado pelo Mesh2Motion local
## (`tools/mesh2motion-cdp-rig.mjs`), 56 ossos que são subconjunto exato dos 66
## do template Humano, com `Idle_A`, `Walk`, `Jog`, `Idle_Talking`, `Greeting`.
const BASES_SEM_RIG: Array[String] = []

const PADRAO_IA := {
	"classe": "corpo_a_corpo", "poise": 0.0, "alcance": 1.9,
	"antecipacao": 0.45, "cd_ataque": 1.4, "territorio": 26.0,
	"visao_graus": 110.0, "audicao": 0.45,
}

## Ajustes de comportamento por família.
const IA_POR_VARIANTE := {
	"rato_guerreiro": {"alcance": 1.5, "cd_ataque": 1.1, "visao_graus": 130.0},
	"elfa_arqueira": {"classe": "distancia", "alcance": 7.0, "cd_ataque": 1.7,
		"antecipacao": 0.6, "territorio": 24.0, "visao_graus": 140.0},
	"elfa_sombria": {"classe": "distancia", "alcance": 8.0, "cd_ataque": 1.5,
		"antecipacao": 0.55, "poise": 35.0, "territorio": 30.0, "visao_graus": 150.0},
	"elfa_matriarca": {"classe": "distancia", "alcance": 9.0, "cd_ataque": 1.3,
		"antecipacao": 0.5, "poise": 120.0, "territorio": 40.0, "visao_graus": 160.0},
	# Maga de verdade fica LONGE e cobra leitura de telegrafo: alcance alto,
	# antecipação longa e poise baixo, para o jogador ser premiado por fechar
	# a distância em vez de trocar golpe.
	"elfa_maga": {"classe": "distancia", "alcance": 10.0, "cd_ataque": 2.0,
		"antecipacao": 0.68, "poise": 22.0, "territorio": 32.0, "visao_graus": 150.0},
	"maga_fogo": {"classe": "distancia", "alcance": 11.0, "cd_ataque": 1.8,
		"antecipacao": 0.72, "poise": 28.0, "territorio": 34.0, "visao_graus": 155.0},
	"rato_arqueiro": {"classe": "distancia", "alcance": 6.0, "cd_ataque": 1.8,
		"antecipacao": 0.6, "territorio": 20.0},
	"rato_chefe": {"alcance": 2.1, "cd_ataque": 1.2, "poise": 45.0, "territorio": 40.0},
	"goblin": {"alcance": 1.8, "cd_ataque": 1.3, "visao_graus": 120.0},
	"orc": {"alcance": 2.3, "cd_ataque": 1.9, "antecipacao": 0.55, "poise": 40.0},
	"demi_humano": {"alcance": 1.9, "cd_ataque": 1.2},
	"cavaleiro_trevas": {"alcance": 2.2, "cd_ataque": 1.6, "antecipacao": 0.5, "poise": 60.0},
	"cavaleiro_vermelho": {"alcance": 2.4, "cd_ataque": 1.5, "poise": 90.0, "territorio": 45.0},
	"cavaleiro_caos": {"alcance": 2.8, "cd_ataque": 1.7, "poise": 150.0, "territorio": 50.0},
	"dragao_jovem": {"classe": "voador", "alcance": 3.4, "cd_ataque": 2.0,
		"antecipacao": 0.55, "poise": 200.0, "territorio": 60.0, "visao_graus": 150.0},
	"vharkul": {"classe": "voador", "alcance": 4.2, "cd_ataque": 2.2,
		"antecipacao": 0.6, "poise": 600.0, "territorio": 80.0, "visao_graus": 170.0},
}

const VARIANTES := {
	"rato_guerreiro": {"base": "rato", "cor": Color("b8b0a6"), "escala": 1.0, "hp": 30.0, "dano": 6.0, "xp": 12, "ouro": 5, "vel": 3.0, "aggro": 11.0, "chefe": false},
	"rato_arqueiro": {"base": "rato", "cor": Color("8f867c"), "escala": 1.0, "hp": 20.0, "dano": 8.0, "xp": 14, "ouro": 7, "vel": 3.4, "aggro": 13.0, "chefe": false},
	"rato_chefe": {"base": "rato", "cor": Color("c9463d"), "escala": 1.4, "hp": 120.0, "dano": 14.0, "xp": 60, "ouro": 40, "vel": 3.2, "aggro": 14.0, "chefe": true},
	"goblin": {"base": "goblin", "cor": Color("5f9e3e"), "escala": 0.9, "hp": 40.0, "dano": 8.0, "xp": 18, "ouro": 10, "vel": 3.6, "aggro": 12.0, "chefe": false},
		# O orc agora tem textura PRÓPRIA do Meshy. O recolor marrom escuro servia
	# quando ele era um goblin repintado; sobre a textura nova ele só suja. Cor
	# quase branca = deixa a arte gerada aparecer.
	"orc": {"base": "orc", "cor": Color("e8ddd0"), "escala": 1.12, "hp": 90.0, "dano": 16.0, "xp": 45, "ouro": 30, "vel": 2.8, "aggro": 12.0, "chefe": false},
	"demi_humano": {"base": "goblin", "cor": Color("c98d5a"), "escala": 1.1, "hp": 60.0, "dano": 12.0, "xp": 30, "ouro": 20, "vel": 3.3, "aggro": 12.0, "chefe": false},
	"cavaleiro_trevas": {"base": "cavaleiro", "cor": Color("2b2b33"), "escala": 1.2, "hp": 200.0, "dano": 22.0, "xp": 90, "ouro": 60, "vel": 3.0, "aggro": 13.0, "chefe": false},
	"cavaleiro_vermelho": {"base": "cavaleiro", "cor": Color("6e1414"), "escala": 1.3, "hp": 300.0, "dano": 30.0, "xp": 140, "ouro": 90, "vel": 3.0, "aggro": 13.0, "chefe": true},
	"cavaleiro_caos": {"base": "cavaleiro", "cor": Color("4a2a6e"), "escala": 1.6, "hp": 600.0, "dano": 45.0, "xp": 350, "ouro": 250, "vel": 3.2, "aggro": 15.0, "chefe": true},
	"dragao_jovem": {"base": "dragao_jovem", "cor": Color("3e7a5e"), "escala": 1.0, "hp": 500.0, "dano": 35.0, "xp": 300, "ouro": 200, "vel": 3.4, "aggro": 16.0, "chefe": true},
	"elfa_arqueira": {"base": "elfa", "cor": Color("cfe3c0"), "escala": 1.0, "hp": 55.0, "dano": 11.0, "xp": 26, "ouro": 16, "vel": 4.0, "aggro": 15.0, "chefe": false},
	"elfa_sombria": {"base": "elfa", "cor": Color("6a5a86"), "escala": 1.05, "hp": 110.0, "dano": 19.0, "xp": 55, "ouro": 38, "vel": 4.2, "aggro": 16.0, "chefe": false},
	"elfa_matriarca": {"base": "elfa", "cor": Color("c9a13a"), "escala": 1.15, "hp": 340.0, "dano": 30.0, "xp": 170, "ouro": 120, "vel": 4.0, "aggro": 17.0, "chefe": true},
	# Ordem do Pai, 2026-08-26: "faz variações elfas magas". Corpo próprio gerado
	# no Meshy e rigado no Mesh2Motion — não é recolor da arqueira.
	"elfa_maga": {"base": "elfa_maga", "cor": Color("9fb8e0"), "escala": 1.0, "hp": 95.0, "dano": 21.0, "xp": 48, "ouro": 34, "vel": 3.6, "aggro": 16.0, "chefe": false},
	"maga_fogo": {"base": "maga_fogo", "cor": Color("e2724a"), "escala": 1.05, "hp": 130.0, "dano": 26.0, "xp": 70, "ouro": 48, "vel": 3.5, "aggro": 17.0, "chefe": false},
	"vharkul": {"base": "dragao_anciao", "cor": Color("1e1e28"), "escala": 1.0, "hp": 3000.0, "dano": 60.0, "xp": 1500, "ouro": 1000, "vel": 3.0, "aggro": 20.0, "chefe": true},
}

func get_config(variante: String) -> Dictionary:
	var base: Dictionary = VARIANTES.get(variante, VARIANTES["rato_guerreiro"]).duplicate()
	for chave in PADRAO_IA:
		base[chave] = PADRAO_IA[chave]
	for chave in IA_POR_VARIANTE.get(variante, {}):
		base[chave] = IA_POR_VARIANTE[variante][chave]
	base["altura"] = float(ALTURA_POR_BASE.get(str(base.get("base", "")), 1.8))
	base["tem_rig"] = not BASES_SEM_RIG.has(str(base.get("base", "")))
	return base

## Variantes que já têm esqueleto — as únicas que o mundo sorteia.
func variantes_rigadas() -> Array:
	var lista: Array = []
	for nome in VARIANTES:
		if not BASES_SEM_RIG.has(str(VARIANTES[nome]["base"])):
			lista.append(nome)
	return lista

## Escolhe variante pela distância da vila (origem).
## Escolhe variante pela distância da vila (origem), pulando o que não tem rig.
func variante_por_distancia(d: float, rng: RandomNumberGenerator) -> String:
	var opcoes: Array = []
	if d < 80.0:
		opcoes = ["rato_guerreiro", "rato_guerreiro", "rato_arqueiro", "goblin"]
	elif d < 160.0:
		opcoes = ["goblin", "demi_humano", "rato_guerreiro", "orc"]
	else:
		opcoes = ["orc", "cavaleiro_trevas", "goblin", "cavaleiro_vermelho",
			"elfa_sombria"]
	var validas: Array = []
	for o in opcoes:
		if not BASES_SEM_RIG.has(str(VARIANTES[o]["base"])):
			validas.append(o)
	if validas.is_empty():
		validas = ["goblin"]
	return validas[rng.randi() % validas.size()]
