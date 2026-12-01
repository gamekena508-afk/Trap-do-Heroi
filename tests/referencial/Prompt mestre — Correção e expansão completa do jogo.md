# MISSÃO — CORRIGIR A BUILD ATUAL E TRANSFORMAR O PROTÓTIPO EM UM RPG ANIME 3D PROCEDURAL COMPLETO

Você vai trabalhar sobre o projeto atual do jogo.

Esta não é uma tarefa para criar outro protótipo separado.

Você deve:

1. auditar o que já existe;
2. identificar a causa dos bugs atuais;
3. corrigir o que está quebrado;
4. substituir sistemas provisórios ou de baixa qualidade;
5. implementar os sistemas descritos neste documento;
6. integrar tudo ao jogo existente;
7. testar cada sistema na build real;
8. deixar documentação clara do que foi alterado, implementado e validado.

## ASSISTÊNCIA DE INTERFACE

Para o trabalho de UI/UX e análise visual, utilize o **Cloud com Opus 4.8 em esforço médio**.

Vou fornecer uma pasta com imagens de referência.

Essas imagens NÃO são decorativas.

Analise todas elas antes de redesenhar a interface.

Use as imagens para entender:

- composição;
- HUD;
- hierarquia visual;
- inventário;
- diálogos;
- minimapa;
- menus;
- barras;
- botões;
- tipografia;
- espaçamento;
- estilo anime;
- qualidade visual esperada.

Não copie cegamente uma única imagem. Extraia o padrão visual adequado ao jogo.

---

# 1. REGRA VISUAL PRINCIPAL

## Protagonista

O visual atual do **protagonista está aprovado**.

NÃO redesenhe o protagonista sem necessidade.

Ele é a principal referência visual para o restante do jogo.

Os outros personagens precisam parecer pertencentes ao MESMO jogo.

## Outros personagens

Os outros personagens atuais NÃO estão aprovados.

Problemas atuais:

- não estão seguindo o mesmo estilo anime do protagonista;
- alguns parecem assets genéricos;
- a direção visual não é consistente;
- NPCs aparecem em T-pose;
- falta animação;
- qualidade geral está muito abaixo do protagonista.

Refaça/corrija esses personagens usando o protagonista como referência de:

- proporção;
- anime estilizado;
- materiais;
- texturas;
- shading;
- paleta;
- nível de detalhe;
- acabamento.

**Não transforme o protagonista para combinar com os NPCs ruins.**

Faça os NPCs combinarem com o protagonista aprovado.

---

# 2. PIPELINE DE GERAÇÃO DOS ASSETS 3D

Separe a geração de assets por categoria.

## Meshy

Use Meshy para:

- personagens humanoides;
- NPCs;
- elfos/elfas;
- inimigos;
- animais;
- criaturas;
- monstros;
- bosses.

Os modelos precisam ser realmente utilizáveis no jogo:

- mesh limpo;
- escala correta;
- materiais corretos;
- rig quando necessário;
- animações compatíveis;
- sem T-pose durante gameplay.

## Neura/Neural 4

Use o **Neura 4 / Neural 4 disponível no ambiente** para assets do cenário e objetos, especialmente:

- casas;
- construções;
- árvores;
- vegetação relevante;
- baús;
- portais;
- props;
- elementos de vila;
- estruturas de dungeon;
- objetos de cenário;
- decoração ambiental.

Não quero o cenário atual feito com objetos que parecem primitivas improvisadas, HTML 3D falso ou formas montadas rapidamente.

### Exemplos do que está ruim atualmente

As árvores parecem bolinhas/primitivas.

As casas parecem algo improvisado em vez de modelos 3D de qualidade.

O portal atual está visualmente muito ruim e parece um placeholder.

Isso deve ser substituído.

Quero **assets 3D reais**, coerentes entre si e adequados a um RPG anime.

---

# 3. CORRIGIR T-POSE E ANIMAÇÕES

Atualmente somente o protagonista aparenta estar devidamente animado.

Os NPCs/personagens estão aparecendo em **T-pose**.

Isso é um bug crítico.

Corrija:

