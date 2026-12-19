# ADR 0001 — Backend serverless do marketplace na Sprint 06

Status — **Aprovado**
Data da aprovação — 2026-12-08

Este ADR foi elaborado e aprovado retrospectivamente, após a implementação,
o provisionamento e a validação funcional da infraestrutura. O
[registro da stack 02](../../infrastructure/terraform/stacks/02-backend-stack/readme.md)
documenta 71 recursos criados no provisionamento inicial, a integração do
frontend com o backend real e os testes funcionais aprovados pelo operador.

## Contexto, requisitos e escopo

A Sprint 2 definiu o contrato do marketplace e a divisão do backend entre
catálogo, API de pedidos e processamento assíncrono. A Sprint 06 codificou
essa infraestrutura na root stack `02-backend-stack`, preservando os handlers,
o formato dos eventos e das respostas e o uso do ID token pela SPA. A publicação
do site segue usando os recursos do frontend da Sprint 5.

Uma alteração anterior, autorizada e independente na stack 01 configurou o
CloudFront para redirecionar `www.jsclibar-labs.com.br` para
`https://jsclibar-labs.com.br`. A CloudFront Function responde com HTTP
`301` no evento `viewer-request`, preservando o caminho e os parâmetros
da URL. A origem HTTPS canônica é a usada na integração da SPA com o
backend. [Função de redirecionamento da stack 01](../../infrastructure/terraform/stacks/01-frontend-stack/cloudfront.function.tf)

O escopo é a infraestrutura do backend com DynamoDB e a integração com a SPA
por configuração. Ficam fora do escopo a migração de dados dos ambientes
anteriores, a adoção de recursos do catch-up, o adapter RDS da Sprint 3,
alterações às stacks 00 e 01 e mudanças de contrato ou de pipeline.

## Opções e trade-offs

| Opção | Benefício | Custo |
| --- | --- | --- |
| Root stack dedicada com REST API, Cognito, Lambda, DynamoDB, S3 e SQS | Reproduz o laboratório da Sprint 2 e permite evoluir o backend com state próprio. | Exige coordenar a configuração do frontend e operar a fila, os retries e a DLQ. |
| Unificar frontend e backend em um state | Simplifica o acesso aos valores compartilhados dentro de uma só configuração. | Acopla os ciclos de vida e amplia o impacto de mudanças em qualquer camada. |
| Adotar o adapter RDS existente | Permite consultas relacionais mantendo os handlers HTTP. | Acrescenta PostgreSQL, Proxy, rede privada, gestão de credenciais e operação do schema. |
| Processar pedidos de forma síncrona | Reduz o número de serviços no caminho do pedido. | Aumenta o acoplamento ao tempo de processamento e altera a semântica de aceite assíncrono do contrato. |

## Decisão aprovada

Manter a arquitetura implementada pela `02-backend-stack` em `us-east-1`.
A stack gerencia Cognito, API Gateway REST regional no stage `prod`, três
Lambdas e suas roles, CloudWatch Logs, DynamoDB on-demand com recuperação
point-in-time, bucket privado de imagens, fila SQS padrão e DLQ. As funções
usam `DATA_SOURCE=dynamodb`. Catálogo e processador executam em Node.js 24,
e a API de pedidos em .NET 8.

## Fluxo e contrato

1. A SPA usa o app client público do Cognito para cadastro, confirmação por
   e-mail e login. Envia o ID token em `Authorization: Bearer <token>` e
   usa o access token se o ID token estiver ausente. O
   authorizer do user pool valida o token sem escopos OAuth customizados e a
   integração REST proxy entrega os claims aos handlers. O `sub` identifica
   comprador e vendedor.
2. O catálogo atende `GET /products`, `POST /products`, `PUT /products/{id}`
   e `DELETE /products/{id}`. As operações de edição e remoção verificam o
   vendedor. O DynamoDB guarda as chaves das imagens, e a Lambda emite URLs
   temporárias para upload e leitura no S3 privado.
