# Stack de backend da Sprint 2

A stack recria o backend do marketplace em `us-east-1`, na conta
`637423180547`. A API Gateway REST usa um endpoint regional e um stage
`prod`, com tracing ativo no stage e nas três funções Lambda.

## Provisionamento e validações concluídos

O provisionamento inicial criou 71 recursos, com zero alterações e zero
destruições.

| Serviço | Recursos Terraform |
| --- | ---: |
| API Gateway | 41 |
| Lambda | 11 |
| IAM | 6 |
| CloudWatch Logs | 3 |
| Cognito | 2 |
| DynamoDB | 1 |
| S3 | 5 |
| SQS | 2 |
| Total | 71 |

O frontend foi integrado ao backend real. O operador confirmou que os testes
funcionais executados passaram. A publicação manual também foi verificada
comparando o HTML, o CSS e o JavaScript públicos com o build local em modo
`production`.

## Arquitetura

- A SPA usa um app client público do Cognito, com cadastro e confirmação por
  e-mail, autenticação SRP e renovação de sessão.
- O catálogo lê e grava produtos na tabela DynamoDB, com chave de partição
  `pk` do tipo string e recuperação point-in-time. A Lambda gera URLs
  pré-assinadas para leitura e upload de imagens no bucket S3 privado.
- A API de pedidos grava o pedido como `pending` e publica um evento na fila
  SQS. O processador recebe lotes de até 10 mensagens e confirma o pedido
  como `processed` na mesma transação DynamoDB que reduz o estoque.
  `ReportBatchItemFailures` identifica as mensagens a repetir. A fila tem
  visibilidade de 90 segundos e preserva o limite de três recebimentos da
  Sprint 2. A DLQ retém mensagens por 14 dias.
- Cada função usa sua própria role com trust para Lambda, path
  `/residencia/runtime/`, a boundary `ResidenciaBackendRuntimeBoundary` e uma
  policy inline limitada à sua responsabilidade. Os grupos de logs são criados
  pelo Terraform antes das funções e mantêm os eventos por 14 dias.

## Contrato HTTP

| Método | Caminho | Lambda |
| --- | --- | --- |
| GET | `/products` | `catalog_api` |
| POST | `/products` | `catalog_api` |
| PUT | `/products/{id}` | `catalog_api` |
| DELETE | `/products/{id}` | `catalog_api` |
| POST | `/orders` | `order_api` |
| GET | `/orders` | `order_api` |
| GET | `/seller/orders` | `order_api` |

Os sete métodos usam o authorizer `COGNITO_USER_POOLS`, com o ID token no
cabeçalho `Authorization` e sem escopos OAuth. As integrações `AWS_PROXY`
preservam o evento REST e os claims usados pelos handlers. As permissões de
invocação são limitadas à API, ao stage, aos métodos e aos caminhos.

Os quatro caminhos têm `OPTIONS` público, respondido por uma integração
`MOCK`. As Lambdas devolvem CORS nas respostas do proxy. O API Gateway
define CORS também em `DEFAULT_4XX` e `DEFAULT_5XX`. O deployment é recriado
quando muda a configuração do contrato, e o stage aponta para o novo
snapshot antes que o antigo seja removido.

## Variáveis e integração do frontend

`allowed_origin` é uma string obrigatória que recebe a origem HTTPS sem
caminho ou barra final. O `terraform.tfvars` local usa
`https://jsclibar-labs.com.br`, domínio canônico do frontend. Esse valor
alimenta o CORS da API, das Lambdas HTTP e do bucket de imagens.

Após provisionar, configure `VITE_APP_MODE=production` e use os outputs
da stack na configuração de build da SPA.

| Output Terraform | Variável do frontend |
| --- | --- |
| `marketplace_api_url` | `VITE_API_URL` |
| `cognito_user_pool_id` | `VITE_COGNITO_USER_POOL_ID` |
| `cognito_user_pool_client_id` | `VITE_COGNITO_CLIENT_ID` |

## Publicação manual do frontend

A stack 01 já fornece o bucket privado do frontend e sua distribuição
CloudFront. Execute os comandos da raiz do repositório. Leia somente os
outputs necessários das stacks já inicializadas.

