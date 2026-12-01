# TRAP DO HERÓI — BÍBLIA NARRATIVA V4
**Estado:** proposta de lore e design narrativo em evolução, não conteúdo já implementado no Godot. **Data:** 2026-12-01.
**Fonte:** V3, feedback do criador e inventário parcial do repositório. Em caso de conflito, esta V4 prevalece para planejamento; V3 permanece como histórico.

## 0. Decisões confirmadas versus propostas criativas

**Estabelecido pelo criador:**
1. Estética anime e jogabilidade RPG de ação em terceira pessoa.
2. Rubro é acolhido em Vila Carvalho; só recebe fama depois de lutas, missões e chefe local.
3. O cavaleiro aparece depois disso; luta lado a lado com Rubro, convida para uma missão e é aliado TEMPORÁRIO. Rubro visita o reino pela primeira vez nessa viagem.
4. Princesa raptada, lenda de um herói, Rei Demônio com infiltrados em diferentes lugares.
5. O jogo é **expansivo**: os nove personagens são **a primeira leva**, NÃO um limite vitalício de companheiros. Planejar expansões de regiões e elenco.
6. Três combatentes em campo, no máximo: Rubro + 2 aliados; alternar controle diretamente entre os três com combos de ação, não apenas mandar IA atacar.
7. Cada personagem possui história de apresentação completa, rivais, inimigos, boss e relações com a trama geral. Recrutamento após saga, nunca gratuito. Priorizar cadência de dois homens para uma mulher quando possível; preservar identidade dos nove primeiros.
8. Faelynn, **elfa ferreira de pele parda e cabelos brancos**, trabalha na forja vermelha com ferraduras e armas; apreciada pelo criador.
9. Rokk, homem-rato musculoso pugilista: arena dominada por um manipulador que estimula ódio entre os povos; dono é infiltrado do Rei Demônio e revela forma demoníaca.
10. Arena: Rubro e Faelynn **enfrentam Gorô** em duelo não letal forjado pelo dono. Desfazem a manipulação ao descobrir a verdade; o trio ativo continua com limite de três (Rubro + dois).
11. Banru, homem-macaco do nunchaku, tem rival mal-intencionado com história pessoal.
12. Braska: NÃO é ogra, NÃO usa martelo. É **demônia de asas brancas**, ex-integrante do círculo do Rei Demônio, poderosa maga ARCANA de alto nível. Protege pessoas e demônios. O demônio antagonista de sua saga faz caretas, provoca e a trata como traidora; admiração dela por força pode gerar provocação ou interesse sutil, não determina romance obrigatório.
13. Mira na V3 não convenceu: REESCREVER sua motivação ou substituí-la após avaliação, sem deixar seu arco genérico.
14. Gorô, sapo corpulento, espadachim mudo: história inicial mais simples; profundidade, memórias e revelações em encontros posteriores.
15. O mundo deve ter civilizações e redes de influência, não seis biomas desconectados.

**Propostas não confirmadas:** nomes novos (Kael, Gorô, Faelynn, Rokk, Banru, Braska, Mira, Flora, Rûm, Serena, Aldren, Solária), nomes de antagonistas, geografia política, natureza real da profecia, origem do Rubro, desfecho. São rascunhos criativos reversíveis.

## 1. Promessa narrativa e identidade
**Logline:** Um forasteiro acolhido numa vila cresce até se tornar símbolo de esperança, é levado por um cavaleiro à capital e acaba perseguindo o rastro de uma princesa raptada; ao conquistar aliados de povos rivais, descobre uma rede demoníaca que manipulou a própria profecia do herói.

Tom: JRPG com estética anime, emoção, rivalidade, humor de grupo, batalhas coreografadas, revelações graduais e drama político. Combate dinâmico; história nem rasa nem discursiva. Aventuras locais têm resolução própria e deixam peça útil do quebra-cabeça central. Moradores, soldados e rivais comentam eventos. Não transformar todas as raças não humanas em maldade genérica.

**Tema:** coragem ganha legitimidade pelos atos; confiança não se obtém derrotando alguém apenas; manipulação pode ocorrer pela fama, medo, memória e preconceito. A 'trap' está na tentativa de usar o herói e seus feitos como chave de um plano maior.

## 2. Mundo aberto de Eldur, com possibilidade de expansão
Eldur não será 'um mapa infinito procedural' sem lugares memoráveis: haverá **rede de cidades, rotas, fronteiras, povoados, guildas, santuários, reinos e pontos de encontro autorais**, conectados por áreas exploráveis proceduralmente. História, bosses, entradas de masmorra e reinos mantêm coordenadas e estados persistentes.

