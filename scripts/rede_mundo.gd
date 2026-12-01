class_name RedeMundo
extends RefCounted
## Estradas, rios e assentamentos do mundo procedural (§19).
##
## Tudo aqui é **função pura de (x, z, seed)**. Nenhum estado, nenhuma ordem de
## geração: o chunk (3, -7) desenha a mesma estrada quer o jogador chegue nele
## pelo norte, pelo sul, ou depois de fechar o jogo e voltar. Foi essa a razão de
## não guardar as linhas num array — array precisa ser construído numa ordem, e
## chunk carrega fora de ordem por natureza.
##
## §19 pede também "pontos de interesse com regras de distância". A regra é
## geométrica, não sorteada: assentamento só existe em chunk de uma **treliça**
## de passo `PASSO_ASSENTAMENTO`, com deslocamento determinístico dentro da
## célula. Assim a distância mínima entre dois é garantida por construção, e não
## por tentativa e erro no sorteio.

const PASSO_ASSENTAMENTO := 8     ## em chunks
const MIN_CHUNKS_DA_VILA := 2     ## nada de vizinho colado na vila inicial
const LARGURA_ESTRADA := 3.2      ## metros, meia-largura da faixa
const LARGURA_RIO := 4.5
const MEANDRO_AMPLITUDE := 26.0
const MEANDRO_PERIODO := 190.0
const RIOS := 3
const RAIO_LIVRE_VILA := 90.0   ## a clareira inicial não é pavimentada

# ------------------------------------------------------------ assentamentos

## Este chunk é âncora de assentamento? Determinístico e sem sorteio de posição.
static func tem_assentamento(c: Vector2i, seed_mundo: int) -> bool:
	if c == Vector2i.ZERO:
		return false
	if absi(c.x) + absi(c.y) < MIN_CHUNKS_DA_VILA:
		return false
	if c.x % PASSO_ASSENTAMENTO != 0 or c.y % PASSO_ASSENTAMENTO != 0:
		return false
	# Nem toda célula da treliça vira cidade: ~60 % viram, o resto fica ruína.
	return _hash01(c.x, c.y, seed_mundo, 17) < 0.6

## Ruína ocupa a célula da treliça que não virou assentamento — assim ruína e
## cidade nunca disputam o mesmo lugar.
static func tem_ruina(c: Vector2i, seed_mundo: int) -> bool:
	if c == Vector2i.ZERO:
		return false
	if c.x % PASSO_ASSENTAMENTO != 0 or c.y % PASSO_ASSENTAMENTO != 0:
		return false
	if absi(c.x) + absi(c.y) < MIN_CHUNKS_DA_VILA:
		return false
	return not tem_assentamento(c, seed_mundo)

## Centro do assentamento em coordenadas do mundo. O deslocamento dentro da
## célula é determinístico para o lugar não "andar" entre carregamentos.
static func centro_assentamento(c: Vector2i, tamanho: float, seed_mundo: int) -> Vector3:
	var base := Vector3(c.x * tamanho, 0.0, c.y * tamanho)
	var dx := (_hash01(c.x, c.y, seed_mundo, 31) - 0.5) * tamanho * 0.4
	var dz := (_hash01(c.x, c.y, seed_mundo, 37) - 0.5) * tamanho * 0.4
	return base + Vector3(dx, 0.0, dz)

## Nome estável do lugar, para o registro de exploração e para o mapa.
static func nome_assentamento(c: Vector2i, seed_mundo: int) -> String:
	const PRE := ["Pedra", "Corvo", "Fonte", "Alto", "Vale", "Cinza", "Ponte"]
	const SUF := ["forte", "vento", "clara", "negra", "velha", "funda"]
	var a := int(_hash01(c.x, c.y, seed_mundo, 53) * PRE.size()) % PRE.size()
	var b := int(_hash01(c.x, c.y, seed_mundo, 59) * SUF.size()) % SUF.size()
	return "%s%s" % [PRE[a], SUF[b]]

# ------------------------------------------------------------------ rios

## Distância até a linha de água mais próxima, em metros. Grande = longe.
##
## O rio é um meandro (seno com fase própria) girado por um ângulo fixo. Girar
## em vez de sortear ponto a ponto é o que mantém a linha CONTÍNUA entre chunks
## — foi por isso que a primeira ideia, ruído por chunk, não serve: dava rio
## picado na emenda.
static func dist_rio(x: float, z: float, seed_mundo: int) -> float:
	var melhor := 1e9
	for i in RIOS:
		var ang: float = _hash01(i, 0, seed_mundo, 71) * PI
		var desloc: float = (_hash01(i, 1, seed_mundo, 73) - 0.5) * 900.0
		var fase: float = _hash01(i, 2, seed_mundo, 79) * TAU
		var co := cos(ang)
		var si := sin(ang)
		# eixo local do rio
		var u := x * co + z * si
		var v := -x * si + z * co
		var centro := desloc + sin(u / MEANDRO_PERIODO * TAU + fase) * MEANDRO_AMPLITUDE
		melhor = minf(melhor, absf(v - centro))
	return melhor