```sh
backend_stack=infrastructure/terraform/stacks/02-backend-stack
frontend_stack=infrastructure/terraform/stacks/01-frontend-stack

terraform -chdir="$backend_stack" output -raw marketplace_api_url
terraform -chdir="$backend_stack" output -raw cognito_user_pool_id
terraform -chdir="$backend_stack" output -raw cognito_user_pool_client_id
```

Configure `site/.env.production.local` com os outputs mapeados acima,
`VITE_APP_MODE=production` e `VITE_AWS_REGION=us-east-1`. Quando for
necessário gerar um novo build, execute `npm --prefix site ci` e
`npm --prefix site run build`. Se o build aprovado já estiver em `site/dist/`,
use esses arquivos.

Antes de publicar, confirme que a identidade corresponde à conta
`637423180547` e que os outputs da stack 01 apontam para o frontend esperado.

```sh
aws sts get-caller-identity --profile jsclibar-labs
bucket=$(terraform -chdir="$frontend_stack" output -raw frontend_s3_bucket_id)
distribution_id=$(terraform -chdir="$frontend_stack" output -raw frontend_cloudfront_distribution_id)
aws s3 sync site/dist/ "s3://$bucket/" --dryrun --cache-control no-cache --profile jsclibar-labs
```

Depois de revisar o dry run, sincronize os arquivos e aguarde a invalidação.
O sync atualiza os caminhos correspondentes ao build e preserva os objetos
que não estão em `site/dist/`.

```sh
aws s3 sync site/dist/ "s3://$bucket/" --cache-control no-cache --profile jsclibar-labs
invalidation_id=$(aws cloudfront create-invalidation --distribution-id "$distribution_id" \
  --paths '/*' --profile jsclibar-labs --query 'Invalidation.Id' --output text)
aws cloudfront wait invalidation-completed --distribution-id "$distribution_id" \
  --id "$invalidation_id" --profile jsclibar-labs
```

Confira o selo `Production · AWS` no domínio canônico e teste a sessão Cognito
e uma chamada à API. A publicação manual usa a AWS CLI e os recursos da stack
01, sem depender de CI/CD.

## Empacotamento e validação local

A partir do diretório da stack 02, execute `./package.sh` quando precisar
gerar novos ZIPs. O script usa Bash, Node.js 24 ou superior, npm, um SDK .NET
capaz de compilar para `net8.0`, `tar`, `zip` e `unzip`.

O script copia os projetos para uma área temporária sob `build/`. Executa
`npm ci` e o build existente nos dois projetos Node.js, gerando `index.mjs`
na raiz de cada ZIP. Publica o projeto de pedidos para `net8.0` e
`linux-arm64`, com o runtime fornecido pelo Lambda. Verifica a sintaxe dos
bundles Node, a presença dos arquivos .NET esperados e a integridade dos ZIPs.
Grava os resultados em
`dist/catalog-api.zip`, `dist/order-api.zip` e `dist/order-processor.zip` e
remove a área temporária.

Cada Lambda lê o ZIP local por `filename` e usa `source_code_hash` para
detectar mudanças no pacote local. Preserve os mesmos ZIPs entre a revisão
do plano e o eventual provisionamento. Versione os arquivos `.tf`,
`.terraform.lock.hcl`, `package.sh` e este README. O `.gitignore` raiz já
cobre `build/`, `dist/`, `.terraform/`, state local, planos `*.tfplan` e
`terraform.tfvars`.

```sh
terraform fmt -check -diff
terraform validate
bash -n package.sh
```

Em um checkout novo, `terraform init -backend=false` instala o provider
para validação local sem inicializar o backend remoto.

### Compatibilidade do .NET 8