**Núcleo inicial:**
- **Carvalho:** abrigo do Rubro. Cinco cristais evitam grandes incursões; habitantes têm rotinas, festas, despesas e memórias de seus feitos. A vila muda ao longo dos atos.
- **Floresta de Eldur:** homens-rato saqueadores, raízes antigas, trilhas, postos da guarda. Um acampamento aparentemente local já contém símbolos da rede infiltrada.
- **Estrada do Rei:** caravanas desaparecidas, entrepostos, impostos, mercenários, patrulhas e estalagens; revela desigualdades e contradições políticas.
- **Solária / Alvacoroa (nomes provisórios):** capital humana, guilda, castelo, festival, arena, mercado de múltiplos povos, arquivo real e facções. Princesa Serena e rei Aldren (nomes provisórios).
- **Cinturão das Forjas:** território de Faelynn. A produção de ferraduras, ferramentas, armas e armaduras serve a diversas raças; suborno e sabotagem alimentam guerras.
- **Distrito da Arena:** faz parte da capital ou cidade próxima; fachada de entretenimento para falsificar conflitos e recrutar combatentes coagidos.
- **Serra Partida:** fortalezas anãs, ruínas e forjas rúnicas; origem de parte dos selos.
- **Planície de Vento:** caravanas, monastérios de luta e santuários do nunchaku.
- **Charco Corrompido:** sinais de alteração mágica, grupos expulsos, povos vegetais, pontes secretas.
- **Ruínas de Pedra Alta:** registros do reino antigo, a ordem do Marechal e o golem Rûm.
- **Covil de Vharkul:** dragão ancestral guardião de uma memória traumática, não necessariamente Rei Demônio.
- **Fronteira da Corte do Abismo:** demoníacos, cidades de refugiados, conflitos internos e acesso ao Reino Demônio.
- **Reino Demônio:** política própria, cidadelas, fortalezas e facções contraditórias; não é uma zona composta apenas de monstros sem pensamento.

**Expansões:** novos continentes, cidades, desertos, mares, montanhas, raças, ordens e companheiros. Começar com **9 companheiros da primeira leva**, mas IDs e banco de dados sem limite fixo de 9. Cada expansão acrescenta sagas autônomas ligadas à história maior, com mapa, elenco, boss, trilha, conflitos e reações. A party ativa permanece com 3 em qualquer expansão, salvo alteração expressa futura do criador.

## 3. Estrutura da conspiração — uma cadeia de consequências
Não multiplicar 'demônio que controla tudo' sem causalidade. A Corte do Abismo possui uma rede organizada de infiltrados denominada provisoriamente **A Teia da Coroa Partida**.

**Níveis:**
- **Rei Demônio:** quer quebrar um selo antigo e usa a profecia como instrumento de guerra psicológica. Sua motivação precisa ser aprofundada; hipótese: busca liberar a capital demoníaca aprisionada, mesmo à custa de milhares.
- **Marechal das Trevas:** executor militar, destrói arquivos e protege rotas dos artefatos. Aparece em derrotas e vitórias, aprende com a equipe.
- **O Confessor de Tinta:** agente de manipulação de documentos, juramentos e informações da corte. Relaciona-se ao arco refeito de Mira.
- **Diretor da Arena (Varnek, provisório):** infiltrado que incita hostilidade entre homens-rato e humanos, faz lutadores combaterem uns aos outros e contrabandeia equipamentos. Na luta final revela forma demoníaca.
- **Mestre da Gargalhada (Grimal, provisório):** demônio que atormenta Braska, faz caretas e ridiculariza sua compaixão por humanos e demônios perseguidos; chefia uma força de captura e propaganda.
- **Discípulo da Garra Negra (Kazan, provisório):** rival de Banru, usa técnicas de nunchaku proibidas em troca de poder demoníaco; não é apenas 'Banru maligno', tem ambição e história.
- **Comissário da Forja (Odrik, provisório):** financia ataques e armas defeituosas para culpar povos rivais; fornece ferragens ao Diretor da Arena.
- **Senhor das Correntes de Raiz (Morcélio, provisório):** contamina santuários vegetais e apaga rotas da floresta; sua magia afeta Flora e marcas nos cristais.
- **Comandantes locais:** capitães humanos corruptos, bandos de homens-rato coagidos, guardas reais enganados, patrulhas demoníacas, feras de cristal e cultistas.

