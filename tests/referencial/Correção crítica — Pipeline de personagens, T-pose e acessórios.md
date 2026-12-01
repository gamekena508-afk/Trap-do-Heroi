# CORREÇÃO CRÍTICA — REFAZER PERSONAGENS COM T-POSE INCORRETA

Foi identificado um erro importante no pipeline atual dos personagens.

Alguns personagens/monstros foram gerados em T-pose já contendo elementos como:

- capas;
- espadas;
- armas;
- escudos;
- acessórios grandes;
- tecidos soltos;
- elementos pendurados nas costas.

Isso está causando deformações graves durante as animações.

Quando esses personagens começam a:

- andar;
- correr;
- atacar;
- girar;
- executar animações;

o mesh começa a **distorcer e deformar de maneira incorreta**.

Não tente apenas esconder o problema.

## REFAÇA OS PERSONAGENS AFETADOS.

---

# REGRA NOVA PARA PERSONAGENS

A imagem utilizada para gerar o personagem base precisa apresentar um personagem:

- em **T-pose perfeita**;
- frontal;
- centralizado;
- simétrico;
- corpo inteiro visível;
- braços totalmente abertos;
- mãos livres;
- pernas separadas naturalmente;
- sem objetos atravessando o corpo;
- sem elementos escondendo braços ou pernas.

## PRINCIPALMENTE:

### NÃO colocar capa na geração do corpo base.

### NÃO colocar espada na mão.

### NÃO colocar espada nas costas.

### NÃO colocar escudo.

### NÃO colocar armas.

### NÃO colocar mochila.

### NÃO colocar acessórios grandes pendurados.

A T-pose é para gerar o **CORPO BASE DO PERSONAGEM**.

---

# CAPAS NÃO DEVEM FAZER PARTE DO CORPO BASE

Personagens que utilizam capa precisam ser divididos.

Pipeline:

**Personagem sem capa em T-pose  
→ geração do modelo 3D  
→ limpeza do mesh  
→ rig  
→ teste das animações  
→ criação/adição da capa separadamente  
→ configuração da capa  
→ integração final**

A capa deve ser um objeto separado.

Não deixe a capa fundida ao corpo de maneira que o auto-rig interprete seu mesh como parte das costas, braços ou pernas.

---

# ARMAS TAMBÉM DEVEM SER SEPARADAS

O mesmo vale para:

- espada;
- machado;
- lança;
- cajado;
- arco;
- escudo;
- martelo;
- qualquer arma.

Primeiro gere e prepare o personagem **SEM A ARMA**.

Depois a arma deve ser adicionada separadamente no Blender.

Exemplo:

**corpo  
+ skeleton  
+ animações**

e separadamente:

**espada**

Depois, no Blender:

**espada → socket/bone correto da mão**

ou outro ponto de fixação apropriado.

---

# PIPELINE CORRETO COMPLETO

Para cada personagem:

## 1. Referência original

Use a arte original apenas para compreender sua aparência.

## 2. Gerar T-pose limpa

Produza uma nova imagem:

- limpa;
- simétrica;
- frontal;
- T-pose;
- sem capa;
- sem espada;
- sem acessórios problemáticos.

## 3. Meshy

Envie **essa versão limpa** para geração do modelo 3D.

## 4. Blender

Abra o resultado no Blender e valide:

- topologia;
- simetria;
- skeleton;
- rig;
- weight painting;
- deformação dos braços;
- ombros;
- quadril;
- pernas;
- joelhos;
- mãos.

## 5. Testar animação ANTES dos acessórios

Teste pelo menos:

- idle;
- caminhada;
- corrida;
- ataque;
- giro.

Se o corpo deformar, NÃO prossiga.

Corrija o corpo/rig primeiro.

## 6. Adicionar acessórios depois

Somente depois do personagem base estar funcionando, adicionar:

- capa;
- espada;
- escudo;
- acessórios;
- equipamentos.

---

# CAPA NO BLENDER

A capa deve ser tratada como uma peça independente.

Dependendo da arquitetura atual do jogo, utilize a técnica apropriada:

- bones próprios da capa;
- weight painting independente;
- cloth simulation quando realmente adequado;
- solução simplificada otimizada para runtime.

Não faça a capa puxar vértices do torso, braço ou perna.

A capa não pode destruir a silhueta durante a caminhada.

---

# PERSONAGENS JÁ AFETADOS

Faça uma auditoria de TODOS os personagens já gerados.

Procure especificamente personagens que possuam:

- capa;
- arma fundida ao corpo;
- acessórios grandes;
- elementos assimétricos;
- geometria entre os braços e torso;
- objetos atravessando membros.

Execute animação de caminhada em todos.

Se houver:

- braço esticando;
- torso entortando;
- capa puxando corpo;
- perna deformando;
- arma deformando;
- vértices explodindo;
- mesh colapsando;

marque o personagem como **REPROVADO**.

Esses personagens precisam ser refeitos seguindo o pipeline correto.

---

# NÃO CONSERTAR COM GAMBIARRA

Não tente resolver isso apenas:

- alterando velocidade da animação;
- escondendo a capa;
- reduzindo movimento dos bones;
- trocando Animator;
- alterando escala;
- desativando uma animação.

Se a origem é um mesh/rig inadequado, corrija a origem.

---

# REGRA DE OURO

A geração inicial deve produzir o personagem mais **neutro, limpo e rigável possível**.

A identidade visual permanece.

Mas os acessórios entram posteriormente.

Ou seja:

**REFERÊNCIA COMPLETA DO PERSONAGEM**

↓

**T-POSE LIMPA SEM CAPA E SEM ARMAS**

↓

**MODELO 3D BASE**

↓

**RIG**

↓

**TESTE DE ANIMAÇÃO**

↓

**BLENDER**

↓

**CAPA + ESPADA + EQUIPAMENTOS COMO OBJETOS SEPARADOS**

↓

**TESTE NOVAMENTE**

↓

**JOGO**

---

# CRITÉRIO DE ACEITAÇÃO

Um personagem só está aprovado quando conseguir executar:

- idle;
- caminhada;
- corrida;
- giro;
- ataque;

sem:

- distorção;
- stretching absurdo;
- vértices sendo puxados;
- capa deformando o corpo;
- arma deformando junto com a mão;
- pernas colapsando;
- torso torcendo incorretamente.

Personagem parado em T-pose parecer correto **não é teste suficiente**.

Ele precisa ser validado ANIMADO.

Faça essa correção também nos personagens já existentes que apresentem esse problema.