#!/usr/bin/env bash

set -euo pipefail

stack_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source_dir="$(cd "${stack_dir}/../../../../backend/lambdas" && pwd)"
artifact_dir="${stack_dir}/dist"

for tool in node npm dotnet tar zip unzip; do
  if ! command -v "${tool}" >/dev/null 2>&1; then
    printf 'Ferramenta de compilação indisponível: %s\n' "${tool}" >&2
    exit 1
  fi
done

if ! node -e 'process.exit(Number(process.versions.node.split(".")[0]) < 24 ? 1 : 0)'; then
  printf 'O empacotamento requer Node.js 24 ou superior.\n' >&2
  exit 1
fi

if [[ -z "$(dotnet --list-sdks)" ]]; then
  printf 'É necessário um SDK .NET capaz de compilar para net8.0.\n' >&2
  exit 1
fi

mkdir -p "${stack_dir}/build"
build_dir="$(mktemp -d "${stack_dir}/build/lambdas.XXXXXXXX")"
trap 'rm -rf -- "${build_dir}"' EXIT

# Mantém os arquivos de compilação e os caches de dependências dentro da stack.
export TMPDIR="${build_dir}/tmp"
export npm_config_cache="${build_dir}/npm-cache"
export DOTNET_CLI_HOME="${build_dir}/dotnet"
export DOTNET_CLI_TELEMETRY_OPTOUT=1
export DOTNET_GENERATE_ASPNET_CERTIFICATE=false
export NUGET_PACKAGES="${build_dir}/nuget"
export NUGET_HTTP_CACHE_PATH="${build_dir}/nuget-http"
mkdir -p "${TMPDIR}"

copy_project() {
  local project="$1"

  mkdir -p "${build_dir}/${project}"
  tar -C "${source_dir}/${project}" \
    --exclude=node_modules --exclude=dist --exclude=bin --exclude=obj \
    --exclude='.env*' --exclude='*.zip' --exclude=.DS_Store -cf - . |
    tar -C "${build_dir}/${project}" -xf -
}

build_node_lambda() {
  local project="$1"
  local archive="$2"
  local project_dir="${build_dir}/${project}"

  copy_project "${project}"
  npm --prefix "${project_dir}" ci --no-audit --no-fund
  npm --prefix "${project_dir}" run build
  node --check "${project_dir}/dist/index.mjs"
  (cd "${project_dir}/dist" && zip -Xqr "${build_dir}/${archive}" .)
  unzip -tq "${build_dir}/${archive}" index.mjs
}

build_node_lambda 01-catalog-backend-api-lambda catalog-api.zip
build_node_lambda 03-order-processor-lambda order-processor.zip

orders_project=02-order-backend-api-lambda
copy_project "${orders_project}"
dotnet publish "${build_dir}/${orders_project}/OrderBackendApi.csproj" \
  --configuration Release \
  --framework net8.0 \
  --runtime linux-arm64 \
  --self-contained false \
  --output "${build_dir}/orders-publish"

(cd "${build_dir}/orders-publish" && zip -Xqr "${build_dir}/order-api.zip" .)
for entry in dll deps.json runtimeconfig.json; do
  unzip -tq "${build_dir}/order-api.zip" "Residencia.Foundation.Orders.${entry}"
done

# Só publica os ZIPs locais depois de verificar os três pacotes completos.
archives=(catalog-api.zip order-api.zip order-processor.zip)
for archive in "${archives[@]}"; do
  unzip -tq "${build_dir}/${archive}"
done

mkdir -p "${artifact_dir}"
for archive in "${archives[@]}"; do
  mv -f "${build_dir}/${archive}" "${artifact_dir}/${archive}"
done

printf 'Três pacotes Lambda verificados em %s\n' "${artifact_dir}"
