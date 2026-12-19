import test from 'node:test';
import assert from 'node:assert/strict';
import {mkdtempSync,readFileSync,writeFileSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {execFileSync} from 'node:child_process';
import {fileURLToPath} from 'node:url';

test('DynamoDB por padrao ate 06; 07 usa o PostgreSQL da stack 04 sem criar banco',()=>{
  const directory=mkdtempSync(join(tmpdir(),'catchup-selection-'));
  const script=fileURLToPath(new URL('../bootstrap.sh',import.meta.url));
  // SAM simulado: este teste verifica selecao sem acessar AWS ou criar recursos.
  writeFileSync(join(directory,'sam'),'#!/bin/sh\nprintf "%s\\n" "$@"\n',{mode:0o700});
  const env={...process.env,PATH:directory+':'+process.env.PATH};
  delete env.CATCH_UP_DATA_SOURCE;
  const plan=(baseline,extra={})=>execFileSync('bash',[script,'plan',baseline],{env:{...env,...extra},encoding:'utf8',stdio:['ignore','pipe','pipe']});
  try {
    for(const baseline of ['ready-for-sprint-03','ready-for-sprint-04','ready-for-sprint-05']){
      const output=plan(baseline);
      assert.match(output,/components\/marketplace-backend\.yaml/);
      assert.doesNotMatch(output,/marketplace-backend-rds\.yaml/);
    }
    for(const baseline of ['ready-for-sprint-04','ready-for-sprint-05']) assert.match(plan(baseline,{CATCH_UP_DATA_SOURCE:'rds'}),/components\/marketplace-backend-rds\.yaml/);
    const sprint07=plan('ready-for-sprint-07',{CATCH_UP_STACK_PREFIX:'lab-foundation'});
    assert.match(sprint07,/lab-foundation-s07-marketplace-backend/);
    assert.doesNotMatch(sprint07,/backend-access|lab-foundation-s06-/);
    for (const result of [sprint07, plan('ready-for-sprint-07',{CATCH_UP_DATA_SOURCE:'rds'})]) {
      assert.match(result,/components\/marketplace-backend-rds\.yaml/);
      assert.match(result,/CreateRds=false/);
      assert.doesNotMatch(result,/opt-in RDS selecionado/);
    }
    const sprint06=plan('ready-for-sprint-06',{CATCH_UP_STACK_PREFIX:'lab-foundation'});
    assert.match(sprint06,/components\/remote-state\.yaml[\s\S]+components\/web-edge\.yaml/);
    assert.match(sprint06,/lab-foundation-s06-remote-state/);
    assert.match(sprint06,/lab-foundation-s06-web-edge/);
    assert.match(sprint06,/components\/web-edge\.yaml[\s\S]+components\/marketplace-backend\.yaml[\s\S]+components\/pipeline-identity\.yaml/);
    assert.doesNotMatch(sprint06,/marketplace-backend-rds\.yaml|lab-foundation-sprint-01/);
    assert.match(plan('ready-for-sprint-06',{CATCH_UP_DATA_SOURCE:'rds'}),/components\/marketplace-backend-rds\.yaml/);
    assert.throws(()=>plan('ready-for-sprint-05',{CATCH_UP_DATA_SOURCE:'rdss'}));
    assert.throws(()=>plan('ready-for-sprint-03',{CATCH_UP_DATA_SOURCE:'rds'}));
  } finally {rmSync(directory,{recursive:true,force:true});}
});

test('CreateRds=false exclui a infraestrutura da Sprint 3 e o inicializador SQL',()=>{
  const template=readFileSync(new URL('../components/marketplace-backend-rds.yaml',import.meta.url),'utf8');
  assert.match(template,/CreateRds:\s+Type: String\s+Default: "false"/);
  assert.match(template,/ProvisionDatabase: !Equals \[!Ref CreateRds, "true"\]/);
  const resources=template.split('\nResources:\n')[1].split('\nOutputs:')[0];
  for (const block of resources.split(/\n(?=  \w+:\n)/)) {
    if (/Type: AWS::(EC2|RDS)::|^(SchemaFunction|ProxyRole):/.test(block.trim())) {
      assert.match(block,/\n    Condition: ProvisionDatabase\n/,block.trim().split(':')[0]);
    }
  }
});

test('Sprint 6 recusa conta ou stack fora do escopo antes de alterar a AWS',()=>{
  const directory=mkdtempSync(join(tmpdir(),'catchup-s06-scope-'));
  const script=fileURLToPath(new URL('../bootstrap.sh',import.meta.url));
  writeFileSync(join(directory,'aws'),`#!/bin/sh
case "$1 $2" in
  'sts get-caller-identity') echo 123456789012 ;;
  'cloudformation describe-stacks') printf 'ManagedBy\tunrelated\n' ;;
  *) echo 'AWS mutation unexpected' >&2; exit 99 ;;
esac
`,{mode:0o700});
  const env={...process.env,PATH:directory+':'+process.env.PATH,CATCH_UP_DATA_SOURCE:'dynamodb'};
  const run=(action,account)=>execFileSync('bash',[script,action,'ready-for-sprint-06'],{
    env:{...env,CATCH_UP_EXPECTED_ACCOUNT_ID:account},encoding:'utf8',stdio:['ignore','pipe','pipe'],
  });
  try {
    for(const action of ['apply','destroy']){
      assert.throws(()=>run(action,'999999999999'),{stderr:/Conta diferente da esperada/});
      assert.throws(()=>run(action,'123456789012'),{stderr:/nao pertence a este catch-up/});
    }
  } finally {rmSync(directory,{recursive:true,force:true});}
});

test('o novo default nao converte um ambiente RDS existente por acidente',()=>{
  const directory=mkdtempSync(join(tmpdir(),'catchup-rds-guard-'));
  const script=fileURLToPath(new URL('../bootstrap.sh',import.meta.url));
  writeFileSync(join(directory,'sam'),'#!/bin/sh\nexit 0\n',{mode:0o700});
  for(const dependency of ['npm','dotnet','zip']) writeFileSync(join(directory,dependency),'#!/bin/sh\nexit 0\n',{mode:0o700});
  writeFileSync(join(directory,'node'),'#!/bin/sh\nif [ "$1" = -p ]; then echo 24; else exit 99; fi\n',{mode:0o700});
  writeFileSync(join(directory,'aws'),`#!/bin/sh
case "$1 $2" in
  'sts get-caller-identity') echo 123456789012 ;;
  'cloudformation describe-stacks') echo existing.proxy.rds.amazonaws.com ;;
  *) echo 'AWS mutation unexpected' >&2; exit 99 ;;
esac
`,{mode:0o700});
  const env={...process.env,PATH:directory+':'+process.env.PATH,CATCH_UP_EXPECTED_ACCOUNT_ID:'123456789012'};
  delete env.CATCH_UP_DATA_SOURCE;
  delete env.CATCH_UP_POSTGRES_VERSION;
  try {
    assert.throws(()=>execFileSync('bash',[script,'apply','ready-for-sprint-04'],{env,encoding:'utf8',stdio:['ignore','pipe','pipe']}),error=>{
      assert.match(error.stderr,/ja usa RDS.*Nao sera convertido para DynamoDB automaticamente/);
      assert.doesNotMatch(error.stderr,/AWS mutation unexpected/);
      return true;
    });
  } finally {rmSync(directory,{recursive:true,force:true});}
});