**Cadeia de provas:** saqueadores de Carvalho portam ferraduras e lâminas com marca de lote falsificada -> Faelynn reconhece o selo da fundição adulterada -> registros de encomenda levam ao Diretor da Arena -> após transformação demoníaca ele deixa carta codificada da Teia -> carta corresponde a lacuna dos manuscritos da princesa -> Confessor de Tinta revela rota de contrabando para Ruínas de Pedra Alta -> runas do golem e cristais mostram o selo antigo -> Braska revela guerra civil demoníaca e caminho para a fronteira -> flora corrompida indica localização do núcleo do ritual -> Marechal e Vharkul esclarecem ameaça -> Rei Demônio revela a armadilha.

Assim cada saga avança **o problema pessoal** e **um elo verificável da trama central**. Pistas não podem vir do nada: ao menos duas formas de obtê-las (dialogar, recuperar item, investigar boss).

## 4. Arcos da história principal

### PRÓLOGO — O Rubro é acolhido
**Gancho:** garoto ferido sem linhagem conhecida chega a Carvalho e recebe abrigo, comida e tarefa. Sua origem é simples por enquanto. Acompanhamos sua vida de aldeia com moradores, ferreiro, guarda e crianças.
**Escalada:** homens-rato saqueadores roubam comida, estragam cercas e atacam viajantes. Há sinais de que os bandos estão recebendo ordens e equipamento estranho.
**Inimigos:** rato saqueador, rato arqueiro, rato guerreiro, goblins oportunistas, cães/feras de mato (novos se houver assets).
**Subchefe:** sentinela da paliçada roubada; **Chefe de ato:** Rato-Capitão das Estacas, mutado pelos cristais.
**Progresso:** O Rubro derrota o chefe, recebe seu apelido e confiança. Ganha casa ou acesso ao abrigo. Respeito da vila sobe sem fama nacional.
**Pista:** fivela/ferradura feita numa forja distante com selo invertido. Guardar item de investigação.

### ATO I — A aliança com o cavaleiro
Kael chega, duvida do herói e exige provas. Pode haver duelo de avaliação. Um ataque contra testemunhas interrompe a missão; Rubro e Kael **lutam JUNTOS**, incluindo sua primeira técnica combinada.
**Inimigos:** mercenários da estrada, batedores montados, cavaleiros desertores, feras de cristal.
**Chefe:** Cavaleiro Sem Estandarte, capitão contratado para silenciar a testemunha; deixa mensagem da Teia.
**Consequência:** Kael convida Rubro a escoltar provas e investigar caravana; entra como **convidado temporário** (ocupa slot, não passa ao catálogo permanente).
**Primeira viagem:** estrada, estalagem, ponte, fronteira, entrada cinematográfica na capital. Kael retorna ao quartel depois da missão. O Rubro vê um reino, guilda, mercado e castelo pela primeira vez.

### ATO II — A coroa perde a estrela
Rubro conhece rei Aldren e princesa Serena, que investiga manuscritos incompletos. A cerimônia da lenda é atacada por agentes disfarçados de guardas. **A princesa é raptada**; corredores trancados e falsos sinais deixam dúvida sobre infiltração.
**Inimigos:** guardas corrompidos, sombras com brasões falsos, assassinos mascarados, bestas conjuradas.
**Chefe da fuga:** Espectro do Brasão Vazio, que rouba a rota dos arquivos e protege os sequestradores.
**Consequência:** a corte aponta um culpado conveniente; Rubro escolhe seguir pistas, não é premiado com título de escolhido. Kael deve obedecer à guarda. Encontro com **Gorô**, o espadachim mudo, que protege viajantes e se recusa a lutar por apostas. Rubro também conhece a existência das forjas de **Faelynn**.

### ATO III — Sagas interligadas e o preço da guerra
**Ordem editorial de primeiras apresentações:** Kael (M), Gorô (M), Faelynn (F), Rokk (M), Mira a reescrever (F), Rûm de apresentação masculina (M), Braska (F), Banru (M), Flora (F). **A ordem de conclusão e recrutamento pode ser diferente.** Intercalar outras raças e homens/mulheres entre arcos sem enfileirar personagens só para cumprir padrão.