- rig;
- Avatar/Animator;
- skeleton mapping;
- importação das animações;
- controlador de animação;
- estados idle;
- locomotion;
- transições;
- incompatibilidade entre skeleton e mesh;
- qualquer erro de binding.

Personagens no mundo NÃO podem ficar em T-pose.

NPCs precisam pelo menos de:

- idle;
- caminhada;
- corrida quando aplicável;
- conversa;
- reações simples.

Inimigos precisam das animações correspondentes ao seu comportamento.

---

# 4. BUG GRAVE DE MOVIMENTAÇÃO E CÂMERA

Existe um problema atual em que, durante a movimentação pelo WASD e a rotação da câmera, a direção do personagem parece **inverter ou trocar incorretamente**.

Exemplo:

o jogador está andando para frente, gira a câmera e passa a sentir que o personagem está andando para trás ou em outra direção inesperada.

A movimentação e a câmera parecem estar conflitando.

Isso está ruim e precisa ser diagnosticado, não mascarado.

Verifique:

- movimento relativo à câmera;
- forward/right vectors;
- espaço local versus world space;
- rotação do personagem;
- rotação da câmera;
- input;
- CharacterController/Rigidbody;
- normalização dos vetores;
- câmera orbit;
- atualização de orientação;
- transições ao girar a câmera.

### Resultado esperado

W continua significando **seguir para frente em relação à perspectiva atual de gameplay**.

S, A e D precisam continuar intuitivos ao girar a câmera.

Não pode ocorrer inversão súbita.

A rotação da câmera deve ser fluida e independente o suficiente para não destruir a direção do movimento.

Teste isso enquanto:

- anda para frente;
- anda para trás;
- strafa;
- corre;
- gira a câmera rapidamente;
- gira 90°;
- gira 180°;
- combina movimento diagonal com câmera.

---

# 5. CONTROLES DO PROTAGONISTA

Atualizar controles.

## Espaço

**SPACE = pulo.**

O protagonista precisa ter:

- salto funcional;
- animação de pulo;
- transição para queda;
- aterrissagem;
- bloqueio de salto infinito no ar;
- sensação de peso adequada.

## Shift

**SHIFT = esquiva.**

Pode utilizar uma animação como:

- rolamento;
- dash físico;
- salto/esquiva para trás;
- movimento acrobático coerente com o personagem.

Precisa ser responsivo e visualmente bom.

Não quero simplesmente aumentar a velocidade do personagem por alguns frames.

A esquiva deve ter animação real.

---

# 6. COMBATE

O sistema de combate atual precisa ser expandido.

Quero:

- mais ataques;
- combo melhor;
- encadeamento de golpes;
- feedback visual;
- feedback sonoro;
- reação dos inimigos;
- habilidades desbloqueáveis;
- progressão de habilidades;
- variedade de combate.

O jogador deve sentir evolução durante a campanha.

Não quero um personagem que tenha praticamente o mesmo ataque do começo ao fim.

Criar uma base extensível para:

- combos;
- skills;
- ataques especiais;
- habilidades desbloqueáveis;
- cooldown quando necessário;
- diferentes estilos/armas futuramente.

---

# 7. INVENTÁRIO + HOTBAR DE 3 ITENS

Já existe inventário, mas está faltando uma maneira prática de **usar os itens**.

Crie uma hotbar rápida com **3 slots**.

Mapeamento:

- `1` = item rápido 1;
- `2` = item rápido 2;
- `3` = item rápido 3.

O jogador pode pegar um item do inventário e equipá-lo em um desses três slots.

A HUD precisa mostrar:

- ícone;
- quantidade;
- slot;
- estado indisponível quando zerado.

Ao pressionar 1, 2 ou 3, o item correspondente deve ser utilizado.

Exemplos:

- poção;
- comida;
- buff;
- consumível;
- item utilizável.

O inventário também deve oferecer uma ação clara de:

- usar;
- equipar;
- mover para hotbar;
- remover da hotbar.

---

# 8. SISTEMA DE ARMADURAS E EQUIPAMENTOS

Implementar sistema de equipamentos.

Criar slots adequados, por exemplo:

