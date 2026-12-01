# ATENÇÃO — IMAGENS DA PASTA `REFERENCIAL`

Algumas imagens existentes na pasta **`referencial`** são imagens de personagens.

Essas imagens devem ser tratadas **APENAS COMO REFERÊNCIA VISUAL**.

## NÃO FAÇA ISTO

Não envie diretamente essas imagens para o Meshy como entrada para gerar o modelo 3D.

Elas podem possuir:

- poses inadequadas;
- perspectiva;
- cenário;
- iluminação;
- composição artística;
- braços junto ao corpo;
- partes ocultas;
- ângulos inadequados para reconstrução 3D.

Portanto:

**imagem de referência ≠ imagem de entrada do Meshy.**

---

# PIPELINE CORRETO

Para cada personagem encontrado nas referências:

### 1. Analisar a referência

Use a imagem apenas para compreender:

- rosto;
- cabelo;
- cor de cabelo;
- olhos;
- pele;
- roupa;
- acessórios;
- proporções;
- identidade visual;
- estilo anime;
- silhueta;
- características únicas.

### 2. Criar primeiro uma referência própria em T-pose

Antes de gerar qualquer modelo 3D, produza uma imagem limpa do personagem em:

- **T-pose real**;
- corpo inteiro;
- vista frontal;
- personagem centralizado;
- braços totalmente abertos;
- pernas visíveis;
- pés visíveis;
- mãos visíveis;
- proporções corretas;
- fundo simples/neutro;
- sem cenário;
- sem objetos cobrindo o corpo;
- sem perspectiva exagerada.

Essa nova imagem deve preservar a aparência do personagem da referência, mas convertê-lo para uma **character reference sheet adequada para modelagem 3D**.

Quando útil, também podem ser produzidas vistas adicionais:

- frontal;
- lateral;
- traseira.

Mas a principal entrada deve ser uma T-pose limpa e consistente.

---

# 3. SOMENTE DEPOIS USAR O MESHY

O **Meshy deve receber a T-pose preparada**, e NÃO a arte original da pasta de referências.

Fluxo obrigatório:

**imagem original de referência  
→ análise visual  
→ criação da versão limpa em T-pose  
→ validação visual  
→ T-pose enviada ao Meshy  
→ modelo 3D  
→ rig/animações  
→ integração no jogo**

---

# CONSISTÊNCIA VISUAL

Ao transformar as referências em T-pose, mantenha o mesmo padrão visual anime já aprovado para o protagonista.

Não copie defeitos da imagem de referência.

A referência serve para preservar a **identidade do personagem**, enquanto a T-pose deve ser preparada especificamente para produzir um modelo 3D utilizável no jogo.

---

# REGRA FINAL

Sempre que encontrar uma imagem de personagem dentro da pasta `referencial`, considere:

> **Esta imagem serve para eu entender como o personagem deve parecer. Ela NÃO é automaticamente o arquivo que deve ser enviado ao Meshy. Primeiro devo reconstruir esse personagem em uma T-pose limpa e adequada para modelagem 3D.**

Não pule essa etapa.