O runtime `dotnet8` foi mantido para reproduzir a Sprint 2. O restore do
artefato publicado resolveu `System.IO.Hashing 11.0.0` via `AWSSDK.Core`.
O aviso de suporte foi mantido. O ZIP existente foi testado sem recompilar
na imagem oficial `public.ecr.aws/lambda/dotnet:8`, em `linux/arm64`, com o
Runtime Interface Emulator. A inicialização, a serialização, a criação de
pedido e as consultas de comprador e vendedor passaram. DynamoDB e SQS
foram exercitados com endpoints locais simulados e credenciais fictícias.
Consulte a [política de runtimes](https://docs.aws.amazon.com/lambda/latest/dg/runtime-support-policy.html)
e a [nota do SDK](https://docs.aws.amazon.com/sdk-for-net/v4/developer-guide/net-dg-target-updates.html).

## State, identidade e provisionamento

O backend S3 usa o bucket `residencia-foundation-state-files-637423180547` da
stack 00, a chave `residencia-foundation/02-backend-stack.tfstate`, criptografia
e o lockfile S3 `residencia-foundation/02-backend-stack.tfstate.tflock`. O
state da stack 01 pertence a outra configuração e não participa da
inicialização desta stack.

O backend S3 e o provider AWS usam o perfil SSO `jsclibar-labs` para
assumir a role `ResidenciaBackendTerraformProvisioner`. A sequência abaixo
se aplica após aprovação para preparar o plano remoto.

1. Abra a sessão com `aws sso login --profile jsclibar-labs`. Confirme a
   conta `637423180547` com `aws sts get-caller-identity --profile jsclibar-labs`.
   Para verificar a role de provisionamento, execute
   `aws sts assume-role --profile jsclibar-labs --role-arn arn:aws:iam::637423180547:role/ResidenciaBackendTerraformProvisioner --role-session-name residencia-verificacao --query AssumedRoleUser.Arn --output text`.
2. Revise as permissões efetivas da sessão para o state, o lockfile e o
   gerenciamento dos recursos. Confira os pontos de revisão abaixo.
3. Execute `terraform init -reconfigure` neste diretório para carregar a
   configuração de autenticação do backend. Execute `terraform validate` e
   `terraform plan` após o build.
4. Revise o plano textual, em especial os escopos das policies, as permissões
   de invocação, o deployment e a fila associada ao processador. O
   `terraform apply` depende de aprovação explícita após essa revisão.
5. Após o provisionamento aprovado, configure o frontend com os outputs e
   teste autenticação, os quatro preflights, CORS nas falhas do gateway, CRUD
   com imagem, pedido de `pending` a `processed`, baixa única de estoque e
   consultas de comprador e vendedor.

Em caso de `AccessDenied`, registre a operação, a ação IAM, o ARN e a condição
relevante. Encaminhe ao administrador somente o ajuste necessário para a
role de provisionamento. Use sempre a identidade confirmada no passo 1.

## IAM aplicado

O administrador aplicou as correções da policy de provisionamento em
[backend-permissions-policy.json](../../access/backend-permissions-policy.json):

- `CreateResidenciaUserPoolWithRequiredTags` autoriza
  `cognito-idp:CreateUserPool` em `us-east-1` com as tags padrão exigidas.
  O gerenciamento de pools existentes continua restrito por ARN.
- `TagResidenciaEventSourceMappings` e `ReadResidenciaEventSourceMappingTags`
  autorizam aplicar e ler as tags do vínculo SQS → Lambda no ARN de
  `event-source-mapping`, com as condições de tag aprovadas.
- A existência de `AWSServiceRoleForAPIGateway` foi confirmada pelo
  administrador. A role de provisionamento e a Permissions Boundary
  continuam com responsabilidades distintas.

## Melhorias futuras para revisão

- Restringir a audiência do authorizer ao app client da SPA, se esse passar
  a ser o contrato de acesso da API.
- Avaliar proteção contra exclusão no DynamoDB e no Cognito.
- Definir quem publica ZIPs das Lambdas, preservando o hash do artefato
  validado e avaliando a detecção de mudanças de código feitas fora do
  Terraform.
- Avaliar restore NuGet bloqueado e planejar a migração do runtime .NET 8.
- Avaliar um perfil de consulta somente leitura para o AWS MCP e fixar
  versões testadas dos componentes dos MCPs.
- Revisar a paginação das listagens e a confiabilidade da publicação de
  eventos após gravar pedidos, em uma mudança própria da aplicação.
- Se houver redeployments recorrentes sem alteração do contrato, revisar
  quais campos precisam entrar no hash do deployment.