**Nó narrativo da Arena (importante):**
1. Gorô surge cedo como adversário reservado e NÃO é recrutado.
2. Faelynn completa seu arco de forja e torna-se recrutável.
3. Rubro e Faelynn chegam à Arena seguindo o lote de ferraduras e armas fraudulentas. Podem entrar como dupla; se terceiro slot estiver livre, não é necessário preenchê-lo.
4. O Diretor da Arena, manipulador e agente demoníaco, força um confronto **Rubro + Faelynn CONTRA Gorô**, apresentando-o falsamente como criminoso. Combate **não letal**, com mecânicas de defesa do espadachim silencioso e interrupção quando surgem provas.
5. Rokk, homem-rato musculoso e pugilista, confronta o grupo na arena, inicialmente acreditando que Rubro age para o Diretor. Sua luta é pessoal, não uma horda.
6. Descobrem que o Diretor financia bandos, altera os resultados, incita ódio entre povos, coage Gorô com reféns e usa Rokk para atrair revoltas.
7. **Chefe:** Varnek rasga a aparência humana, transforma-se em demônio com quatro braços e correntes de contrato; usa arena e espectadores como perigo da fase 2. Antes disso, sua máscara e ordens deixam pistas.
8. Resolução: libertação de lutadores, proteção do público, Gorô e Rokk participam da virada; só depois de fechadas as respectivas sagas podem tornar-se aliados permanentes.
9. A carta de Varnek leva à Teia da Coroa Partida e liga a arena ao rapto.

**Reino expande:** regiões possuem histórias políticas próprias; nem todos os inimigos trabalham para o Rei Demônio. Bandidos comuns, ressentimentos reais e disputas territoriais também existem.

### ATO IV — Guerra dos selos e lealdades
O Marechal ataca regiões conectadas aos cristais. Rum e Flora identificam inscrições/raízes ligadas ao selo; Mira (revisada) consegue provar adulteração da profecia. Braska revela que parte dos demônios também é escravizada pela Corte do Abismo. A princesa deixa pistas e eventualmente lidera uma fuga ou protege documentos.
**Kael:** recebe ordem de prender Rubro, confronta o amigo em duelo dramático e decide por consciência própria. Sua saga termina; pode virar **companheiro definitivo** (faz parte dos nove iniciais).
**Vharkul:** dragão ancestral conectado ao selo, chefão de história com relação clara à guerra antiga, não cópia do Rei Demônio. Derrotá-lo é uma grande etapa, não 'último inimigo' sem diálogo.
**Chefes de ato:** Marechal das Trevas em combate com três fases; Dragão Ancião Vharkul em arena própria, com prova narrativa.

### ATO V — A armadilha do herói
A Corte do Abismo revela a instrumentalização da lenda. A profecia disseminada pode ter sido manipulada para levar um guerreiro a reunir artefatos e quebrar o selo.
**Princesa:** não apenas resgate como prêmio: investiga, sobrevive, deixa pistas, interfere no ritual, toma decisões na resolução.
**Inimigos:** elite demoníaca, cavaleiros da Teia, construtos de selo, acólitos de maldições, dragões menores e facções que ainda se opõem ao Rei Demônio.
**Chefes:** guardiões do Trono dos Selos; general da Corte; Rei Demônio com fases e mudança do cenário. Final pode apresentar escolhas sobre selar/libertar/negociar o destino dos civis demoníacos.
**Equipe:** Rubro + dois controláveis em campo; outros recrutados **participam de cenas/missões paralelas**, não surgem como membros extras durante o combate do trio.
**Fecho:** o rei pode agradecer, mas a vitória pertence aos povos. Carvalho recebe Rubro de volta. Epílogos de companheiros refletem suas sagas; a aventura do mundo não termina, preparando expansões.

## 5. Fichas de sagas e antagonistas pessoais — nove companheiros iniciais

### KAEL — O cavaleiro entre a coroa e a consciência
**Identidade:** humano, cavaleiro da guarda; guarda/aparo/espada. Conhece regras, suspeita das autoridades? Inicialmente acredita nelas.
**Conflito:** a ordem de capturar Rubro em Pedra Alta contradiz testemunhos que os dois compartilharam.
**Inimigos da saga:** desertores, capitães corruptos, cavaleiros de armadura falsa, sentinelas com brasão roubado.
**Rival:** **Capitão Derval**, antigo mentor de Kael, racionaliza atrocidades como dever.
**Boss pessoal:** Derval, duelista de escudo e espada, arena do quartel destruído; fase 2 rompe a defesa e revela pacto com a Teia.
**Conexão:** Derval liderou a guarda que deixou o rapto acontecer e enviou ordens contra Rubro.
**Recrutamento:** convidado na estrada, sai após a capital, só entra para o elenco permanente após escolher a própria consciência no Ato IV.
**Habilidade de campo:** proteger personagem em travessias e abrir postos com credenciais, com consequências de reputação.
**Cena de convivência:** Kael tenta ensinar disciplina a Rubro; aceita que coragem não depende de insígnias.

