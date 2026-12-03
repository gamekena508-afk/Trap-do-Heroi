# TRAP DO HERÓI — PIPELINE DE GERAÇÃO DE MODELOS 3D V1
**Estado:** especificação e auditoria inicial em 2 de dezembro de 2026. Não autoriza despesas nem atesta execução das etapas em ambiente Windows.
**Prioridades:** qualidade visual anime consistente; personagens reconhecíveis; criação a partir de designs aprovados; economia de créditos; rig/animações funcionais; importação e teste in-game.
**Referências:** [Bíblia de Lore V4](LORE_COMPLETA_V4.md), [Matriz de Sagas](MATRIZ_SAGAS_INIMIGOS_V1.md), [Combate em Trio](SISTEMA_COMBATE_TRIO_E_TROCA_V1.md).

## 1. Por que esta etapa existe
O jogo já tem história e elenco, mas a maioria dos personagens, inimigos e bosses novos ainda não tem modelo específico funcional. Arquivo GLB existente não significa modelo de personagem pronto para jogar. Cada pessoa terá visual, roupa, armas, rig, animações, expressões, LOD e efeitos coerentes com sua lore.

A produção será em **lotes pequenos orientados a fases jogáveis**. Não gerar dezenas de modelos caros sem validar uma amostra no Godot. Separar NPC de cenário, inimigo comum, boss e companheiro controlável.

## 2. Pipeline aprovado como projeto (não concluído no Windows)

```text
FICHA NARRATIVA (LORE V4)
   ↓
DESIGN/REFERÊNCIA 2D APROVADO (T-pose frontal, corpo inteiro, um personagem)
   ↓
GERAÇÃO 3D (reuso de GLB existente quando apropriado; Meshy/alternativas testadas)
   ↓
BLENDER — malha, textura, materiais, proporções, correções de partes e armas
   ↓
RIG + ANIMAÇÕES — Mesh2Motion ou ferramenta equivalente verificada
   ↓
BLENDER — QA de deformação e animações, materiais, colisões/LODs, GLB final
   ↓
GODOT 4.7 — import, Skeleton3D, AnimationPlayer/AnimationTree, classe e habilidades
   ↓
CENA JOGÁVEL — câmera, iluminação, ataque, movimento, IA, troca de controle
   ↓
REVISÃO DE FIDELIDADE + PERFORMANCE + TESTES DE SAVE
   ↓
PROMOÇÃO DE CANDIDATO A ASSET OFICIAL
```

### 2.1 Referência 2D
Para cada personagem: imagem única de corpo inteiro, fundo simples, T-pose ou A-pose compatível, braços separados do tronco, mãos visíveis, pés completos, sem arma segurada se atrapalhar rig; preferir arma como peça separada. Guardar também vista de rosto, costas e detalhes do figurino em imagens adicionais **separadas** da referência principal. Não usar folha/collage de seis poses no input principal do gerador.

Aprovar uma ficha de identidade: pele, cor do cabelo, proporções, silhueta, traje, acessórios, expressão e classe. Repetir o mesmo design ao produzir portrait, cena, animação e variação de equipamento. Uma imagem de conceito não substitui malha 3D.

### 2.2 Geração 3D
**Base documentada no projeto antigo:** Meshy 6 foi usado com imagem T-pose para gerar GLB/PBR. Existe histórico em `.contract-backup/20260826T-plano/PLANO_MESTRE.md` e tarefas em `assets/modelos/elfa/elfa.task.json`. **Verificar custos, limites, saldos e disponibilidade da API no dia de usar.** Preços antigos, como 30 créditos por modelo, NÃO são garantia atual.

**Alternativa documentada:** Neural4D text-to-3D para props/objetos e fallback, com alerta de malhas excessivamente pesadas que exigiram decimação. Não afirmar que o serviço está disponível sem novo teste.

**Outras opções a avaliar, ainda NÃO homologadas:** geradores image-to-3D novos e fluxos locais; escolher por qualidade de mãos, rosto, topologia, textura anime, rigabilidade, custo e licença. Não fixar tecnologia externa antes de testar amostras.

**Economia:** reaproveitar modelos-base de NPCs quando houver equivalência visual; variar inimigos comuns por armaduras, materiais e acessórios. NÃO transformar todos os personagens importantes em simples recolor: Faelynn, Braska, Gorô, Rokk, Rûm, Banru e Flora exigem silhuetas próprias.