- cabeça;
- torso;
- pernas;
- botas;
- mãos quando necessário;
- arma;
- equipamento adicional quando aplicável.

Armaduras precisam alterar atributos reais.

Exemplos:

- defesa;
- resistência;
- atributos especiais;
- velocidade;
- efeitos.

Não deve ser apenas mudança cosmética.

---

# 9. CRAFTING

Implementar sistema de crafting.

Precisa permitir:

- coleta de recursos;
- receitas;
- ingredientes;
- criação de itens;
- criação de equipamentos;
- progressão futura.

Deixe o sistema modular para acrescentarmos novas receitas depois.

Crafting deve conversar com:

- loot;
- inventário;
- equipamentos;
- exploração;
- monstros;
- recursos do mundo.

---

# 10. NPCs E INTERAÇÃO

A interação atual com NPCs não está boa.

NPC não deve ser apenas um boneco parado.

Quero um sistema de diálogo de RPG.

Ao conversar com um NPC:

1. inicia o diálogo;
2. aparece a **sprite/retrato do NPC**;
3. aparece o nome do personagem;
4. o texto é exibido progressivamente;
5. a fala também é reproduzida por voz;
6. texto e fala avançam juntos;
7. deve existir possibilidade de avançar/pular quando apropriado.

A UI precisa parecer uma interface de RPG anime, não um painel de debug.

---

# 11. TTS DOS NPCs — OMNIVOICE V3

As vozes dos NPCs devem usar o **OmniVoice v3** existente no projeto/ambiente.

Siga a documentação real da versão v3.

Não invente parâmetros.

Antes de integrar:

- localize a implementação/documentação atual;
- entenda a API real;
- implemente corretamente;
- teste a geração;
- teste reprodução dentro do diálogo.

Cada NPC relevante pode possuir uma configuração de voz/persona correspondente.

O áudio não pode bloquear todo o jogo.

O sistema de diálogo deve conseguir sincronizar de forma aceitável:

**NPC → texto → streaming visual → TTS → reprodução.**

---

# 12. LORE E HISTÓRIA

O mundo precisa ter **lore de verdade**.

Não quero somente andar pelo mapa matando monstros.

Precisa existir:

- história;
- missões;
- eventos;
- NPCs importantes;
- personagens secundários;
- raças;
- facções;
- cidades;
- dungeons;
- descoberta de partes da lore;
- progressão narrativa.

Adicionar seres além dos humanos, incluindo **elfos/elfas** e outras raças coerentes com o universo.

O jogador começa em uma situação inicial, recebe missões e vai avançando pelo mundo.

A história deve acompanhar a exploração.

---

# 13. SISTEMA DE MISSÕES

Criar estrutura de quests.

Suportar:

- missão principal;
- missão secundária;
- objetivos;
- etapas;
- recompensas;
- missão concluída;
- missão falhada quando aplicável;
- descoberta de novas missões;
- diálogo ligado a missão;
- eventos ligados a missão.

Adicionar diário de missões apropriado à interface.

---

# 14. EVENTOS DINÂMICOS

O mundo não pode depender exclusivamente de missões estáticas.

Criar eventos que possam surgir durante o jogo.

Exemplos:

- ataque de monstros;
- horda;
- viajante atacado;
- acampamento inimigo;
- invasão;
- criatura rara;
- boss emergente;
- evento em dungeon;
- situação relacionada ao horário;
- eventos ligados a cidades ou facções.

Esses eventos devem se integrar ao mundo procedural.

---

# 15. MINIMAPA — CORRIGIR SISTEMA ATUAL

O minimapa atual está incorreto.

Atualmente parece mostrar praticamente apenas um ponto e não representa o mundo adequadamente.

Implementar minimapa funcional.

## Marcadores

### Jogador

**VERMELHO**

O protagonista possui identidade visual vermelha, então manter marcador vermelho.

### Inimigos

**ROXO**

### NPCs

**BRANCO e pequeno**

### Cidade / Dungeon / local importante

Marcador:

- maior;
- visível;
- pulsante.

Pode representar:

- vila;
- cidade;
- dungeon;
- ponto importante.

