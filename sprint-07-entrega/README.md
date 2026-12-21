# Entrega da Sprint 7

Este pacote resume a implementação e as verificações feitas em 21/12/2026.
O diagrama em `evidencias/resumo-sprint-07.svg` reúne os principais resultados
em uma única imagem; `evidencias/validacoes.md` registra o que foi observado.

## Branch e código

- Branch publicada: [`sprint-07`](https://github.com/jsclibar/residencia-trilha-foundation/tree/sprint-07).
- O HCL e os lockfiles estão no diretório `infrastructure/terraform/stacks/`
  (`02-backend-stack` a `05-deploy-stack`).
- Os documentos de permissões ficam em `infrastructure/terraform/access/`.
- O commit da entrega contém o HCL, os lockfiles, os documentos de acesso e
  esta pasta de evidências.

## Perfis e entradas

Use o login SSO autorizado como `source_profile`; os perfis abaixo assumem
roles específicas por `role_arn`. Confirme conta e região antes de cada stack.

| Perfil | Uso |
| --- | --- |
| `residencia-terraform-network` | Somente a stack 03 de rede. |
| `residencia-terraform-data` | Stack 04; recebe a rede exportada da 03. |
| `residencia-terraform-backend` | Stack 02 e seus recursos de aplicação. |
| `residencia-terraform-deploy` | Stack 05 e permissões de publicação. |

Entradas locais ignoradas pelo Git:

- 04: `network.auto.tfvars.json` vindo do output `private_network` da 03 e
  `database.auto.tfvars.json` com versão/classe e snapshot.
- 02: `network.auto.tfvars.json` e `persistencia.auto.tfvars.json` com o output
  `backend_database` da 04. A segunda ativa o modo RDS; sem ela o padrão é
  DynamoDB.
- 05: ARNs da 01/02, provedor OIDC existente e boundaries desta conta.

Não copie esses arquivos locais para a entrega: o output do banco contém o ARN
do secret e os arquivos variáveis estão ignorados.

## Ordem de execução

1. Validar perfis/conta; conferir backend e chave exclusiva de cada state.
2. `03-network-stack`: criar VPC privada, subnets em duas AZs, regras de SG e
   endpoints; exportar `private_network` para a 04.
3. `04-data-stack`: criar PostgreSQL, Proxy e função auxiliar; aguardar target
   `AVAILABLE`; executar `migrate` e `check` na função de schema.
4. `02-backend-stack`: validar fluxo inicialmente em DynamoDB/VPC; para o corte,
   exportar `backend_database`, revisar plano e aplicar a troca para RDS.
5. `05-deploy-stack`: reutilizar o OIDC existente e criar as duas roles de
   publicação; atualizar variáveis do fork e executar ambos workflows.
6. Gerar `terraform plan -detailed-exitcode` nas quatro stacks; resultado 0
   indica configuração convergida.

## Custo indicativo

Estimativa de referência para `us-east-1`, 730 horas/mês, sem Free Tier,
tráfego baixo e sem impostos:

| Recurso | Estimativa mensal |
| --- | ---: |
| RDS PostgreSQL `db.t4g.micro` Single-AZ | ~US$ 11,68 |
| 20 GiB gp3 | ~US$ 2,30 |
| RDS Proxy (2 vCPU, preço de referência US$ 0,015/vCPU-h) | ~US$ 21,90 |
| Dois endpoints Interface em duas AZs (4 ENIs, US$ 0,01/ENI-h) | ~US$ 29,20 |
| **Subtotal base aproximado** | **~US$ 65,08/mês** |

O subtotal não inclui dados processados nos endpoints, tráfego, snapshots
manuais/finais além da franquia de backup, Lambda, SQS, logs, API Gateway,
DynamoDB, CloudFront/S3 ou recursos anteriores. Endpoints Gateway de S3 e
DynamoDB não têm taxa horária. Os valores variam; confirme no
[AWS Pricing Calculator para RDS](https://calculator.aws/) e nas páginas de
[RDS Proxy](https://aws.amazon.com/rds/proxy/pricing/) e
[PrivateLink](https://aws.amazon.com/privatelink/pricing/).

## Plano de limpeza

1. Pausar compras e publicações; conferir fila e DLQ.
2. Se for voltar a DynamoDB, revisar/aplicar `backend_database = null` na 02 e
   aguardar as três Lambdas. Só depois, remover a entrada da VPC se desejado,
   mantendo permissões de ENI até confirmar que as interfaces foram liberadas.
3. Na 04, desativar proteção contra exclusão numa atualização revisada. Guardar
   o snapshot final se precisar dele; snapshots mantidos seguem cobrados.
4. Remover a 04 antes da 03. A 03 só pode sair depois que Proxy/banco e as
   Lambdas deixarem de depender da VPC. Remover a 05 depois de retirar as
   variáveis dos workflows; preservar o OIDC compartilhado.
5. Não remover o backend remoto enquanto existirem states que dependem dele.
   Não usar `destroy` sem revisar cada plano e destino.

## Conteúdo excluído

Este pacote não inclui states, planos binários, credenciais, arquivos locais de
variáveis, ZIPs nem payloads de autenticação. As execuções Actions estão
linkadas em `evidencias/validacoes.md`.