3. `POST /orders` grava `ORDER#<id>` como `pending`, publica
   `OrderCreated` na SQS e responde `202` após o envio. `GET /orders` e
   `GET /seller/orders` consultam, respectivamente, as compras e vendas do
   usuário. Produtos usam `PRODUCT#<id>` na mesma chave de partição `pk`.
4. O processador faz a baixa do estoque e a transição para `processed` na
   mesma transação DynamoDB. A condição de saldo evita estoque negativo, e
   as condições do pedido protegem contra dupla baixa por reentrega do
   mesmo evento. Se o registro do pedido estiver ausente, o processador
   pode criá-lo diretamente como `processed` na mesma transação da baixa.
   O mapeamento reporta falhas por mensagem, usa lotes de até
   dez, e a fila tem visibilidade de 90 segundos e limite de três
   recebimentos antes da DLQ, cuja retenção é de 14 dias.
5. Os quatro caminhos oferecem `OPTIONS` público via integração `MOCK`.
   As Lambdas HTTP e as respostas padrão 4xx e 5xx do gateway incluem CORS.
   A origem HTTPS da SPA configura também o CORS do bucket de imagens.

## Identidade e permissões

O backend S3 e o provider AWS usam o perfil SSO `jsclibar-labs` para
assumir a role `ResidenciaBackendTerraformProvisioner`. Cada Lambda
assume uma role própria sob `/residencia/runtime/`, com trust para Lambda,
boundary `ResidenciaBackendRuntimeBoundary` e policy específica.

| Identidade | Acesso da aplicação |
| --- | --- |
| Catálogo | Consultar e gravar produtos na tabela, além de ler, gravar e excluir objetos no bucket de imagens. |
| API de pedidos | Consultar e gravar na tabela e enviar mensagens à fila principal. |
| Processador | Receber e excluir mensagens e consultar atributos da fila principal, além das operações por item na tabela que sustentam o processamento transacional. |
| API Gateway | Invocar as duas Lambdas HTTP, com permissões limitadas à API, ao stage, aos métodos e aos caminhos. |

As três roles escrevem no próprio grupo de logs, com retenção de 14 dias, e
emitem telemetria X-Ray. O acesso do navegador às imagens se dá pelas URLs
pré-assinadas emitidas pelo catálogo.

## State e responsabilidades

| Stack | Responsabilidade | State |
| --- | --- | --- |
| 00 | Inicializar o bucket S3 privado, criptografado e versionado para state. | Local, fora do Git. |
| 01 | Hospedar e distribuir a SPA com S3, CloudFront, ACM e Route 53. | Chave própria no bucket da stack 00. |
| 02 | Gerenciar o backend do marketplace. | `residencia-foundation/02-backend-stack.tfstate` no bucket da stack 00, com criptografia e lockfile S3. |

A 02 recebe `allowed_origin` e fornece `marketplace_api_url`,
`cognito_user_pool_id` e `cognito_user_pool_client_id` para o build da SPA
em modo `production`. A integração ocorre por esses valores, sem leitura
do state da 01. O catch-up em CloudFormation tem ciclo de vida separado.
States, planos, variáveis locais e ZIPs de build ficam fora do Git.

## Riscos e recuperação

- A gravação de `pending` e o envio à SQS são duas operações. Uma falha no
  envio pode deixar o pedido pendente, e repetir `POST /orders` gera outro
  identificador. Use logs e o identificador do pedido para reconciliar o
  estado e confirmar a causa. Qualquer reenvio autorizado deve preservar
  o evento e a chave de idempotência originais.
- Reentregas, estoque insuficiente ou falhas de permissão podem levar
  mensagens à DLQ. Correlacione logs, mensagem e pedido, corrija a causa e
  faça redrive somente dos eventos elegíveis. Confirme o status e a baixa
  única após o reprocessamento. Estoque insuficiente exige tratamento de
  negócio antes de uma nova tentativa.
- Em regressão de código ou configuração, identifique o pacote e a
  configuração anteriores compatíveis. Revise a reversão na stack 02,
  preserve a tabela e as filas e repita os testes do contrato. Se a falha
  estiver nos valores usados pela SPA, restaure o build aprovado e confira
  a propagação no CloudFront.
