# Evidências e verificações — Sprint 7

Data dos checks ao vivo: 21/12/2026. O material omite conta, ARNs de secret,
tokens, e-mail e credenciais. Os registros de testes são temporários; nenhuma
senha ou conteúdo de secret foi lido.

## Rede privada

- VPC disponível, CIDR `10.40.0.0/24`, sem endereço público por padrão.
- Duas subnets disponíveis, `10.40.0.0/26` e `10.40.0.64/26`, em AZs distintas;
  ambas com `MapPublicIpOnLaunch=false`.
- Stack 03 gerencia dois endpoints Gateway (S3 e DynamoDB) e dois Interface
  (SQS e Secrets Manager), todos disponíveis. Os Gateway estão associados à
  route table privada; os Interface usam DNS privado.
- A configuração mantém a rede sem rota para Internet Gateway ou NAT Gateway.

## PostgreSQL e schema

- Proxy `residencia-f07-marketplace`: `available`.
- Target do banco: `AVAILABLE`.
- Invocação read-only da função schema com `action=check`: HTTP 200 e
  `{"ok":true,"action":"check","schema":"001_marketplace"}`.
- Migração `migrate` e validação `check` já haviam sido executadas antes do
  corte; a consulta final `check` foi repetida para esta entrega.

## Fluxos da aplicação nos dois backends

Os dois testes ponta a ponta usaram registros temporários e verificaram o
status pela API, o processamento assíncrono e o estoque. O usuário Cognito de
teste foi removido. O pedido e produto do último teste permanecem no RDS para
inspeção; não foram copiados os registros antigos do DynamoDB.

| Backend durante o teste | Fluxo observado | Pedido | Estoque |
| --- | --- | --- | --- |
| DynamoDB (antes do corte) | produto, upload/leitura de imagem, compra e processamento | `pending` → `processed` | 5 → 3 |
| RDS (após o corte) | produto, upload/leitura de imagem, compra e processamento | `pending` → `processed` | 5 → 3 |

Após o teste RDS, `ApproximateNumberOfMessages`,
`ApproximateNumberOfMessagesNotVisible` e `ApproximateNumberOfMessagesDelayed`
estavam em `0` na fila principal e na DLQ.

## Deploys no fork

- Frontend: [workflow run 50802402173](https://github.com/jsclibar/residencia-trilha-foundation/actions/runs/50802402173) — sucesso.
- Backend: [workflow run 50802402019](https://github.com/jsclibar/residencia-trilha-foundation/actions/runs/50802402019) — sucesso, incluindo build/teste e atualização das três Lambdas.

## Planos finais

Verificações com `terraform plan -detailed-exitcode -no-color` em 21/12/2026.
As quatro stacks retornaram código `0` e `No changes. Your infrastructure
matches the configuration.` Nenhum plano binário foi incluído.

| Stack | Perfil | Resultado |
| --- | --- | --- |
| 02 — backend | `residencia-terraform-backend` | Sem mudanças |
| 03 — network | `residencia-terraform-network` | Sem mudanças |
| 04 — data | `residencia-terraform-data` | Sem mudanças |
| 05 — deploy | `residencia-terraform-deploy` | Sem mudanças |

## Limite da entrega

A branch `sprint-07` existe apenas localmente e as mudanças continuam sem
commit. Os links dos workflows apontam para o fork; o link da branch com o HCL
só poderá ser preenchido depois de publicar os commits no fork.