static func em_rio(x: float, z: float, seed_mundo: int) -> bool:
	return dist_rio(x, z, seed_mundo) < LARGURA_RIO

# --------------------------------------------------------------- estradas

## Distância até a estrada mais próxima. As estradas ligam a vila (origem) aos
## assentamentos vizinhos; para um ponto qualquer, só os assentamentos da
## vizinhança precisam ser olhados.
static func dist_estrada(x: float, z: float, tamanho: float, seed_mundo: int) -> float:
	var p := Vector2(x, z)
	# ⚠️ DEFEITO MEDIDO em 2026-08-26, e ele custou caro: a versão anterior tinha
	# este teste DENTRO do `while`, com um `continue`. Em GDScript o `continue`
	# de um `while` **pula o incremento do contador** — laço infinito. O caso
	# `rede_do_mundo` parava para sempre no passo 6 e a floresta não gerava.
	#
	# Pior: eu declarei essa correção como feita antes de conferir o arquivo. O
	# `continue` continuava no disco; o que tinha melhorado era só a rede estar
	# desligada. Confira o efeito, não a mensagem de sucesso.
	#
	# A checagem não depende de âncora nenhuma, então vive aqui fora.
	if p.length() < RAIO_LIVRE_VILA:
		return 1e9
	var cx := int(round(x / tamanho))
	var cz := int(round(z / tamanho))
	var melhor := 1e9
	# O raio de âncoras é o mínimo que ainda fecha o caminho entre vizinhos.
	# Com raio grande, TODA estrada do mapa passava perto da origem e a região
	# inicial virava uma estrela de asfalto
	# (`tests/provas/floresta/floresta_alto.png`).
	var r := PASSO_ASSENTAMENTO
	# `for` com passo explícito: não há contador para esquecer de incrementar.
	for ax in range(int(floor(float(cx - r) / PASSO_ASSENTAMENTO)) * PASSO_ASSENTAMENTO,
			cx + r + 1, PASSO_ASSENTAMENTO):
		for az in range(int(floor(float(cz - r) / PASSO_ASSENTAMENTO)) * PASSO_ASSENTAMENTO,
				cz + r + 1, PASSO_ASSENTAMENTO):
			var c := Vector2i(ax, az)
			if not tem_assentamento(c, seed_mundo):
				continue
			var alvo := centro_assentamento(c, tamanho, seed_mundo)
			melhor = minf(melhor,
				_dist_segmento(p, Vector2.ZERO, Vector2(alvo.x, alvo.z)))
	return melhor

static func em_estrada(x: float, z: float, tamanho: float, seed_mundo: int) -> bool:
	return dist_estrada(x, z, tamanho, seed_mundo) < LARGURA_ESTRADA

## Onde a estrada cruza o rio tem de haver ponte — senão o mundo tem caminho
## que não se atravessa, que é pior que não ter caminho.
static func precisa_ponte(x: float, z: float, tamanho: float, seed_mundo: int) -> bool:
	return em_estrada(x, z, tamanho, seed_mundo) \
		and dist_rio(x, z, seed_mundo) < LARGURA_RIO + 2.0

## Um ponto livre para nascer/spawnar: fora da água e fora da faixa da estrada.
static func lugar_bom(x: float, z: float, tamanho: float, seed_mundo: int) -> bool:
	return not em_rio(x, z, seed_mundo) \
		and dist_estrada(x, z, tamanho, seed_mundo) > LARGURA_ESTRADA + 1.0

# ----------------------------------------------------------------- apoio

static func _dist_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var l2 := ab.length_squared()
	if l2 < 1e-6:
		return p.distance_to(a)
	var t: float = clampf((p - a).dot(ab) / l2, 0.0, 1.0)
	return p.distance_to(a + ab * t)

## Hash determinístico em [0,1). Sem `randf()`: sorteio global depende da ordem
## das chamadas, e chunk carrega fora de ordem.
static func _hash01(a: int, b: int, seed_mundo: int, sal: int) -> float:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (seed_mundo * 83492791) ^ (sal * 2654435761)
	h = h & 0x7fffffff
	h = (h ^ (h >> 13)) * 1274126177
	h = h & 0x7fffffff
	return float(h % 1000003) / 1000003.0
