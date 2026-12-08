#!/usr/bin/env bash
# Instala as ferramentas do curso (Aula 0.1).
#
# Sistemas: Ubuntu e Debian (inclusive no WSL2), amd64 e arm64; macOS com Homebrew.
# Cada ferramenta já instalada numa versão aceita é mantida como está.
# Os comandos seguem a documentação oficial de cada ferramenta (links ao lado de cada etapa).
#
# Uso:
#   scripts/setup/install-tools.sh            # pergunta antes de instalar
#   scripts/setup/install-tools.sh --yes      # instala sem perguntar
#   scripts/setup/install-tools.sh --dry-run  # só mostra o que faria

set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
# shellcheck source=../../versions.env
source "$RAIZ/versions.env"

SIM=0
SIMULAR=0
for arg in "$@"; do
  case "$arg" in
    --yes|-y) SIM=1 ;;
    --dry-run) SIMULAR=1 ;;
    -h|--help) sed -n '2,12p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "Opção desconhecida: $arg" >&2; exit 2 ;;
  esac
done

if [ -t 1 ]; then
  VERDE=$'\e[32m'; AMARELO=$'\e[33m'; VERMELHO=$'\e[31m'; NEGRITO=$'\e[1m'; FIM=$'\e[0m'
else
  VERDE=''; AMARELO=''; VERMELHO=''; NEGRITO=''; FIM=''
fi

etapa()   { printf '\n%s==> %s%s\n' "$NEGRITO" "$1" "$FIM"; }
info()    { printf '    %s\n' "$1"; }
ok()      { printf '    %sOK%s  %s\n' "$VERDE" "$FIM" "$1"; }
aviso()   { printf '    %sAVISO%s  %s\n' "$AMARELO" "$FIM" "$1"; AVISOS+=("$1"); }
erro()    { printf '%sERRO%s  %s\n' "$VERMELHO" "$FIM" "$1" >&2; exit 1; }
AVISOS=()

# Executa um comando, ou só o mostra em --dry-run.
run() {
  if [ "$SIMULAR" = 1 ]; then
    printf '    + %s\n' "$*"
  else
    "$@"
  fi
}

tem() { command -v "$1" >/dev/null 2>&1; }
versao_ok() { [ "$(printf '%s\n%s\n' "$2" "$1" | sort -V | head -n1)" = "$2" ]; }

confirmar() {
  [ "$SIM" = 1 ] && return 0
  [ "$SIMULAR" = 1 ] && return 0
  local resposta
  read -r -p "    $1 [s/N] " resposta
  [[ "$resposta" =~ ^[sSyY]$ ]]
}

TMP="$(mktemp -d)"
limpar() { rm -rf -- "${TMP:?}"; }
trap limpar EXIT

# ---------------------------------------------------------------- detecção do sistema

SO="$(uname -s)"
WSL=0
DISTRO=""
ARCH=""

if [ "$SO" = "Linux" ]; then
  grep -qi microsoft /proc/version 2>/dev/null && WSL=1
  # shellcheck disable=SC1091
  . /etc/os-release
  case "${ID:-}" in
    ubuntu|debian) DISTRO="$ID" ;;
    *)
      case " ${ID_LIKE:-} " in
        *" ubuntu "*) DISTRO=ubuntu ;;
        *" debian "*) DISTRO=debian ;;
      esac
      [ -n "$DISTRO" ] && aviso "Distribuição derivada (${PRETTY_NAME:-$ID}). O Docker não dá suporte oficial a derivadas; pode haver diferenças."
      ;;
  esac
  [ -z "$DISTRO" ] && erro "Distribuição não suportada: ${PRETTY_NAME:-desconhecida}. Use Ubuntu ou Debian."
  case "$(uname -m)" in
    x86_64) ARCH=amd64 ;;
    aarch64|arm64) ARCH=arm64 ;;
    *) erro "Arquitetura não suportada: $(uname -m)." ;;
  esac
  if [ "$(id -u)" = 0 ]; then SUDO=(); else SUDO=(sudo); fi
elif [ "$SO" = "Darwin" ]; then
  :
else
  erro "Sistema não suportado: $SO. Use Linux, macOS ou Windows com WSL2."
fi

# ================================================================ Linux (Ubuntu/Debian, inclusive WSL)

linux_base() {
  etapa "Pacotes básicos (git, make, curl, jq, unzip, gnupg, ssh)"
  run "${SUDO[@]}" apt-get update -q
  run "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y -q \
    ca-certificates curl gnupg unzip git make jq openssh-client
  ok "pacotes básicos"
}

# Docker Desktop no Windows com integração WSL ligada: o comando docker vem do Desktop.
docker_desktop_no_wsl() {
  [ "$WSL" = 1 ] || return 1
  tem docker && docker version --format '{{.Server.Platform.Name}}' 2>/dev/null | grep -qi "desktop"
}

