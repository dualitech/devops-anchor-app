#!/usr/bin/env bash
# make doctor: confere se a máquina está pronta para o curso.
# Só lê o ambiente; não instala nem altera nada.
# Saída: 0 se não houver falhas; 1 se houver pelo menos uma falha.

set -uo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
# shellcheck source=../versions.env
source "$RAIZ/versions.env"

FALHAS=0
AVISOS=0

if [ -t 1 ]; then
  VERDE=$'\e[32m'; AMARELO=$'\e[33m'; VERMELHO=$'\e[31m'; NEGRITO=$'\e[1m'; FIM=$'\e[0m'
else
  VERDE=''; AMARELO=''; VERMELHO=''; NEGRITO=''; FIM=''
fi

ok()    { printf '  %sOK%s     %s\n' "$VERDE" "$FIM" "$1"; }
aviso() { printf '  %sAVISO%s  %s\n' "$AMARELO" "$FIM" "$1"; AVISOS=$((AVISOS + 1)); }
falha() { printf '  %sFALHA%s  %s\n' "$VERMELHO" "$FIM" "$1"; FALHAS=$((FALHAS + 1)); }
secao() { printf '\n%s%s%s\n' "$NEGRITO" "$1" "$FIM"; }

tem() { command -v "$1" >/dev/null 2>&1; }

# Verdadeiro se a versão $1 for maior ou igual a $2.
versao_ok() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

# ---------------------------------------------------------------- sistema
secao "Sistema"

SO="$(uname -s)"
WSL=0
if [ "$SO" = "Linux" ] && grep -qi microsoft /proc/version 2>/dev/null; then
  WSL=1
  ok "Windows com WSL2 ($(uname -r))"
elif [ "$SO" = "Linux" ]; then
  ok "Linux ($(uname -r))"
elif [ "$SO" = "Darwin" ]; then
  ok "macOS ($(sw_vers -productVersion 2>/dev/null || echo '?'))"
else
  falha "Sistema não suportado: $SO. Use Linux, macOS ou Windows com WSL2."
fi

if [ "$SO" = "Linux" ]; then
  RAM_KB="$(awk '/MemTotal/ {print $2}' /proc/meminfo)"
  RAM_GB=$(( (RAM_KB + 524288) / 1048576 ))
elif [ "$SO" = "Darwin" ]; then
  RAM_GB=$(( $(sysctl -n hw.memsize) / 1073741824 ))
else
  RAM_GB=0
fi
ORIGEM_RAM="memória total"
MIN="$RAM_MIN_GB"; REC="$RAM_RECOMENDADA_GB"
if [ "$WSL" = 1 ]; then
  # O WSL enxerga só a parte da memória do Windows que lhe cabe (50% por padrão, ou o .wslconfig).
  ORIGEM_RAM="memória do WSL"
  MIN="$WSL_RAM_MIN_GB"; REC="$WSL_RAM_RECOMENDADA_GB"
fi
if [ "$RAM_GB" -lt "$MIN" ]; then
  falha "$ORIGEM_RAM: ${RAM_GB} GB. O mínimo do curso é ${MIN} GB."
elif [ "$RAM_GB" -lt "$REC" ]; then
  aviso "$ORIGEM_RAM: ${RAM_GB} GB. Funciona com as configurações do Módulo 00; o recomendado é ${REC} GB."
else
  ok "$ORIGEM_RAM: ${RAM_GB} GB"
fi

LIVRE="$(df -Ph "$RAIZ" | awk 'NR==2 {print $4}')"
ok "Espaço livre no disco do projeto: $LIVRE"