### GORÔ — O espadachim que não precisa de palavras
**Identidade:** homem-sapo corpulento, espadachim mudo; comunica-se com gestos, sinais, caderno, expressões. **Introdução leve:** guarda viajantes, gosta de comida de estalagem, postura quieta; mistério aprofundado depois.
**Conflito inicial:** mal interpretado em posto de estrada; leva pessoas feridas à segurança. Sua espada demonstra técnica superior à sua fama.
**Inimigos:** caçadores de pântano, salteadores, guardas da arena, duelistas contratados.
**Rival:** **Cortador das Cem Palavras**, espadachim charlatão que se aproveita do silêncio de Gorô para acusá-lo publicamente.
**Boss de apresentação:** **Gorô em duelo não letal contra Rubro e Faelynn**, manipulado pela arena e em condição coercitiva. Não reescrever luta como execução.
**Boss pessoal tardio:** Cortador, duelista de fintas e interrupção de bloqueio.
**Conexão:** documentos que Gorô carrega identificam transporte de prisioneiros da arena ao ritual da Teia. Ele sabe ler símbolos antigos que o protagonista ainda não entende.
**Recrutamento:** libertação de reféns, desmascaramento do Diretor, reparação de injustiça. Antes disso, visitante/rival, não companheiro.
**Habilidade:** contragolpe e travessia aquática ou leitura silenciosa de marcas em caminhos.
**Arco posterior:** recuperar o significado de uma antiga espada e da pessoa que o ensinou; não precisa ter origem trágica já no começo.

### FAELYNN — A forja das brasas vermelhas
**Identidade visual prioritária:** **elfa de pele parda, cabelos brancos**, ferreira. Avental resistente, luvas de trabalho, fuligem real, cabelo branco preso para segurança; brilho vermelho da fornalha refletindo no metal. Sequência de apresentação forjando **ferraduras**, arames, armas e dobradiças. Não alterar seu tom de pele ou transformá-la em elfa caucasiana genérica.
**Personalidade:** confiante, de humor seco, orgulhosa de seu ofício; inteligente sobre metalurgia, preços e política de abastecimento.
**Conflito:** marcas de sua oficina aparecem em armas usadas por saqueadores. Sua clientela acredita que ela lucra com massacres e a oficina perde encomendas.
**Inimigos:** sabotadores de fundição, autômatos com engrenagens, mercenários armados por contrabandistas, capangas da guilda.
**Rival:** **Odrik, Comissário da Forja**, ex-parceiro de negócios, falsifica sua marca e desvia metais raros.
**Boss:** **Colosso de Escória**, autômato de metal quente que Odrik libera na fundição; na fase 2 passa a lançar aço incandescente e derruba passarelas. Odrik foge rumo à Arena e retorna mais tarde.
**Conexão:** Faelynn descobre remessas secretas para a Arena, insígnias dos cavaleiros e uma coroa de ferro usada para prender magia. A ferradura falsificada de Carvalho é um detalhe visual que fecha o primeiro grande mistério.
**Recrutamento:** Rubro ajuda a provar a fraude, salva trabalhadores e defende a forja. Ela decide entrar no grupo para seguir o rastro do aço, não por gratidão cega.
**Estilo:** arma principal martelo de forja, armadura leve/escudo de brasa, quebra armadura; forja e análise de peças no campo.
**Cenas:** faz ferraduras para a caravana, discutindo com Kael sobre equipamentos caros; perto de Rûm se torna curiosa sobre a 'ferramenta viva'.
**Duelo futuro:** pode enfrentar Rubro num torneio de forja-combate, mas não obrigar.

### ROKK — Os punhos que recusam a coleira
**Identidade:** homem-rato muito musculoso, boxeador sem armas; carrega cicatrizes de luta e respeito por sua comunidade.
**Conflito:** humanidade culpa homens-rato por ataques; parte dos homens-rato acredita que humanos devem ser atacados preventivamente. O Diretor da Arena alimenta os dois lados e lucra com apostas e armas.
**Inimigos:** pugilistas dopados, ratos-coagidos, gladiadores humanos, capatazes da arena, bestas soltas no ringue.
**Rival:** **Mastim de Ferro**, campeão humano da arena que despreza Rokk, mas também é vítima da manipulação do diretor.
**Boss em dois degraus:** duelo Rokk vs Rubro, seguido da **forma demoníaca de Varnek**, que assume o comando de correntes contratuais. Em fases: fachada humana de manipulador; transformação; tentativa de sacrificar espectadores.
**Conexão:** Varnek é infiltrado direto da Teia do Rei Demônio; usou a arena para gerar conflitos entre espécies e marcar lutadores com runas que alimentam o selo. Sua queda prova que os ataques em Carvalho foram manipulados e não representam o povo-rato.
**Recrutamento:** Rokk luta ao lado do grupo, testemunha a verdade e decide ser a força que impede nova exploração do próprio povo.
**Combate:** punhos, agarrões, quebra de postura, mobilidade curta e resistência.
**Cena:** Rokk e Banru disputam um duelo amistoso; Gorô intervém com um gesto seco para evitar confusão.

