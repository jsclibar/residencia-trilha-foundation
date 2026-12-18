# IAM do laboratório

Escolha o guia pela identidade que vai assumir a role:

| Quem assume | Guia | Para quê |
| --- | --- | --- |
| GitHub Actions via OIDC | [Sprint 4 · deploy](github-actions/README.md) | Publicar o frontend ou atualizar o código das Lambdas. |
| Operador via perfil AWS | [Sprint 5 · frontend](terraform/README.md) | Provisionar o bucket de state e a camada web. |
| Operador via perfil AWS | [Sprint 6 · backend](terraform/backend.md) | Provisionar a API, as funções e os recursos do backend. |

Os arquivos `trust-policy.json` de cada pasta têm origens diferentes. Use os
JSONs da pasta indicada no guia. Os workflows continuam em `.github/workflows/`.

Para executar os testes locais na raiz do repositório:

```bash
node --test infrastructure/iam/tests/*.test.mjs
```

Os testes com `AWS_VALIDATION_PROFILE` consultam a AWS. O teste de
[provisionamento do backend](terraform/backend.md) cria recursos de laboratório
e exige execução explícita com `--run`.