---

# 16. FOG OF WAR / EXPLORAÇÃO DO MAPA

O mapa começa predominantemente **cinza/desconhecido**.

À medida que o jogador explora, o mapa vai sendo revelado.

Não revele todo o mundo antecipadamente.

Áreas visitadas permanecem registradas.

O mapa precisa refletir a exploração real.

A solução deve funcionar com o mundo procedural/chunks.

---

# 17. MUNDO PROCEDURAL

O mundo atual parece fechado e focado apenas na vila inicial.

Isso NÃO é o objetivo.

Quero um mundo que possa continuar se expandindo proceduralmente conforme o jogador explora.

A vila inicial é apenas parte do mundo.

Criar arquitetura procedural com:

- chunks/regiões;
- geração baseada em seed quando adequado;
- terrenos;
- distribuição de recursos;
- estruturas;
- encontros;
- pontos de interesse;
- cidades;
- dungeons;
- biomas;
- criaturas.

Não precisa manter o mundo inteiro ativo ao mesmo tempo.

---

# 18. OTIMIZAÇÃO DO MUNDO — MODELO TIPO MINECRAFT

O mundo procedural exige otimização desde agora.

Utilizar uma arquitetura equivalente em conceito ao sistema de chunks de jogos como Minecraft.

Isso NÃO significa copiar Minecraft.

Significa:

- dividir o mundo em regiões/chunks;
- carregar apenas regiões próximas;
- descarregar/desativar regiões distantes;
- não renderizar tudo permanentemente;
- utilizar pooling quando fizer sentido;
- controlar IA distante;
- controlar física distante;
- evitar GameObjects ativos desnecessariamente;
- preservar estado importante de regiões já visitadas.

---

# 19. PERSISTÊNCIA PROCEDURAL

O jogo precisa conseguir lembrar o que aconteceu em regiões que não estão carregadas.

Exemplos:

- baú aberto;
- recurso coletado;
- boss morto;
- acampamento criado;
- NPC importante;
- estrutura destruída;
- horda existente;
- dungeon descoberta;
- cidade descoberta.

Não salve uma representação pesada do mundo inteiro se isso for desnecessário.

Persistir:

- seed/base procedural;
- diferenças em relação ao estado original;
- entidades persistentes;
- alterações relevantes.

---

# 20. CICLO DE DIA E NOITE

Implementar/corrigir o sistema de dia/noite.

Quero conseguir perceber claramente o ciclo durante os testes.

### Duração inicial

**1 dia completo = aproximadamente 6 minutos reais.**

Deixar esse valor configurável.

O ciclo precisa alterar visualmente:

- posição/intensidade de luz;
- céu;
- sombras;
- ambiente;
- atmosfera.

---

# 21. NPCs REAGEM AO HORÁRIO

O horário deve alterar o comportamento do mundo.

Exemplo:

## Dia

- NPCs circulam;
- trabalham;
- conversam;
- ficam em áreas públicas.

## Noite

- NPCs começam a voltar para suas casas;
- ruas ficam menos movimentadas;
- comportamentos mudam.

Não precisa criar uma simulação absurda para cada NPC, mas deve existir comportamento convincente.

---

# 22. NOITE MAIS PERIGOSA

Fora das cidades, a noite deve ser significativamente mais perigosa.

Durante a noite:

- aumenta atividade dos monstros;
- aparecem mais inimigos;
- algumas criaturas podem ser exclusivas;
- exploração externa fica mais arriscada.

A cidade/vila funciona como uma região segura.

---

# 23. CRISTAIS PROTETORES DAS CIDADES

As vilas/cidades possuem cristais protetores ao redor delas.

Não colocar cristais colados uns nos outros.

Eles devem ficar distribuídos com distância considerável entre si, aproximadamente maior que o espaço ocupado por uma casa, dependendo da escala final.

Vários cristais formam um **anel de proteção ao redor da vila**.

Visualmente deve ser possível entender que os cristais juntos criam um perímetro.

Esse sistema cria uma barreira/energia de proteção.

### Regra