### MIRA — Personagem em revisão profunda: a falsificadora da profecia
**A direção antiga (feiticeira acusada injustamente) fica DESCARTADA como arco principal** por ser pouco conectado.
**Identidade provisória:** humana, bruxa de tinta, runas e ilusões; eventualmente pode receber OUTRO NOME após aprovação. Não competir com Braska em magia arcana bruta.
**Conflito próprio:** trabalhou nos arquivos reais e **copiou/alterou versos da profecia por coação**: o Confessor de Tinta deteve sua família ou alguém importante. Sua culpa é real; não absolver automaticamente.
**Inimigos:** sentenças vivas de pergaminho, inquisidores mascarados, sombras de memória, escribas enfeitiçados.
**Rival:** **Confessor de Tinta**, demônio infiltrado como conselheiro da corte. Pode transformar leis em correntes e criar 'falsos testemunhos' mágicos.
**Boss:** o Confessor no Arquivo Proibido, fase 1 de illusions e runas; fase 2 restaura arquivos proibidos como tentáculos de tinta; fase 3 revela selos do sequestro.
**Conexão:** Mira possui acesso ao original da profecia, conheceu a princesa e entende por que o rapto ocorreu; sua informação desbloqueia Pedra Alta e revela o plano central. Sem sua ajuda, existe uma outra trilha de provas para não travar a campanha.
**Recrutamento:** confessa o que fez, aceita reparar o dano e participa de resgate/recuperação dos manuscritos. Rubro pode desconfiar e ainda assim trabalhar com ela.
**Combate:** ilusões, decoys, selos, armadilhas, ruptura de buffs; não "maga de fogo genérica".
**Status:** **nome, personalidade e saga sob avaliação criativa**, NÃO forçar como história aprovada.

### RÛM — O guardião que aprendeu a escolher
**Identidade:** golem de pedra e inscrições, voz lenta ou sons rúnicos. Representação masculina de apresentação, sem sexo biológico definido.
**Conflito:** estava programado para proteger um altar mesmo quando suas ordens causavam sofrimento. Ele guarda a memória de seu criador e a prova da guerra dos selos.
**Inimigos:** construtos defeituosos, sentinelas rúnicas, guardiões de pedra, feras cristalizadas, exploradores saqueadores.
**Rival:** **Sentinela Zero**, protótipo implacável que considera Rûm defeituoso por questionar ordens.
**Boss:** Sentinela Zero, arena com plataformas, pesos, feixes de energia e runas destrutíveis. Fase final assume controle parcial de outros autômatos.
**Conexão:** placas de memória mostram como os cristais foram fabricados e contradizem a doutrina da corte. Faelynn interpreta as ferramentas e os metais envolvidos.
**Recrutamento:** restaurar sua memória, liberar o protocolo de obediência e permitir que escolha ajudar.
**Combate:** resistência, defesa de aliados, choque de chão, mover pilares e ativar mecanismos.
**Cenas:** Gorô compreende seu silêncio; Faelynn o chama de 'obra de mestre' e ele pergunta se é obra ou pessoa.

