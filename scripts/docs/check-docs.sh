#!/usr/bin/env bash
# make check-docs: confere se o guia de instalação usa as mesmas versões do versions.env.
# Falha se o guia citar uma versão diferente da fixada ou deixar de citar alguma.

set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../versions.env
source "$RAIZ/versions.env"
GUIA="$RAIZ/docs/instalacao-manual.md"

ERROS=0
erro() { printf 'ERRO  %s\n' "$1"; ERROS=$((ERROS + 1)); }

# Todas as ocorrências do padrão no guia devem ser iguais ao valor esperado.
confere() {
  local nome="$1" padrao="$2" esperado="$3" achados
  achados="$(grep -oE "$padrao" "$GUIA" | sort -u || true)"
  if [ -z "$achados" ]; then
    erro "$nome: o guia não cita $esperado."
    return
  fi
  while read -r v; do
    [ "$v" = "$esperado" ] || erro "$nome: o guia cita $v, mas versions.env fixa $esperado."
  done <<<"$achados"
}

# Valor que precisa aparecer no guia, sem padrão a comparar.
contem() {
  grep -qF -- "$2" "$GUIA" || erro "$1: o guia não cita $2."
}

confere "Go"            'go1\.[0-9]+\.[0-9]+'                 "go$GO_VERSION"
contem  "Go (amd64)"    "$GO_SHA256_AMD64"
contem  "Go (arm64)"    "$GO_SHA256_ARM64"
confere "kubectl"       'release/v[0-9]+\.[0-9]+\.[0-9]+'     "release/$KUBECTL_VERSION"
confere "k3d"           'TAG=v[0-9]+\.[0-9]+\.[0-9]+'         "TAG=$K3D_VERSION"
confere "AWS Emulator"  'aws-emulator_[0-9]+\.[0-9]+\.[0-9]+' "aws-emulator_$AWS_EMULATOR_VERSION"
contem  "AWS Emulator"  "Version: $AWS_EMULATOR_VERSION"
contem  "Chave GPG"     "$AWS_EMULATOR_GPG_FINGERPRINT"
contem  "Terraform"     "mínimo $TERRAFORM_MIN"

# Copiar de um PDF junta espaços repetidos: nenhum comando pode depender de dois espaços seguidos.
DUPLOS="$(awk '/^```(bash|powershell|ini)$/ {d=1; next} /^```$/ {d=0} d && /[^ ]  +[^ ]/ {print NR": "$0}' "$GUIA")"
[ -z "$DUPLOS" ] || erro "comandos com espaços duplos (somem ao copiar do PDF):
$DUPLOS"

if [ "$ERROS" -gt 0 ]; then
  printf '%d divergência(s) entre docs/instalacao-manual.md e versions.env.\n' "$ERROS"
  exit 1
fi
echo "OK  docs/instalacao-manual.md usa as versões de versions.env."