- Em perda de dados, recupere a tabela por point-in-time para uma tabela
  separada, valide o conteúdo e reconcilie pedidos e mensagens antes de
  redirecionar tráfego. Para incidente de state, confirme conta, chave,
  lock e versão S3 e compare o inventário de recursos antes de restaurar.
  Recuperar o state e recuperar os dados da aplicação são procedimentos
  distintos.
- Listagens por `Scan` aumentam o custo de leitura conforme a tabela
  cresce. A compatibilidade futura do runtime .NET 8 e das dependências
  também precisa de revisão a cada atualização de pacote.

## Validações já realizadas

- O operador confirmou que os testes funcionais executados com o frontend
  integrado ao backend real passaram. O registro apresenta o resultado
  agregado, sem detalhar o resultado de cada cenário. [Registro da stack 02](../../infrastructure/terraform/stacks/02-backend-stack/readme.md#provisionamento-e-validações-concluídos)
- A publicação manual foi verificada comparando o HTML, o CSS e o
  JavaScript públicos com o build local em modo `production`. [Registro da publicação](../../infrastructure/terraform/stacks/02-backend-stack/readme.md#provisionamento-e-validações-concluídos)
- Em teste local do ZIP .NET 8, passaram a inicialização, a serialização,
  a criação de pedido e as consultas de comprador e vendedor, com
  endpoints simulados de DynamoDB e SQS. [Validação de compatibilidade](../../infrastructure/terraform/stacks/02-backend-stack/readme.md#compatibilidade-do-net-8)

## Critérios adicionais de aceite

Os critérios abaixo são verificações reproduzíveis. Os registros locais
consultados ainda não trazem resultados individuais para cada cenário em AWS.
O teste local do ZIP cobre somente a execução com as dependências simuladas.

1. A configuração isola os três states, habilita o lockfile da 02 e liga
   a SPA ao backend pelos outputs e pela origem HTTPS.
2. A SPA publicada em modo `production` cadastra, confirma e autentica um
   usuário. Os sete métodos exigem o token. Os quatro preflights aceitam a
   origem configurada e as respostas de erro retornam CORS.
3. Duas contas exercitam o CRUD do catálogo com imagem privada por URL
   pré-assinada. Uma conta recebe `403` ao editar ou excluir produto da outra.
4. A compra responde `202` com `pending` e chega a `processed`. As
   listagens exibem o pedido ao comprador e ao vendedor correspondentes.
   A reentrega do mesmo evento mantém a baixa única.
5. Uma falha isolada no lote provoca retry da mensagem afetada e o
   esgotamento das tentativas encaminha a mensagem à DLQ. A revisão das
   policies confirma os escopos da tabela, objetos, fila, logs e invocação.

## Hipóteses e perguntas abertas

- O volume do laboratório comporta listagens por `Scan`. Qual volume ou
  latência deve disparar a revisão da paginação e dos padrões de acesso?
- O acesso pretendido é definido pelo user pool. A audiência deve passar
  a ser restrita ao app client da SPA?
- Quem assume a triagem da DLQ, a reconciliação de pedidos pendentes e a
  publicação de ZIPs, e qual será a estratégia de atualização do .NET 8?
- Quais evidências de falha controlada e recuperação o residente quer
  preservar junto aos resultados funcionais?

## Referências locais

O enunciado do desafio da Sprint 06 não foi localizado nos arquivos do
repositório. O escopo foi reconstituído a partir do contrato da Sprint 2,
da configuração Terraform e do registro de validação.

- [Contrato e código do backend da Sprint 2](../../backend/README.md)
- [Organização, state e evidências das stacks](../../infrastructure/terraform/stacks/README.md)
- [Implementação e validações registradas da stack 02](../../infrastructure/terraform/stacks/02-backend-stack/readme.md)
- [Policies de acesso da stack](../../infrastructure/terraform/access/)