### BRASKA — A demônia das asas brancas (reformulação obrigatória)
**Identidade:** mulher demônio, **ASAS BRANCAS**, maga **ARCANA EXTREMAMENTE PODEROSA**, ex-membro da corte do Rei Demônio; nunca ogra de martelo. O visual deverá contrastar asas brancas, roupas sóbrias e runas arcanas. Sua força atual será contida por selo, ferimento ou escolha dramática, evitando destruir a progressão de combate; o desbloqueio do poder alto exige saga e custo narrativo.
**Conflito:** serviu o Rei Demônio, acreditando que ele protegia seu povo. Descobriu uma operação contra civis humanos e **demônios dissidentes** e quebrou ordens para salvá-los. Hoje é chamada traidora tanto por soldados da Corte quanto por humanos desconfiados.
**Local:** refúgio de fronteira com crianças, feridos e pequenas comunidades dos dois povos. Braska age como defesa oculta.
**Inimigos:** inquisidores demoníacos, caçadores de traidores, magos de selo que aprisionam asas, fanáticos humanos, bestas invocadas.
**Rival / boss:** **Grimal, o Demônio das Mil Caretas**, comandante cruel que faz caretas exageradas, provoca Braska como 'praga para os demônios' e usa máscaras demoníacas para humilhar civis. Personalidade cômico-grotesca por fora, cruel e perigosa nas ações.
**Fases:** (1) máscaras e ilusões das pessoas que ela salvou; (2) grotesca transformação com múltiplos rostos; (3) prisão arcana capaz de arrancar suas asas se o grupo não quebrar os selos.
**Conexão:** Braska conhece rotas internas da Corte do Abismo e oficiais envolvidos no sequestro da princesa; guarda informação que ajuda o jogador a separar civis demoníacos do exército do rei.
**Recrutamento:** enfrentar Grimal, salvar civis humanos e demoníacos, e demostrar força **com responsabilidade**. Ela pode admirar o protagonista por ele enfrentar adversários mais fortes, com provocações ou atração sutil opcional; não virar personagem que existe para flertar.
**Combate:** magia arcana de nível alto, teleporte curto, lâminas mágicas, escudo, conjurações de gravidade; asas entram em animações de esquiva e ultimate. Balancear por foco, recursos e selos, não fingir que ela é fraca.
**Cenas:** responde duramente a preconceitos dos humanos e expõe brutalidade dos soldados do Rei Demônio. Kael aprende a rever a lógica 'demônio = inimigo'.

### BANRU — O mestre do nunchaku e o discípulo traidor
**Identidade:** homem-macaco carismático, saltos e nunchaku; disciplina por trás do humor.
**Conflito:** rival de treinamento rompeu os princípios do monastério e aceitou técnicas proibidas da Teia para ser invencível. A comunidade culpa Banru pelo que o rival se tornou.
**Inimigos:** discípulos corrompidos, bandidos acrobatas, ladrões de relíquias, sombras de treino que copiam movimentos.
**Rival central:** **Kazan da Garra Negra**, também homem-macaco ou espécie similar, artista marcial de nunchaku com correntes demoníacas. A relação é pessoal: eram colegas e amigos; Kazan invejava o reconhecimento do mestre e aceita sacrificar aldeões para vencer.
**Boss:** 1º duelo de Banru vs Rubro (prova); 2º luta Kazan na ponte do monastério; 3º revanche opcional no reino demoníaco. Inimigo muda golpes após observar o jogador.
**Conexão:** Kazan recebeu rituais do mesmo patrocinador da Arena e roubou um selo de vento usado para abrir rotas do exército.
**Recrutamento:** Rubro ajuda Banru a salvar discípulos, recuperar a técnica verdadeira e impedir uma vingança cega.
**Combate:** acrobacias, nunchaku, desarme, combinações com Rokk.

### FLORA — A mulher-flor e as raízes do esquecimento
**Identidade:** mulher-flor, druida de plantas conscientes; personalidade sensível sem fragilidade constante, curiosa sobre cidades.
**Conflito:** um jardim ancestral enlouquece, espalhando esporos que apagam memórias e transformam guardiões em monstros; sua comunidade considera humanos contaminadores.
**Inimigos:** fungos de memória, cipós predadores, guardiões espinhosos, plantídeos possuídos, sentinelas de pólen.
**Rival:** **Rainha do Mofo**, antiga guardiã vegetal corrompida, que acredita que destruir a memória é o mesmo que impedir a dor.
**Boss:** Rainha do Mofo numa árvore-santuário de múltiplos andares; purificar raízes progressivamente, evitar contaminar civis e escolher salvar ou não a guardiã.
**Conexão:** raízes chegam ao mecanismo dos cristais; memórias recuperadas permitem identificar a localização do ritual final e a versão anterior da profecia.
**Recrutamento:** resolver a maldição e ganhar confiança do povo vegetal; Flora viaja para preservar outras comunidades.
**Combate:** cura, barreiras vegetais, raízes e controle de campo; interações com magia arcana de Braska e ferro de Faelynn.

