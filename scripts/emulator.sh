#!/usr/bin/env bash
# Controla o AWS Emulator local (make emu-up, emu-down, emu-status, emu-env).
# O emulador guarda tudo em memória: ao parar, os recursos somem.
# Documentação: https://docs.aws.amazon.com/emulator/latest/userguide/what-is-service.html

set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../versions.env
source "$RAIZ/versions.env"

PORTA="$AWS_EMULATOR_PORT"
ESTADO="$RAIZ/.emulator"
PID="$ESTADO/pid"
LOG="$ESTADO/emulator.log"
ARQUIVOS="$HOME/.aws/emulator/$PORTA"
ENDPOINT="https://127.0.0.1:$PORTA"

saudavel() {
  curl -fsS --cacert "$ARQUIVOS/ca.pem" "$ENDPOINT/__admin/health" 2>/dev/null | grep -q ok
}

rodando() {
  [ -f "$PID" ] && kill -0 "$(cat "$PID")" 2>/dev/null
}

up() {
  if [ "$(uname -s)" = "Darwin" ]; then
    echo "No macOS o AWS Emulator roda em Docker. Siga o material de apoio do Módulo 04." >&2
    exit 1
  fi
  if ! command -v aws-emulator >/dev/null 2>&1; then
    echo "aws-emulator não encontrado. Rode make doctor para ver o que falta." >&2
    exit 1
  fi
  if rodando; then
    echo "AWS Emulator já está rodando (PID $(cat "$PID"))."
    return
  fi
  mkdir -p "$ESTADO"
  # Telemetria desligada: o curso não envia dados de uso do aluno.
  EMULATOR_TELEMETRY=off nohup aws-emulator --port "$PORTA" --telemetry off >"$LOG" 2>&1 &
  echo $! >"$PID"
  for _ in $(seq 1 50); do
    if saudavel; then
      echo "AWS Emulator rodando em $ENDPOINT (PID $(cat "$PID"))."
      echo "Para apontar a AWS CLI e o Terraform para ele neste terminal:"
      echo '  eval "$(make -s emu-env)"'
      return
    fi
    sleep 0.2
  done
  echo "O AWS Emulator não respondeu. Veja o log em $LOG." >&2
  exit 1
}

down() {
  if rodando; then
    kill "$(cat "$PID")"
    rm -f "$PID"
    echo "AWS Emulator parado. Os recursos emulados foram apagados."
  else
    rm -f "$PID"
    echo "AWS Emulator não estava rodando."
  fi
}

status() {
  if rodando && saudavel; then
    echo "AWS Emulator rodando em $ENDPOINT (PID $(cat "$PID"))."
  else
    echo "AWS Emulator parado."
    exit 1
  fi
}

# Imprime as variáveis de ambiente. Uso: eval "$(make -s emu-env)"
# Tira as credenciais reais do terminal para nenhum comando cair na conta AWS por engano.
env_vars() {
  cat <<EOF
unset AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN AWS_PROFILE
export AWS_ENDPOINT_URL=$ENDPOINT
export AWS_CA_BUNDLE=$ARQUIVOS/ca.pem
export AWS_SHARED_CREDENTIALS_FILE=$ARQUIVOS/emulator_credentials
export AWS_CONFIG_FILE=$ARQUIVOS/config
export AWS_EC2_METADATA_DISABLED=true
export AWS_DISABLE_HOST_PREFIX_INJECTION=true
export AWS_REGION=us-east-1
export TARGET_ENV=local
EOF
}

case "${1:-}" in
  up) up ;;
  down) down ;;
  status) status ;;
  env) env_vars ;;
  *) echo "Uso: $0 {up|down|status|env}" >&2; exit 2 ;;
esac
