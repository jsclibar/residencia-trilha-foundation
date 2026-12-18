import test from 'node:test';
import assert from 'node:assert/strict';
import {execFileSync} from 'node:child_process';
import {mkdtempSync, mkdirSync, writeFileSync, rmSync, readFileSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';

const scripts = fileURLToPath(new URL('../', import.meta.url));
const bash = (args, env) => execFileSync('bash', args, {
  env: {...process.env, ...env}, encoding: 'utf8', stdio: 'pipe',
});

test('07 valida a base sem criar RDS ou um segundo backend no CloudFormation', () => {
  const dir = mkdtempSync(join(tmpdir(), 'base07-'));
  try {
    for (const bin of ['sam','terraform']) {
      writeFileSync(join(dir, bin), '#!/bin/sh\necho "$@"\n', {mode: 0o700});
    }
    const plan = mode => bash([join(scripts,'bootstrap.sh'),'plan','ready-for-sprint-07'], {
      PATH: dir + ':' + process.env.PATH, CATCH_UP_DATA_SOURCE: mode,
    });
    const output = plan('');
    assert.match(output, /s07-backend-access/);
    assert.match(output, /02 em Terraform, DynamoDB/);
    assert.doesNotMatch(output, /marketplace-backend/);
    assert.throws(() => plan('rds'), /RDS e opt-in/);
  } finally { rmSync(dir, {recursive:true, force:true}); }
});

test('07 usa planos salvos; não troca um ambiente integrado ao RDS por DynamoDB', () => {
  const execute = (action, source) => bash(['-c', `
    set -euo pipefail
    source "$script_dir/terraform-backend.sh"
    init_backend() { :; }
    prepare_backend_packages() { echo package; }
    tf() {
      case "$1" in
        plan|apply) echo "$@" ;;
        show) printf '{"variables":{"database":{"value":null},"data_source":{"value":"%s"}}}' "$source" ;;
        output) echo '{}' ;;
        *) exit 99 ;;
      esac
    }
    terraform_backend
  `], {script_dir:scripts, repository_dir:'.', action, source});
  assert.match(execute('apply', 'dynamodb'), /package\nplan -input=false -out=catch-up.tfplan\napply -input=false catch-up.tfplan/);
  assert.match(execute('destroy', 'dynamodb'), /^plan .* -destroy\napply /);
  for (const action of ['apply','destroy']) {
    assert.throws(() => execute(action, 'rds'), /integrada a rede ou RDS/);
  }
});

test('07 aceita o esqueleto com .gitkeep e recusa arquivos do aluno sem alterar seu conteúdo', () => {
  const repo = mkdtempSync(join(tmpdir(), 'stack 02-'));
  try {
    const stack = join(repo,'infrastructure/terraform/stacks/02-backend-stack');
    mkdirSync(stack, {recursive:true});
    writeFileSync(join(stack,'.gitkeep'), '');
    const check = () => bash(['-c', `
      set -eu
      fail() { echo "$1" >&2; exit 1; }
      terraform() { exit 99; }
      source "$script_dir/terraform-backend.sh"
      check_tf_workspace
    `], {repository_dir:repo, script_dir:scripts, TF_DATA_DIR:'', TF_WORKSPACE:'default'});
    check();
    const original = join(stack,'aluno.tf');
    writeFileSync(original, '# meu codigo');
    assert.throws(check, /Stack 02 propria ou alterada/);
    assert.equal(readFileSync(original,'utf8'), '# meu codigo');
  } finally { rmSync(repo, {recursive:true, force:true}); }
});
