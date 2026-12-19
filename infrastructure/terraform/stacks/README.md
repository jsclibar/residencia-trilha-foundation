# Root stacks · Sprints 5 a 7

- `00-remote-backend-stack`: bucket privado, criptografado e versionado para o state.
  Usa state local para não depender do bucket que cria.
- `01-frontend-stack`: nova camada web do laboratório. Usa o bucket anterior,
  locking nativo e a chave remota definida em `backend.tf`.
- `02-backend-stack`: API, autenticação, eventos e persistência da Sprint 6.
- `03-data-stack`: rede privada, PostgreSQL e Proxy da Sprint 7.
- `04-deploy-stack`: identidade OIDC e permissões de deploy da Sprint 7.

As pastas 02, 03 e 04 começam só com `.gitkeep`. Crie os arquivos pelo roteiro
da sprint correspondente e use uma chave de state por stack.
O [catch-up](../../catch-up/README.md) usa CloudFormation e não preenche
as pastas dos exercícios.

Na 00 e na 01, os arquivos contêm apenas comentários. Preencha cada arquivo pelos trechos
da Sprint 5 no App, começando por versions.tf antes do init. Use um único provider
AWS por stack, na mesma conta, em us-east-1. O roteiro principal tem valores
literais; variables.tf fica reservado para o opcional 1.
Não há imports, providers ou recursos ativos nesta base. Complete também o
backend.tf antes do init da frontend stack.

Consulte [o guia da Sprint 5](../README.md) para a lista dos arquivos, a ordem
de execução e os cuidados com os dois states.

## Laboratório de recuperação

- [`99-tfstate-test`](99-tfstate-test/README.md) — simule a perda de um vínculo no
  state, restaure uma versão anterior no S3 e compare os planos do Terraform.