# https://docs.docker.com/engine/install/ubuntu/ e https://docs.docker.com/engine/install/debian/
linux_docker() {
  etapa "Docker Engine"
  if docker_desktop_no_wsl; then
    ok "Docker Desktop com integração WSL detectado; o Docker Engine não será instalado."
    return
  fi
  if tem docker && docker compose version >/dev/null 2>&1; then
    ok "docker $(docker --version | awk '{print $3}' | tr -d ,) já instalado"
  else
    if [ "$WSL" = 1 ] && [ -d "/mnt/c/Program Files/Docker/Docker" ]; then
      aviso "O Docker Desktop está instalado no Windows. A Docker não recomenda usar o Desktop e o Engine no mesmo WSL."
      if ! confirmar "Instalar o Docker Engine no WSL mesmo assim? (Se preferir o Desktop, responda N e ligue a integração WSL nele.)"; then
        info "Docker Engine não instalado."
        return
      fi
    fi
    # Remove pacotes que conflitam com o Docker oficial, se existirem.
    local conflitos=(docker.io docker-compose docker-doc docker-buildx podman-docker containerd runc)
    [ "$DISTRO" = ubuntu ] && conflitos+=(docker-compose-v2)
    local instalados=()
    for p in "${conflitos[@]}"; do
      dpkg -s "$p" >/dev/null 2>&1 && instalados+=("$p")
    done
    if [ "${#instalados[@]}" -gt 0 ]; then
      info "Removendo pacotes que conflitam: ${instalados[*]}"
      run "${SUDO[@]}" apt-get remove -y -q "${instalados[@]}"
    fi

    local suite
    if [ "$DISTRO" = ubuntu ]; then suite="${UBUNTU_CODENAME:-$VERSION_CODENAME}"; else suite="$VERSION_CODENAME"; fi
    run "${SUDO[@]}" install -m 0755 -d /etc/apt/keyrings
    run "${SUDO[@]}" curl -fsSL "https://download.docker.com/linux/$DISTRO/gpg" -o /etc/apt/keyrings/docker.asc
    run "${SUDO[@]}" chmod a+r /etc/apt/keyrings/docker.asc
    cat >"$TMP/docker.sources" <<EOF
Types: deb
URIs: https://download.docker.com/linux/$DISTRO
Suites: $suite
Components: stable
Architectures: $ARCH
Signed-By: /etc/apt/keyrings/docker.asc
EOF
    run "${SUDO[@]}" install -m 0644 "$TMP/docker.sources" /etc/apt/sources.list.d/docker.sources
    run "${SUDO[@]}" apt-get update -q
    run "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y -q \
      docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    ok "Docker Engine instalado"
  fi

  # O serviço do Docker depende do systemd. No WSL, ele precisa estar ligado.
  if [ "$WSL" = 1 ] && [ "$(ps -p 1 -o comm= 2>/dev/null)" != "systemd" ]; then
    aviso "O systemd não está ligado no WSL, e o Docker não sobe sem ele. Siga a seção 3.3 do guia (docs/instalacao-manual.md), que liga o systemd sem duplicar o /etc/wsl.conf; depois rode 'wsl --shutdown' no PowerShell e abra o terminal de novo."
  fi

  # Docker sem sudo: https://docs.docker.com/engine/install/linux-postinstall/
  local usuario="${SUDO_USER:-$(id -un)}"
  if [ "$usuario" != root ] && ! id -nG "$usuario" | tr ' ' '\n' | grep -qx docker; then
    info "Para rodar docker sem sudo, o usuário '$usuario' precisa entrar no grupo docker."
    info "Atenção: o grupo docker dá privilégios equivalentes aos de root nesta máquina."
    if confirmar "Adicionar '$usuario' ao grupo docker?"; then
      run "${SUDO[@]}" usermod -aG docker "$usuario"
      aviso "Feche e abra o terminal para o grupo docker valer."
    else
      aviso "Usuário fora do grupo docker: será preciso usar sudo com o docker."
    fi
  fi
}

