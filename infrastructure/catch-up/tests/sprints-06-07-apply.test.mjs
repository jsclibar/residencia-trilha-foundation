import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { copyFileSync, cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import test from 'node:test';
import { fileURLToPath } from 'node:url';

for (const sprint of ['06', '07']) test(`${sprint} publica com a API criada; apenas 07 le outputs da stack 03`, () => {
  const root = mkdtempSync(join(tmpdir(), `catchup-s${sprint}-apply-`));
  const original = fileURLToPath(new URL('../', import.meta.url));
  const scripts = join(root, 'infrastructure', 'catch-up');
  const bin = join(root, 'bin');
  const trace = join(root, 'trace');
  const executable = (path, script) => writeFileSync(path, '#!/bin/sh\n' + script, { mode: 0o700 });
  try {
    mkdirSync(scripts, { recursive: true });
    mkdirSync(bin);
    mkdirSync(join(root, 'backend'));
    cpSync(join(original, 'baselines'), join(scripts, 'baselines'), { recursive: true });
    cpSync(join(original, 'components'), join(scripts, 'components'), { recursive: true });
    for (const file of ['bootstrap.sh', 'repository-variables.mjs']) copyFileSync(join(original, file), join(scripts, file));
    executable(join(root, 'backend', 'package.sh'), 'exit 0\n');
    for (const command of ['dotnet', 'zip', 'sam', 'sleep']) executable(join(bin, command), 'exit 0\n');
    executable(join(bin, 'terraform'), `echo "terraform $*" >> "$TRACE"
case "$*" in
  -chdir=*/03-data-stack" output -json backend_database") echo "$DB_OUTPUT" ;;
  *) exit 99 ;;
esac
`);
    executable(join(bin, 'gh'), 'echo github >> "$TRACE"; exit 1\n');
    executable(join(bin, 'node'), `if [ "$1" = -p ]; then echo 24; else exec "$REAL_NODE" "$@"; fi
`);
    executable(join(bin, 'npm'), `printf 'npm %s: %s %s\n' "$*" "\${VITE_APP_MODE:-}" "\${VITE_API_URL:-}" >> "$TRACE"
`);
    executable(join(bin, 'aws'), `case "$1 $2" in
  'sts get-caller-identity') echo 123456789012 ;;
  'rds describe-db-proxies') echo '{"DBProxies":[{"DBProxyName":"lab-proxy","Endpoint":"lab.proxy.example","EngineFamily":"POSTGRESQL","Status":"available","Auth":[{"SecretArn":"arn:aws:secretsmanager:us-east-1:123456789012:secret:lab"}]}]}' ;;
  'rds describe-db-proxy-targets') echo "{\\"Targets\\":[{\\"TargetHealth\\":{\\"State\\":\\"$HEALTH\\"}}]}" ;;
  'iam list-open-id-connect-providers') echo arn:aws:iam::123456789012:oidc-provider/token.actions.githubusercontent.com ;;
  'iam get-open-id-connect-provider') echo True ;;
  'cloudformation describe-stack-resource') echo None ;;
  'cloudformation describe-stack-events') exit 0 ;;
  'cloudformation describe-stacks')
    case "$*" in
      *'.Tags'*)
        if [ "$LEGACY" = yes ] && [ "$4" = lab-check-s07-marketplace-backend ]; then
          printf 'ManagedBy\tresidencia-catch-up\nBaseline\tready-for-sprint-07\nComponent\tmarketplace-backend\n'
        else printf 'Stack with id %s does not exist\n' "$4" >&2; exit 254; fi ;;
      *'DatabaseProxyName'*) echo old-proxy ;;
      *'DatabaseProxyEndpoint'*) echo None ;;
      *'FrontendUrl'*) echo https://frontend.example.org ;;
      *'FrontendBucketName'*) echo web-bucket ;;
      *'CloudFrontDistributionId'*) echo EDISTRIBUTION ;;
      *'ApiUrl'*) echo https://api.example.org/prod ;;
      *'UserPoolClientId'*) echo application-id ;;
      *'UserPoolId'*) echo us-east-1_pool ;;
      *'CatalogFunctionName'*) echo catalog ;;
      *'OrderApiFunctionName'*) echo orders ;;
      *'OrderProcessorFunctionName'*) echo processor ;;
      *'FrontendDeployRoleArn'*) echo frontend-role ;;
      *'BackendDeployRoleArn'*) echo backend-role ;;
      *'StateBucketName'*) echo state-bucket ;;
      *'StateBucketRegion'*) echo us-east-1 ;;
      *'StateKey'*) echo residencia-foundation/02-backend-stack.tfstate ;;
      *'StackStatus'*) echo CREATE_COMPLETE ;;
      *) exit 99 ;;
    esac ;;
  'cloudformation deploy'|'cloudformation package') printf '%s\n' "$*" >> "$TRACE" ;;
  's3api head-bucket') exit 0 ;;
  's3api get-bucket-location') echo None ;;
  's3 sync'|'s3 cp'|'cloudfront wait') exit 0 ;;
  'cloudfront create-invalidation') echo IINVALIDATION ;;
  *) printf 'Unexpected command: %s\n' "$*" >&2; exit 99 ;;
esac
`);
    const run = (overrides = {}) => execFileSync('bash', [join(scripts, 'bootstrap.sh'), 'apply', `ready-for-sprint-${sprint}`], {
      encoding: 'utf8', cwd: root, timeout: 15000, stdio: ['ignore','pipe','pipe'],
      env: {
        PATH: bin + ':' + process.env.PATH, TRACE: trace, REAL_NODE: process.execPath,
        CATCH_UP_EXPECTED_ACCOUNT_ID: '123456789012', CATCH_UP_STACK_PREFIX: 'lab-check',
        CATCH_UP_GITHUB_REPO: 'lab-owner/foundation',
        DB_OUTPUT: JSON.stringify({subnets:['subnet-aaaa1111','subnet-bbbb2222'],sg:'sg-abcdef01',host:'lab.proxy.example',secret_arn:'arn:aws:secretsmanager:us-east-1:123456789012:secret:lab'}),
        HEALTH: 'AVAILABLE', ...overrides,
        CATCH_UP_GITHUB_SUB: 'repo:lab-owner/foundation:ref:refs/heads/main', AWS_REGION: 'us-east-1',
      },
    });
    if (sprint === '07') {
      assert.throws(() => run({LEGACY:'yes'}), {stderr:/ja gerencia o RDS/});
      assert.throws(() => run({DB_OUTPUT:'{}'}), {stderr:/backend_database/});
      assert.throws(() => run({HEALTH:'UNAVAILABLE'}), {stderr:/Aguarde o banco/});
      assert.doesNotMatch(readFileSync(trace, 'utf8'), /cloudformation deploy/);
      writeFileSync(trace, '');
    }
    const output = run();
    const calls = readFileSync(trace, 'utf8');
    const deployments = [...calls.matchAll(/^cloudformation deploy --stack-name (\S+)/gm)].map((match) => match[1]);
    assert.deepEqual(deployments, ['remote-state', 'web-edge', 'marketplace-backend', 'pipeline-identity'].map((name) => `lab-check-s${sprint}-` + name));
    assert.ok(calls.includes(`ResourceNamePrefix=rf-s${sprint}-`));
    assert.match(calls, /ResourceNamePrefix=rf-s0[67]-\d+ .*AllowedOrigin=https:\/\/frontend\.example\.org/);
    assert.match(calls, /GitHubSubject=repo:lab-owner\/foundation:ref:refs\/heads\/main ExistingOidcProviderArn=arn:/);
    assert.match(calls, /run build: production https:\/\/api\.example\.org\/prod/);
    assert.doesNotMatch(calls, /^(terraform|github)$/m);
    if (sprint === '07') {
      assert.match(calls, /CreateRds=false PrivateSubnets=subnet-aaaa1111,subnet-bbbb2222 LambdaSecurityGroup=sg-abcdef01 ProxyEndpoint=lab.proxy.example SecretArn=arn:aws:secretsmanager:/);
      assert.doesNotMatch(calls, /CreateRds=true|PostgresVersion=/);
      assert.match(output, /Frontend: https:\/\/frontend.example.org/);
      assert.match(output, /API: https:\/\/api.example.org\/prod/);
    } else {
      assert.doesNotMatch(calls, /^terraform /m);
      assert.match(output, /Chave Terraform da stack 02: residencia-foundation\/02-backend-stack\.tfstate/);
    }
  } finally {
    rmSync(root, { recursive: true, force: true });
  }
});