Monstros comuns NÃO conseguem atravessar a proteção da cidade enquanto o sistema estiver funcionando.

Fora do perímetro, principalmente à noite, o mundo é perigoso.

Isso precisa estar integrado à lore.

---

# 24. IA DOS MONSTROS — NÃO DESPAWNAR TUDO

Não quero o comportamento simples:

> jogador foi embora → inimigo sumiu → mundo esqueceu.

Entidades importantes precisam persistir.

Se uma horda se formar, o mundo precisa lembrar que aquela horda existe.

Mesmo quando a região deixa de estar renderizada, seu estado lógico importante deve ser preservado.

---

# 25. HORDAS PERSISTENTES

Criar sistema emergente de hordas.

Se muitos monstros de um determinado tipo estiverem presentes em uma região, pode surgir uma formação organizada.

Exemplos:

- grupo de goblins;
- muitos esqueletos;
- criaturas específicas de determinado bioma.

A horda não simplesmente desaparece porque o jogador saiu da região.

Ela pode:

- permanecer;
- se deslocar;
- ocupar uma área;
- crescer;
- criar um acampamento.

---

# 26. ACAMPAMENTOS DE MONSTROS

Uma concentração de inimigos pode criar um acampamento.

O acampamento passa a existir persistentemente no mundo.

Enquanto não for destruído, ele pode evoluir.

Exemplo de progressão:

**pequeno grupo → acampamento → acampamento fortalecido → elite → chefe.**

O sistema deve funcionar com mais de um tipo de criatura.

---

# 27. EVOLUÇÃO DOS ACAMPAMENTOS

Se o jogador ignorar o acampamento por tempo suficiente:

- aumenta população;
- surgem estruturas;
- inimigos ficam mais fortes;
- podem surgir patrulhas;
- aumenta ameaça da região;
- eventualmente nasce/aparece um boss.

Exemplo:

goblins podem produzir um:

- super goblin;
- hobgoblin;
- orc;
- líder;
- chefe apropriado à facção.

Para esqueletos, pode surgir outro tipo de líder apropriado.

Ou seja:

**o boss deve refletir a população/facção que dominou a região.**

---

# 28. SIMULAÇÃO DISTANTE OTIMIZADA

Não execute IA completa de centenas de monstros em regiões descarregadas.

Crie dois níveis.

## Região próxima

Simulação completa:

- animação;
- navegação;
- combate;
- física;
- percepção.

## Região distante/descarregada

Simulação abstrata:

- quantidade;
- facção;
- força;
- crescimento;
- posição/região;
- estado do acampamento;
- evolução temporal.

Quando o jogador voltar, reconstrua a situação correspondente.

Isso permite mundo vivo sem destruir performance.

---

# 29. INIMIGOS MAIS INTELIGENTES

Além de hordas, melhorar IA individual.

Dependendo da criatura, suportar comportamentos como:

- perceber jogador;
- perseguir;
- desistir quando apropriado;
- atacar em grupo;
- pedir reforço;
- defender acampamento;
- patrulhar;
- retornar ao território;
- atacar de maneira diferente por espécie;
- proteger um líder;
- reagir ao dia/noite.

Não quero todos os monstros utilizando exatamente a mesma IA.

---

# 30. BOSSES

Adicionar estrutura apropriada para bosses.

Boss pode aparecer por:

- dungeon;
- lore;
- missão;
- evolução de acampamento;
- evento;
- exploração procedural.

Boss precisa ter comportamento e apresentação superior a inimigo normal.

Evite apenas pegar um inimigo comum e multiplicar HP por dez.

---

# 31. BIOMAS

O mundo procedural deve comportar biomas diferentes.

Não precisa construir dezenas imediatamente, mas a arquitetura precisa suportá-los.

Bioma pode influenciar:

- terreno;
- vegetação;
- recursos;
- criaturas;
- estruturas;
- clima;
- encontros;
- dungeons.

---

# 32. LOOT E PROGRESSÃO

Inimigos, exploração, baús, missões e dungeons precisam alimentar a progressão.

Criar uma estrutura consistente de loot.

Integrar com:

