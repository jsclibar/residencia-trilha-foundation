# Root stacks · Sprints 5 a 7

- `00-remote-backend-stack`: bucket privado, criptografado e versionado para o state.
  Usa state local para não depender do bucket que cria.
- `01-frontend-stack`: nova camada web do laboratório. Usa o bucket anterior,
  locking nativo e a chave remota definida em `backend.tf`.
- `02-backend-stack`: API, autenticação, eventos e persistência da Sprint 6.
- `03-network-stack`: VPC, subnets privadas, security groups e quatro endpoints.
- `04-data-stack`: PostgreSQL privado, RDS Proxy e Lambda de schema.
- `05-deploy-stack`: identidade OIDC e duas roles de publicação.

## Sprint 7 · preparação

As policies de provisionamento ficam em [access](../access/). O
administrador cria as três roles com a trust da origem autorizada e associa
`network-permissions-policy.json`, `data-permissions-policy.json` e
`deploy-permissions-policy.json` às roles correspondentes. Associe também `data-iam-permissions-policy.json`
à role de dados para gerenciar as duas roles de serviço. Crie as policies
gerenciadas de boundary com os nomes abaixo e informe seus ARNs nas variáveis
da 04 e da 05:

| Boundary gerenciada | Documento |
| --- | --- |
| `ResidenciaDataProxyBoundary` | `data-proxy-boundary.json` |
| `ResidenciaDataSchemaBoundary` | `data-schema-boundary.json` |
| `ResidenciaFrontendPublicationBoundary` | `frontend-publication-boundary.json` |
| `ResidenciaBackendPublicationBoundary` | `backend-publication-boundary.json` |

A boundary do frontend aponta para o bucket e a distribuição da 01 deste
laboratório. Confira esses destinos antes de reutilizá-la em outro ambiente. Para o modo RDS da 02, o administrador revisa e atualiza as policies de
provisionamento e boundary da 02 com os documentos de referência em `access`.
Os perfis locais `residencia-terraform-network`, `residencia-terraform-data` e
`residencia-terraform-deploy` usam os ARNs criados e o `source_profile`
autorizado. Verifique cada perfil com `aws sts get-caller-identity`.

### Dependências e reversão

- A 03 entrega `private_network` para a 04. Depois de aplicar a rede e sempre
  que os IDs mudarem, rode na raiz com o perfil de rede configurado:

  ```bash
  terraform -chdir=infrastructure/terraform/stacks/03-network-stack output -json private_network \
    | jq -e '{network: .}' \
    > infrastructure/terraform/stacks/04-data-stack/network.auto.tfvars.json
  ```

  A 04 recebe os IDs pelo arquivo local, que está no `.gitignore`. O perfil de
  dados usa seu próprio state.
- Na raiz, `bash backend/package.sh` compila as Lambdas e o schema.
  `bash infrastructure/terraform/stacks/04-data-stack/package.sh` empacota o
  schema em `build/schema.zip` da 04. Depois de provisionar a 04, aguarde
  o destino do Proxy ficar disponível e use a função de schema para executar
  `migrate` e `check`.
- O banco da 04 é Single-AZ, classe `db.t4g.micro`, com 20 GiB `gp3`
  criptografados e backups automáticos por sete dias. Registre no arquivo local
  `database.auto.tfvars.json` uma versão PostgreSQL 16 disponível na região e
  um nome livre para o snapshot final. A proteção contra exclusão fica ativa.
  Para a remoção revisada, desative a proteção em uma atualização separada e
  mantenha o snapshot final. Instância, armazenamento, backups e snapshots
  podem gerar cobrança. O Proxy tem cobrança própria.
- A 02 usa DynamoDB por padrão. Passe `app_subnets` e `app_sg` da 03 para
  `lambda_network` na 02 para validar as funções dentro da VPC antes do corte.
  Para optar pelo PostgreSQL, pause novas compras, confira a fila e a DLQ e
  passe o output `backend_database` da 04 para a variável de mesmo nome na 02.
  Revise um plano separado e aguarde as três atualizações antes de retomar
  compras.
- A 05 usa os destinos existentes da 01 e da 02. Confirme o ARN do provedor OIDC
  da conta antes de preencher `existing_oidc_provider_arn`. Quando criado e
  gerenciado pela 05, o ciclo de vida dele pertence à stack. Se passar a ser
  compartilhado, transfira a gestão antes de remover a 05.
- Para voltar ao DynamoDB, passe `backend_database = null`. As funções
  permanecem na VPC se `lambda_network` estiver preenchida. Para retirar
  as funções da VPC, limpe `lambda_network` e use
  `retain_database_eni_permissions = true` na primeira atualização. Depois de
  confirmar a liberação das interfaces, volte a variável para `false`. As
  gravações em PostgreSQL exigem uma decisão de retenção ou migração.
- Para reverter todas as adições, pause a publicação e retire a 05 preservando
  OIDC compartilhado. Desconecte a 02, preserve o snapshot final da 04 e
  retire a 04 antes da 03. O snapshot, os endpoints Interface do SQS e do
  Secrets Manager, a instância e o Proxy podem gerar cobrança enquanto existirem.

As pastas antigas `03-data-stack` e `04-deploy-stack` pertencem ao roteiro
anterior. O [catch-up](../../catch-up/README.md) usa CloudFormation.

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