# https://go.dev/doc/install
linux_go() {
  etapa "Go $GO_VERSION"
  local atual=""
  if tem go; then atual="$(go env GOVERSION | sed 's/^go//')"
  elif [ -x /usr/local/go/bin/go ]; then atual="$(/usr/local/go/bin/go env GOVERSION | sed 's/^go//')"
  fi
  if [ -n "$atual" ] && versao_ok "$atual" "$GO_MIN"; then
    ok "go $atual já instalado"
  else
    local arquivo="go${GO_VERSION}.linux-${ARCH}.tar.gz"
    local esperado
    if [ "$ARCH" = amd64 ]; then esperado="$GO_SHA256_AMD64"; else esperado="$GO_SHA256_ARM64"; fi
    run curl -fsSL "https://go.dev/dl/$arquivo" -o "$TMP/$arquivo"
    if [ "$SIMULAR" = 0 ]; then
      echo "$esperado  $TMP/$arquivo" | sha256sum --check --quiet || erro "Checksum do Go não confere."
    fi
    # A documentação manda apagar a instalação anterior antes de extrair.
    run "${SUDO[@]}" rm -rf /usr/local/go
    run "${SUDO[@]}" tar -C /usr/local -xzf "$TMP/$arquivo"
    ok "go $GO_VERSION instalado em /usr/local/go"
  fi
  local perfil="$HOME/.profile"
  if ! grep -qs '/usr/local/go/bin' "$perfil"; then
    if [ "$SIMULAR" = 1 ]; then
      info "+ adicionar /usr/local/go/bin e \$HOME/go/bin ao PATH em $perfil"
    else
      printf '\n# Go (devops-anchor-app)\nexport PATH="$PATH:/usr/local/go/bin:$HOME/go/bin"\n' >>"$perfil"
    fi
    aviso "PATH do Go adicionado em $perfil. Abra um novo terminal (ou rode 'source $perfil')."
  fi
}

# https://developer.hashicorp.com/terraform/install
linux_terraform() {
  etapa "Terraform"
  if tem terraform && versao_ok "$(terraform version | head -n1 | sed 's/^Terraform v//')" "$TERRAFORM_MIN"; then
    ok "terraform $(terraform version | head -n1 | sed 's/^Terraform v//') já instalado"
    return
  fi
  local suite="${UBUNTU_CODENAME:-$VERSION_CODENAME}"
  run curl -fsSL https://apt.releases.hashicorp.com/gpg -o "$TMP/hashicorp.gpg"
  run "${SUDO[@]}" gpg --batch --yes --dearmor -o /usr/share/keyrings/hashicorp-archive-keyring.gpg "$TMP/hashicorp.gpg"
  echo "deb [arch=$ARCH signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] https://apt.releases.hashicorp.com $suite main" >"$TMP/hashicorp.list"
  run "${SUDO[@]}" install -m 0644 "$TMP/hashicorp.list" /etc/apt/sources.list.d/hashicorp.list
  run "${SUDO[@]}" apt-get update -q
  run "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y -q terraform
  ok "terraform instalado"
}

# https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/
linux_kubectl() {
  etapa "kubectl $KUBECTL_VERSION"
  if tem kubectl; then
    ok "kubectl já instalado"
    return
  fi
  local base="https://dl.k8s.io/release/$KUBECTL_VERSION/bin/linux/$ARCH"
  run curl -fsSL "$base/kubectl" -o "$TMP/kubectl"
  run curl -fsSL "$base/kubectl.sha256" -o "$TMP/kubectl.sha256"
  if [ "$SIMULAR" = 0 ]; then
    echo "$(cat "$TMP/kubectl.sha256")  $TMP/kubectl" | sha256sum --check --quiet || erro "Checksum do kubectl não confere."
  fi
  run "${SUDO[@]}" install -o root -g root -m 0755 "$TMP/kubectl" /usr/local/bin/kubectl
  ok "kubectl $KUBECTL_VERSION instalado"
}

# https://k3d.io/stable/
linux_k3d() {
  etapa "k3d $K3D_VERSION"
  if tem k3d; then
    ok "k3d já instalado"
    return
  fi
  run curl -fsSL https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh -o "$TMP/k3d-install.sh"
  if [ "${#SUDO[@]}" -eq 0 ]; then
    run env TAG="$K3D_VERSION" USE_SUDO=false bash "$TMP/k3d-install.sh"
  else
    run env TAG="$K3D_VERSION" bash "$TMP/k3d-install.sh"
  fi
  ok "k3d $K3D_VERSION instalado"
}

# https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
linux_awscli() {
  etapa "AWS CLI v$AWS_CLI_MAJOR"
  if tem aws && aws --version 2>&1 | grep -q "^aws-cli/$AWS_CLI_MAJOR\."; then
    ok "$(aws --version 2>&1 | awk '{print $1}') já instalado"
    return
  fi
  local zip
  if [ "$ARCH" = amd64 ]; then zip=awscli-exe-linux-x86_64.zip; else zip=awscli-exe-linux-aarch64.zip; fi
  run curl -fsSL "https://awscli.amazonaws.com/$zip" -o "$TMP/awscliv2.zip"
  run unzip -q "$TMP/awscliv2.zip" -d "$TMP"
  run "${SUDO[@]}" "$TMP/aws/install"
  ok "AWS CLI v2 instalado"
}