case "$RAIZ" in
  "$HOME"/*) ;;
  *) aviso "O projeto está em $RAIZ, fora da sua pasta pessoal. Mova-o para ~/devops-anchor-app (veja \"Clonei o projeto no lugar errado\" no guia de instalação)." ;;
esac

if [ "$WSL" = 1 ]; then
  case "$RAIZ" in
    /mnt/*) aviso "O projeto está em $RAIZ, no disco do Windows. Mova-o para o Linux (ex.: ~/devops-anchor-app): o acesso a /mnt/ é bem mais lento." ;;
    *) ok "Projeto no sistema de arquivos do Linux" ;;
  esac
fi

# ---------------------------------------------------------------- ferramentas
secao "Ferramentas"

for f in git make curl jq; do
  if tem "$f"; then ok "$f"; else falha "$f não encontrado."; fi
done

if tem go; then
  V="$(go env GOVERSION 2>/dev/null | sed 's/^go//')"
  if versao_ok "$V" "$GO_MIN"; then ok "go $V"; else falha "go $V: o curso pede $GO_MIN ou mais recente."; fi
else
  falha "go não encontrado."
fi

if tem docker; then
  if docker info >/dev/null 2>&1; then
    ok "docker $(docker version --format '{{.Server.Version}}' 2>/dev/null) (servidor respondendo sem sudo)"
  elif [ -S /var/run/docker.sock ]; then
    falha "docker instalado, mas o seu usuário não acessa o servidor. Veja o README, seção 'Docker sem sudo'."
  else
    falha "docker instalado, mas o servidor não está rodando."
  fi
  if docker compose version >/dev/null 2>&1; then
    ok "docker compose $(docker compose version --short 2>/dev/null)"
  else
    falha "docker compose (plugin v2) não encontrado."
  fi
else
  falha "docker não encontrado."
fi

if tem terraform; then
  V="$(terraform version 2>/dev/null | head -n1 | sed 's/^Terraform v//')"
  if versao_ok "$V" "$TERRAFORM_MIN"; then ok "terraform $V"; else falha "terraform $V: o curso pede $TERRAFORM_MIN ou mais recente."; fi
else
  falha "terraform não encontrado."
fi

if tem kubectl; then
  ok "kubectl $(kubectl version --client 2>/dev/null | awk '/Client Version/ {print $3}')"
else
  falha "kubectl não encontrado."
fi

if tem k3d; then
  ok "k3d $(k3d version 2>/dev/null | awk '/k3d version/ {print $3}')"
else
  falha "k3d não encontrado."
fi

if tem aws; then
  V="$(aws --version 2>&1 | sed -n 's|^aws-cli/\([0-9.]*\).*|\1|p')"
  if [ "${V%%.*}" = "$AWS_CLI_MAJOR" ]; then ok "aws-cli $V"; else falha "aws-cli $V: o curso usa a versão $AWS_CLI_MAJOR."; fi
else
  falha "aws-cli não encontrado."
fi

if tem aws-emulator; then
  V="$(aws-emulator -v 2>/dev/null | awk '/^Version:/ {print $2}')"
  if [ "$V" = "$AWS_EMULATOR_VERSION" ]; then
    ok "aws-emulator $V"
  else
    aviso "aws-emulator $V: as aulas foram gravadas com a $AWS_EMULATOR_VERSION. Outras versões podem mostrar saídas diferentes."
  fi
elif [ "$SO" = "Darwin" ]; then
  aviso "aws-emulator: no macOS ele roda em Docker. Só é necessário a partir do Módulo 04."
else
  aviso "aws-emulator não encontrado. Só é necessário a partir do Módulo 04."
fi

# ---------------------------------------------------------------- git
secao "Git"

if tem git; then
  NOME="$(git config --get user.name || true)"
  EMAIL="$(git config --get user.email || true)"
  if [ -n "$NOME" ] && [ -n "$EMAIL" ]; then
    ok "Autor dos commits configurado ($NOME)"
  else
    falha "Configure o autor dos commits: git config --global user.name \"Seu Nome\" e git config --global user.email \"voce@exemplo.com\""
  fi
  # Só confere se há uma chave: testar o acesso ao GitHub depende de rede e da senha da chave.
  if ls "$HOME"/.ssh/id_*.pub >/dev/null 2>&1; then
    ok "Chave SSH encontrada em ~/.ssh (teste o acesso com: ssh -T git@github.com)"
  else
    aviso "Nenhuma chave SSH em ~/.ssh. Crie e cadastre no GitHub: seção 6.2 do guia de instalação."
  fi
  case "$(git remote get-url origin 2>/dev/null || true)" in
    https://*) aviso "O projeto foi clonado por HTTPS. Para usar SSH: git remote set-url origin git@github.com:<seu-usuario>/devops-anchor-app.git" ;;
  esac
fi

# ---------------------------------------------------------------- resumo
printf '\n'
if [ "$FALHAS" -gt 0 ]; then
  printf '%s%d falha(s)%s e %d aviso(s). Corrija as falhas e rode make doctor de novo.\n' "$VERMELHO" "$FALHAS" "$FIM" "$AVISOS"
  exit 1
fi
printf '%sAmbiente pronto%s (%d aviso(s)).\n' "$VERDE" "$FIM" "$AVISOS"