### 2.3 Blender e rig
- Conferir dimensão em metros, escala 1, eixos Y-up esperados no Godot, origem no solo, normal e texturas PBR.
- Verificar olhos, cabelo, orelhas, asas, cauda, mãos, pés, partes articuladas, colisores e pontos de arma.
- Mesh2Motion já foi usado no passado: registros em `tests/mesh2motion_*_run.json`; neste Windows o diretório `tools/mesh2motion-app` estava AUSENTE em 2/12/2026, conforme auditoria local. Precisa restaurar instalação segura e verificar versão/licença.
- Animações mínimas para um aliado controlável: Idle, Walk, Run/Jog, Jump, Land, Dodge, Hit, Guard/Parry conforme classe, Death/Downed, Attack_1-3, Skill_1-3, Ultimate, Interact, Talk, Victory. Animações podem ter nomes diferentes; criar mapa de aliases consistente.
- Criaturas não humanoides precisam de rig específico e QA; não forçar rig humano em sapo, golem, flor, asas ou macaco quando deformar.
- Garantir que animação de ataque produz hitboxes coerentes e que a mão segure a arma.
- Exportar GLB/GLTF e testar visualmente dentro do Godot; capturas de Blender isoladas não são prova de uso in-game.
- LOD e texturas: ajustar conforme distância e alvo de hardware; orçamento medido por classe. Não impor automaticamente limite de polígonos que destrua silhueta de personagem importante.

### 2.4 Observações verificadas no PC
- Existem diretórios de ativos: `assets/modelos/heroi`, `cavaleiro`, `elfa`, `elfa_maga`, `maga_fogo`, `rato`, `anao`, `dragao_anciao` e outros.
- Exemplo: `assets/modelos/elfa/elfa_rigged.glb`, `elfa_maga/elfa_maga_rigged.glb` e `maga_fogo/maga_fogo_rigged.glb` encontrados.
- Há scripts locais `tools/referencias/gerar_ref.py`, `tools/neural_pipeline/preparar_asset.py`, `tools/neural_pipeline/render_asset.py`, `tools/anim_pipeline/extrair_acoes.py`; dependem de ambiente/instalações que precisam ser validados.
- **Blender 5.3** aparece instalado no Windows; `blender` não foi resolvido como comando no PATH durante a checagem. Usar caminho absoluto após validar versão/binário.
- O endereço local ComfyUI usado por `gerar_ref.py` é porta 8188; nenhuma escuta nessa porta foi confirmada na checagem, portanto não afirmar que gerador 2D está funcionando agora.
- Os scripts Linux históricos `~/.local/share/blender-ia/scripts/meshy_3d.py` e `gerar_3d.py` não foram encontrados em seus caminhos Windows equivalentes; `tools/mesh2motion-app` ausente no repo (intencionalmente não versionado por envolver software de terceiro e potenciais segredos).
- QA anterior tinha rig de herói (66 bones), goblin, cavaleiro e dragões, mas provas históricas de 2026-08-26 não atestam build atual em 2026-12-02.
- **Não consultar, reproduzir ou versionar chaves API, tokens de serviço e arquivos de credencial.** Nunca publicar pipeline que inclua segredos.

## 3. Prioridade de produção por saga
| Ordem | Asset | Status de base | Requisitos visuais e funcionais | Dependências |
|---|---|---|---|---|
| P0 | **Rubro** | herói rigado herdado | Identidade fiel do personagem, rosto, figurino, espada, ataques e câmera; validar antes de refazer | primeira cena |
| P0 | **Kael** | cavaleiro rigado herdado | Armadura reconhecível, brasão, espada/escudo, gestos e duelo; criar variação fiel | luta em dupla e estrada |
| P1 | **Faelynn** | elfa-base existente, **não é a ferreira final** | **pele parda, cabelo branco**, avental, luvas, olhos, corpo atlético, forja vermelha, ferraduras, martelo e poses de trabalho | arco da forja, Arena |
| P1 | **Gorô** | sem modelo específico verificado | homem-sapo corpulento, espada, silhueta distinta, comunicação por gestos, animação de aparo | duelo não letal na Arena |
| P1 | **Rokk** | rato-base existe, não pugilista | homem-rato musculoso, braços e punhos articulados, golpes curtos, agarrões, animação de boxe | Arena e Varnek |
| P1 | **Varnek** | novo boss | humano com roupas de diretor + TRANSFORMAÇÃO demoníaca (duas formas), correntes e arena dinâmica | arco da Arena |
| P2 | **Rûm** | sem modelo específico verificado | golem com runas, braços pesados, magia, articulações de pedra | Ruínas de Pedra Alta |
| P2 | **Braska** | sem modelo específico verificado | **demônia de asas BRANCAS**, roupa arcana, expressões, magia poderosa, animação de asas | fronteira demoníaca |
| P2 | **Grimal** | novo boss | demônio careteiro, máscara/faces móveis, grotesco e ameaçador, magia de prisão de asas | saga Braska |
| P2 | **Banru e Kazan** | sem modelos específicos verificados | homens-macaco antropomórficos, nunchaku com movimento físico consistente, rival com silhueta distinta | Planície de Vento |
| P2 | **Flora e Rainha do Mofo** | novos | mulher-flor articulada e guardiã vegetal corrompida, partículas e efeitos de raiz | Jardim |
| P2 | **Mira + Confessor** | maga-base existe; lore de Mira ainda em revisão | aguardam identidade aprovada, magia de tinta/ilusão/arquivos | palácio/arquivos |
| P3 | **Princesa, rei, Marechal e Rei Demônio** | novos/não auditados profundamente | figurinos e rostos únicos, personagens de cena; bosses com rigs dedicados | capital e atos finais |
| Contínuo | **NPCs e inimigos comuns** | vários modelos-base disponíveis | famílias de visual, subclasses e armaduras; não gerar 1 mesh por variante simples | todas as regiões |