# https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-linux.html
linux_aws_emulator() {
  etapa "AWS Emulator $AWS_EMULATOR_VERSION"
  if tem aws-emulator && [ "$(aws-emulator -v | awk '/^Version:/ {print $2}')" = "$AWS_EMULATOR_VERSION" ]; then
    ok "aws-emulator $AWS_EMULATOR_VERSION já instalado"
    return
  fi
  local pacote="aws-emulator_${AWS_EMULATOR_VERSION}-1_${ARCH}.deb"
  local url="https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS/$pacote"
  info "Download de cerca de 290 MB."
  run curl -fsSL "$url" -o "$TMP/$pacote"
  run curl -fsSL "$url.sig" -o "$TMP/$pacote.sig"
  run curl -fsSL https://downloads.aws.com/keys/gpg/current.asc -o "$TMP/aws-emulator.asc"
  if [ "$SIMULAR" = 0 ]; then
    local gnupg="$TMP/gnupg"
    mkdir -m 700 "$gnupg"
    gpg --homedir "$gnupg" --batch --quiet --import "$TMP/aws-emulator.asc" 2>/dev/null
    local impressao
    impressao="$(gpg --homedir "$gnupg" --batch --with-colons --fingerprint 2>/dev/null | awk -F: '/^fpr:/ {print $10; exit}')"
    [ "$impressao" = "$AWS_EMULATOR_GPG_FINGERPRINT" ] || erro "A chave do AWS Emulator não tem a impressão digital esperada."
    gpg --homedir "$gnupg" --batch --quiet --verify "$TMP/$pacote.sig" "$TMP/$pacote" 2>/dev/null \
      || erro "A assinatura do pacote do AWS Emulator não confere."
    ok "assinatura do pacote conferida"
  fi
  # O apt lê o arquivo como o usuário _apt; deixamos o pacote legível.
  run chmod 0755 "$TMP"
  run chmod 0644 "$TMP/$pacote"
  run "${SUDO[@]}" env DEBIAN_FRONTEND=noninteractive apt-get install -y -q "$TMP/$pacote"
  ok "aws-emulator $AWS_EMULATOR_VERSION instalado"
}

# ================================================================ macOS (Homebrew)

macos() {
  etapa "macOS"
  tem brew || erro "Homebrew não encontrado. Instale seguindo https://brew.sh e rode este script de novo."
  tem git && tem make || erro "Instale as ferramentas de linha de comando da Apple: xcode-select --install"

  etapa "Ferramentas pelo Homebrew (jq, go, kubectl, k3d, terraform)"
  run brew install jq go kubectl k3d
  run brew tap hashicorp/tap
  run brew install hashicorp/tap/terraform

  # https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
  etapa "AWS CLI v$AWS_CLI_MAJOR"
  if tem aws && aws --version 2>&1 | grep -q "^aws-cli/$AWS_CLI_MAJOR\."; then
    ok "$(aws --version 2>&1 | awk '{print $1}') já instalado"
  else
    run curl -fsSL https://awscli.amazonaws.com/AWSCLIV2.pkg -o "$TMP/AWSCLIV2.pkg"
    run sudo installer -pkg "$TMP/AWSCLIV2.pkg" -target /
  fi

  etapa "Docker Desktop"
  if tem docker && docker info >/dev/null 2>&1; then
    ok "Docker respondendo"
  else
    aviso "Instale o Docker Desktop para Mac (https://docs.docker.com/desktop/setup/install/mac-install/) e abra-o uma vez."
  fi

  aviso "AWS Emulator: no macOS ele roda em Docker. O passo a passo está no material de apoio do Módulo 04."
}

# ================================================================ execução

printf '%sInstalação das ferramentas do curso%s\n' "$NEGRITO" "$FIM"
if [ "$SO" = "Linux" ]; then
  info "Sistema: ${PRETTY_NAME:-Linux} ($ARCH)$([ "$WSL" = 1 ] && echo ', no WSL2')"
else
  info "Sistema: macOS $(sw_vers -productVersion 2>/dev/null || true)"
fi
[ "$SIMULAR" = 1 ] && info "Modo simulação: nada será instalado."

if [ "$SIMULAR" = 0 ] && [ "$SIM" = 0 ]; then
  confirmar "Continuar com a instalação? Alguns passos pedem a sua senha (sudo)." || { info "Nada foi instalado."; exit 0; }
fi

if [ "$SO" = "Linux" ]; then
  linux_base
  linux_docker
  linux_go
  linux_terraform
  linux_kubectl
  linux_k3d
  linux_awscli
  linux_aws_emulator
else
  macos
fi

etapa "Resumo"
if [ "${#AVISOS[@]}" -gt 0 ]; then
  for a in "${AVISOS[@]}"; do printf '    %s-%s %s\n' "$AMARELO" "$FIM" "$a"; done
else
  ok "sem avisos"
fi
printf '\nPróximo passo: abra um novo terminal e rode %smake doctor%s.\n' "$NEGRITO" "$FIM"
