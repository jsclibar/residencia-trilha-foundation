# Executado por bootstrap.sh para a base da Sprint 7.
tf_dir="$repository_dir/infrastructure/terraform/stacks/02-backend-stack"
tf_template="$script_dir/templates/02-backend-stack"
tf() {
  AWS_PROFILE="${CATCH_UP_TERRAFORM_PROFILE:-${AWS_PROFILE:-}}" terraform -chdir="$tf_dir" "$@"
}

empty_stack() {
  [[ ! -e "$tf_dir" ]] || [[ -z "$(find "$tf_dir" -mindepth 1 ! -name .gitkeep -print -quit)" ]]
}

check_tf_workspace() {
  command -v terraform >/dev/null || fail "Instale Terraform >= 1.10"
  [[ -z "${TF_WORKSPACE:-}" || "$TF_WORKSPACE" == default ]] || fail "Use o workspace default"
  [[ -z "${TF_DATA_DIR:-}" ]] || fail "Desative TF_DATA_DIR neste laboratorio"
  [[ ! -L "$tf_dir" ]] || fail "Pasta 02 externa ao laboratorio"
  if ! empty_stack; then
    local file
    for file in "$tf_dir"/*.tf "$tf_template"/*.tf "$tf_dir"/*.tf.json; do
      [[ -e "$file" ]] || continue
      cmp -s "$tf_template/${file##*/}" "$tf_dir/${file##*/}" || fail "Stack 02 propria ou alterada. Continue manualmente; nenhum arquivo sera substituido."
    done
    [[ -f "$tf_dir/catch-up.auto.tfvars.json" ]] || fail "Pasta 02 preexistente sem identificacao do catch-up"
    for file in "$tf_dir"/*.auto.tfvars* "$tf_dir"/terraform.tfvars* "$tf_dir"/terraform.tfstate*; do
      [[ ! -e "$file" || "${file##*/}" == catch-up.auto.tfvars.json ]] || fail "Configuracao adicional na 02. Revise manualmente."
    done
    node -e '
      const cfg = require(process.argv[1]);
      if (cfg.account !== process.argv[2] || cfg.region !== process.argv[3] || cfg.prefix !== process.argv[4]) process.exit(1);
    ' "$tf_dir/catch-up.auto.tfvars.json" "$CATCH_UP_EXPECTED_ACCOUNT_ID" "$region" "$resource_prefix" || fail "A stack 02 pertence a outro ambiente"
  fi
}

init_backend() {
  local bucket key origin boundary config
  bucket="$(stack_output "$(component_stack_name remote-state)" StateBucketName)"
  key="$(stack_output "$(component_stack_name remote-state)" StateKey)"
  origin="$(stack_output "$(component_stack_name web-edge)" FrontendUrl)"
  boundary="$(stack_output "$(component_stack_name backend-access)" BoundaryArn)"
  [[ "$bucket" =~ ^[a-z0-9-]{3,63}$ && "$key" == residencia-foundation/02-backend-stack.tfstate && "$origin" == https://* && "$boundary" == arn:aws:iam::"$CATCH_UP_EXPECTED_ACCOUNT_ID":policy/* ]] || fail "Saidas da base invalidas"
  config="$(node -e '
    const [account,region,prefix,origin,boundary] = process.argv.slice(1);
    console.log(JSON.stringify({account,region,prefix,origin,boundary},null,2))
  ' "$CATCH_UP_EXPECTED_ACCOUNT_ID" "$region" "$resource_prefix" "$origin" "$boundary")"
  if [[ "$action" == apply ]] && empty_stack; then
    mkdir -p "$tf_dir"
    cp "$tf_template"/*.tf "$tf_dir/"
    printf '%s\n' "$config" > "$tf_dir/catch-up.auto.tfvars.json"
  fi
  [[ -f "$tf_dir/catch-up.auto.tfvars.json" && "$(cat "$tf_dir/catch-up.auto.tfvars.json")" == "$config" ]] || fail "Recupere a stack 02 deste ambiente antes de prosseguir"
  tf init -input=false -backend-config="bucket=$bucket" -backend-config="key=$key" \
    -backend-config="region=$region" -backend-config="allowed_account_ids=[\"$CATCH_UP_EXPECTED_ACCOUNT_ID\"]" \
    -backend-config=encrypt=true -backend-config=use_lockfile=true
  [[ "$(tf workspace show)" == default ]] || fail "Use o workspace default"
  tf validate
}

terraform_backend() {
  local args=(-input=false -out=catch-up.tfplan)
  init_backend
  if [[ "$action" == destroy ]]; then
    args+=(-destroy)
  else
    prepare_backend_packages
  fi
  tf plan "${args[@]}"
  tf show -json catch-up.tfplan | node -e '
    const plan = JSON.parse(require("node:fs").readFileSync(0,"utf8"));
    if (plan.variables.database?.value != null || plan.variables.data_source.value !== "dynamodb")
      throw Error("Stack integrada a rede ou RDS. Revise manualmente.");
    const changes = plan.resource_changes ?? [];
    if (process.argv[1] !== "destroy" && changes.some(r => r.change.actions.includes("delete")))
      throw Error("Plano com exclusao. Revise manualmente.");
    if (changes.some(r => r.change.actions.includes("delete") && !r.change.after && !plan.configuration.root_module.resources.some(s => s.address === r.address.split("[")[0])))
      throw Error("State com recursos alheios ao catch-up.");
  ' "$action"
  tf apply -input=false catch-up.tfplan
  if [[ "$action" == apply ]]; then
    backend_outputs="$(tf output -json lab)"
  fi
}
