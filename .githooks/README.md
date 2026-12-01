# Hooks de validação de commit

Hooks versionados em `.githooks/`. O Git **não** liga isso sozinho no clone.

```bash
bash tools/instalar_hooks.sh
```

Isso aponta `core.hooksPath` para esta pasta e marca os scripts como executáveis.

## O que cada hook faz

| Hook | Quando | Recusa se |
|---|---|---|
| `commit-msg` | `git commit` | assunto vazio, < 10 chars, > 120 chars, ou genérico (`wip`, `fix`, `update`…) |
| `pre-commit` | `git commit` | `.env` / `.pem` / `tools/mesh2motion-app/`, arquivo > 80 MB, padrão de chave no diff |

Não exige Conventional Commits (`feat:`, `fix:`). As mensagens deste repo são narrativas.

## No GitHub

`.github/workflows/validar-commits.yml` roda a mesma regra de assunto em push e pull request. Hook local não protege quem commita pela UI do GitHub; a Action cobre esse buraco.

## Bypass consciente

```bash
git commit --no-verify -m "…"
```

Use só com motivo escrito no corpo. A Action no remoto ainda pode reprovar o push/PR.