## 6. Princesa e reino — agentes, não troféus
**Serena (nome provisório):** pesquisa arquivos, desconfia de partes apagadas da lenda, anota três conjuntos de símbolos e consegue deixar rastros. Não é obrigada a esperar passivamente em masmorra; pode organizar fuga, proteger informações e negociar com facções demoníacas.
**Aldren (nome provisório):** rei preso entre assegurar estabilidade e reconhecer infiltração. Pode cometer erros políticos e ocultar documentos por medo de guerra.
**Rapto:** operação coordenada por agentes com acesso ao castelo, não teletransporte sem explicação; investigar guarda corrompida, arquivo, festival e pista da ferradura invertida.
**Conexão final:** a princesa sabe interpretar a diferença entre versão pública e original da profecia, mas precisa de aliados e provas para derrotar narrativa manipulada.
**Corte do Abismo:** incluir demônios dissidentes e comunidades vulneráveis para legitimar a escolha de Braska e tornar guerra mais complexa.

## 7. Estrutura de roteiro para cada capítulo
Cada saga deve registrar: nome; povo/região; gancho; conflito moral; objetivo do personagem; objetivo de Rubro; aparição do rival; encontros de inimigos; subchefe; boss em fases; pista sobre o conflito maior; consequência local; batalha ou prova da aliança; recrutamento; conversa pós-missão; evolução futura; cenas opcionais. Não basta 'matar 10 ratos'.

**Exemplo da Arena em 8 cenas:**
1. Ferradura adulterada identificada em Carvalho.
2. Faelynn encontra pedido falso ligado ao Diretor da Arena.
3. Rubro e Faelynn chegam; público exige duelo contra Gorô.
4. Boss Gorô não letal: aparar, evitar desferir golpe final, interromper correntes dos reféns.
5. Rokk entra para impedir injustiça contra homem-rato, luta com Rubro e expõe a disputa entre povos.
6. Pistas são exibidas publicamente; diretor perde o controle e revela forma demoníaca.
7. Boss Varnek em três fases; salvamento dos espectadores durante batalha.
8. Epílogo: Rokk e Gorô são livres, caso suas condições sejam concluídas; item recebido aponta para Confessor de Tinta e para o sequestro da princesa.

## 8. Direção de lore expansiva sem retcon
- Os nove primeiros são **núcleo de Eldur / volume inicial**. Novo arco e novos companheiros não apagam recrutamentos existentes.
- Histórias posteriores devem ter raízes em pistas colocadas desde o núcleo inicial, mas podem introduzir mistérios novos.
- Infiltrados devem possuir identidade civil, cargo, alvo, motivo, cadeia de comando e prova; não ser um demônio disfarçado sem lógica em toda missão.
- Cada raça inclui indivíduos bons, maus e ambíguos. Homens-rato saqueadores ≠ toda a espécie; demônios civis ≠ Corte.
- Chefes, nomes, cronologia e ambientação precisam de banco de continuidade para não contradizer capítulos.
- Eventos e mortes importantes devem ser persistidos no mundo e no save. Evitar perder NPC vital na geração procedural.
- O primeiro grande marco de produção continua: Carvalho -> fama -> Kael temporário -> capital -> rapto -> primeira saga completa e uma luta de trio com controle alternável.

## 9. Ganchos de anime/convivência
- Faelynn conserta ferradura da caravana e identifica assinatura falsa numa lâmina da Arena; sua perícia muda a investigação.
- Gorô reage com expressão impassível quando Kael usa um discurso longo demais; comunica a solução desenhando no pó.
- Rokk e Banru têm rivalidade de treino e protegem o mesmo povo quando a Teia tenta dividir espécies.
- Braska chama Kael de 'homem que confunde uniforme com caráter'; ele demora a encontrar resposta.
- Mira é confrontada pela princesa sobre a falsificação, e precisa reparar o dano em vez de receber perdão gratuito.
- Flora toca Rûm e reconhece memórias preservadas em musgo crescido em suas inscrições.
- O Rubro escuta todos, mas pode discordar; não é um mártir sem personalidade.

## 10. Estado real e prioridade
**REAL NO REPO (a confirmar rodando jogo):** Godot 4.7; scripts de protagonista, combate, vilas, biomas, NPCs, quests, enemy_db; modelos de elfa, elfa maga, maga de fogo, ratos, cavaleiro, dragão e outros; protótipo de 2 aliados genéricos em Equipe/companheiro. Não afirmar que sprites de Braska com asas, homem-sapo, homem-macaco, mulher-flor, golem ou capital estão implementados.
**PLANEJADO:** novas sagas, bosses, facções, cenas, animações, troca de personagem jogável, nove primeiros + expansões.
**NÃO APROVADO AINDA:** nomes provisórios, design final de Mira, conexão definitiva do Rei Demônio com Vharkul, finais.