**Prioridade de identidade:** não gerar Faelynn com pele branca/cabelo pardo, Braska como ogra/martelo ou Gorô como mago. São erros contra decisões atuais.

## 4. Ficha obrigatória por asset
Cada modelo precisa de `assets_3d/<id>/MANIFESTO.json` ou registro equivalente:
- `id`, `tipo` (personagem jogável/NPC/inimigo/boss/prop), `saga`, `design_version`.
- `reference_2d_path`, `reference_approved`, `source_method`, `license`, `provider`, `estimated_cost` e `actual_cost`.
- `mesh_source_path`, `rigged_path`, `texture_paths`, `animations`, `bone_count`, `lod_variants`, `format`.
- `checks`: dimensões, normas, texturas, rig, deformação, animação, hitboxes, Godot import, runtime, fps, fidelidade da referência.
- `proof`: screenshots e logs com timestamp, versão, commit e hardware. Status: `conceito`, `gerado`, `rigado`, `integrado`, `validado`, `rejeitado`.

**Só mover para `assets/modelos/<id>/..._rigged.glb` como final** depois do visual do Godot, ações obrigatórias e desempenho validado. Guardar brutos em staging/repositório apropriado sem apagar fontes ou incorporar segredos.

## 5. Critérios de aceitação de personagem controlável
- Fiel à referência, com rosto, proporções, cor da pele, cabelo e roupa consistentes.
- Rig com ossos utilizáveis, sem T-pose em jogo, escala e chão corretos.
- Skeleton3D e animações carregadas no Godot; 3 ataques + esquiva + defesa/especial, se classe exigir.
- Movimento, câmera, lock-on e **troca de controle Rubro ↔ aliado** sem perder estado de HP/energia.
- Golpes combinados em dupla/trio, sem criar quarto personagem.
- Uso coerente de armas, colisão, navegação e habilidade de campo.
- Teste de render em três iluminações (sol, interior e noite), animação de close e distante.
- Save/carregamento de equipe, equipamento e posição.
- Performance medida com 3 personagens e múltiplos inimigos, sem prometer FPS não obtido.
- Aprovação humana do modelo antes de gerar versões caras.

## 6. Plano de implantação do pipeline
**Etapa A — restaurar ferramentas:** localizar Meshy API/saldos sem exibir credenciais, reinstalar/validar Mesh2Motion e Blender CLI, verificar ComfyUI ou alternativa autorizada. Sem executar despesas.
**Etapa B — primeira prova técnica:** gerar **um novo personagem** com referência aprovada, preferencialmente Faelynn, validar mesh -> rig -> clips -> GLB -> Godot. Não iniciar geração sem referência coerente.
**Etapa C — lote inicial de protagonistas:** Rubro e Kael herdados como referência de QA; Faelynn, Gorô e Rokk com silhuetas próprias; Varnek com duas formas.
**Etapa D — treino de combate:** integrar modelos corretos ao sistema de trio e trocar o controle em tempo real.
**Etapa E — expandir:** personagens restantes, bosses e inimigos em lotes por saga, sempre registrando créditos, rejeições e correções.

**Status deste documento:** inventário parcial + plano detalhado de produção, NÃO geração de arquivos GLB neste turno.