- inventário;
- crafting;
- armaduras;
- armas;
- consumíveis;
- habilidades;
- exploração.

---

# 33. SISTEMA DE NÍVEL/PROGRESSÃO

Criar ou revisar a progressão do personagem.

O jogador deve sentir evolução.

Estrutura preparada para:

- experiência;
- nível;
- atributos;
- habilidades;
- equipamentos;
- desbloqueios.

Não precisa transformar isso em um sistema gigantesco e desequilibrado imediatamente.

Priorize uma fundação extensível.

---

# 34. INTERFACE ATUAL ESTÁ RUIM

A interface atual precisa ser redesenhada.

Não tente apenas trocar algumas cores.

Reavalie:

- layout;
- proporções;
- leitura;
- organização;
- identidade;
- HUD;
- inventário;
- hotbar;
- diálogo;
- quest UI;
- minimapa;
- menus;
- feedback de combate.

Utilize as **imagens anexadas** como referência.

O resultado precisa parecer parte de um RPG anime moderno.

Nada de aparência de ferramenta de debug ou interface HTML improvisada.

---

# 35. ÁUDIO E FEEDBACK

Adicionar ou revisar:

- passos;
- ataque;
- impacto;
- dano;
- esquiva;
- pulo;
- coleta;
- inventário;
- interação;
- ambiente;
- criaturas;
- UI;
- voz.

Não deixe ações importantes sem feedback.

---

# 36. SALVAMENTO

Criar/revisar o sistema de save.

Precisa salvar pelo menos:

- protagonista;
- posição;
- inventário;
- hotbar;
- equipamentos;
- progressão;
- habilidades;
- quests;
- lore descoberta;
- mapa explorado;
- seed procedural;
- alterações dos chunks;
- cidades/dungeons descobertas;
- hordas persistentes;
- acampamentos;
- bosses/eventos relevantes;
- horário quando adequado.

O save não pode depender de manter o mundo inteiro carregado.

---

# 37. ORDEM DE EXECUÇÃO

Não implemente tudo aleatoriamente.

Execute aproximadamente nesta ordem:

### Fase 1 — Auditoria

- rodar build atual;
- reproduzir bugs;
- analisar screenshots/imagens;
- mapear arquitetura existente;
- identificar sistemas que já existem.

### Fase 2 — Bugs críticos

Prioridade:

1. movimentação/câmera;
2. T-pose;
3. animações;
4. problemas do mesh/skeleton;
5. interação quebrada;
6. regressões.

### Fase 3 — Direção visual

- pipeline Meshy;
- pipeline Neura/Neural 4;
- personagens;
- casas;
- árvores;
- portal;
- cenário;
- consistência anime.

### Fase 4 — Core gameplay

- pulo;
- esquiva;
- combate;
- combos;
- skills;
- inventário/hotbar;
- equipamentos;
- crafting.

### Fase 5 — Mundo vivo

- NPCs;
- diálogos;
- OmniVoice v3;
- quests;
- lore;
- raças;
- eventos;
- dia/noite;
- rotina dos NPCs;
- cristais.

### Fase 6 — Mundo procedural

- chunks;
- geração;
- biomas;
- fog of war;
- minimapa;
- streaming;
- persistência.

### Fase 7 — Ecossistema de monstros

- IA;
- hordas;
- acampamentos;
- evolução;
- bosses;
- simulação distante.

### Fase 8 — UI/UX final

Usar Cloud + Opus 4.8, esforço médio, juntamente com as imagens de referência.

### Fase 9 — Otimização

Profile real da build.

Verificar:

- FPS;
- memória;
- GC;
- quantidade de entidades;
- chunks;
- draw calls quando relevante;
- IA;
- pathfinding;
- carregamento;
- geração procedural.

### Fase 10 — Testes ponta a ponta

Não considerar concluído sem validar jogando.

---

# 38. NÃO FAZER

Não faça:

- outro protótipo separado;
- mockup no lugar do sistema;
- botão sem funcionalidade;
- NPC em T-pose;
- casa feita de primitivas ruins;
- árvore formada por bolinhas;
- portal placeholder;
- interface HTML improvisada;
- sistema procedural falso em mapa fechado;
- esconder bug de movimentação;
- despawn arbitrário de hordas importantes;
- carregar mundo inteiro em memória;
- implementar TTS sem seguir documentação;
- afirmar que algo funciona sem testar;
- substituir o protagonista aprovado desnecessariamente.

---

# 39. TESTES DE ACEITAÇÃO OBRIGATÓRIOS

Ao terminar, prove pelo menos os seguintes fluxos:

### Movimento

- WASD;
- câmera girando;
- direção correta;
- pulo;
- aterrissagem;
- esquiva.

### NPC

- NPC animado;
- aproximar;
- conversar;
- portrait/sprite;
- texto progressivo;
- OmniVoice v3;
- diálogo funcionando.

### Inventário

- pegar item;
- abrir inventário;
- equipar item no slot 1;
- pressionar `1`;
- item ser utilizado;
- quantidade diminuir.

Repetir também com slots 2 e 3.

### Mundo

- sair da vila;
- revelar mapa;
- jogador vermelho;
- NPC branco;
- inimigo roxo;
- cidade/dungeon pulsante.

### Dia/noite

Observar um ciclo completo de aproximadamente 6 minutos.

Demonstrar:

- iluminação mudando;
- NPC voltando para casa;
- crescimento da atividade de monstros fora da vila.

### Cristais

Demonstrar:

- anel de cristais;
- perímetro;
- monstro tentando atravessar;
- proteção funcionando.

### Procedural

- andar para região ainda não gerada;
- gerar/carregar chunks;
- voltar;
- preservar alterações;
- descarregar região distante;
- manter performance.

### Horda

Criar uma situação de teste:

1. concentração de uma espécie;
2. formação de grupo;
3. persistência;
4. criação de acampamento;
5. evolução temporal;
6. aparecimento de elite/boss;
7. sair da região;
8. retornar;
9. confirmar que o mundo não esqueceu o evento.

---

# 40. CRITÉRIO DE CONCLUSÃO

"Compilei" não significa concluído.

"Implementei" não significa concluído.

Só considere uma etapa concluída quando:

**implementou → integrou → executou → testou → validou no jogo real.**

Quando algo não funcionar, investigue a causa raiz.

Não remova requisito silenciosamente para fazer o teste passar.

---

# 41. RELATÓRIO FINAL

No final entregue um relatório com:

## Corrigido

Liste bugs encontrados e causa raiz.

## Implementado

Liste sistemas efetivamente adicionados.

## Assets substituídos

Liste personagens/ambientes refeitos.

## Testado

Mostre quais fluxos foram executados.

## Performance

Informe métricas relevantes antes/depois quando possível.

## Pendências

Se algo realmente não puder ser concluído, declare explicitamente:

- o que faltou;
- por quê;
- qual bloqueio existe;
- qual seria o próximo passo técnico.

Não esconda pendências.

---

# 42. OBJETIVO FINAL

O resultado precisa deixar de parecer uma vila-protótipo cercada por placeholders.

Quero a fundação de um **RPG anime 3D de mundo procedural vivo**, no qual:

- o protagonista aprovado possui movimentação boa;
- câmera funciona corretamente;
- personagens possuem animação;
- NPCs conversam e possuem voz;
- existe lore;
- existem missões;
- existem eventos;
- existem elfos e outras raças;
- existe progressão;
- existe combate evolutivo;
- existem habilidades;
- existe crafting;
- existem armaduras;
- existe inventário funcional;
- existe hotbar;
- existe dia e noite;
- cidades possuem proteção;
- monstros dominam regiões externas;
- hordas persistem;
- acampamentos evoluem;
- bosses podem emergir;
- o mundo continua sendo gerado;
- regiões são carregadas por chunks;
- mudanças persistem;
- minimapa acompanha a exploração;
- e tudo mantém uma identidade visual anime consistente.

---

# PASTA COM AS IMAGENS DE REFERÊNCIA

**CAMINHO:**
`[COLOQUE AQUI A PASTA DAS IMAGENS]`

Antes de alterar a interface, analise TODO o conteúdo dessa pasta.