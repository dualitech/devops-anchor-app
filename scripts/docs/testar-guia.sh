#!/usr/bin/env bash
# make docs-test: executa os comandos do guia de instalação (seção Linux) em containers limpos.
#
# Extrai os blocos marcados com <!-- teste: linux --> (e o da arquitetura da máquina) de
# docs/instalacao-manual.md e os roda, na ordem, como um usuário comum com sudo, em
# Ubuntu 24.04 e Debian 12. No fim, roda o make doctor. Precisa de Docker.
# Limite: o servidor do Docker não sobe dentro do container, então essa linha do doctor falha.

set -euo pipefail

RAIZ="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GUIA="$RAIZ/docs/instalacao-manual.md"
IMAGENS=("${@:-ubuntu:24.04 debian:12}")
read -r -a IMAGENS <<<"${IMAGENS[*]}"

case "$(uname -m)" in
  x86_64) ARCH=amd64 ;;
  aarch64|arm64) ARCH=arm64 ;;
  *) echo "Arquitetura não suportada: $(uname -m)" >&2; exit 2 ;;
esac

TMP="$(mktemp -d)"
trap 'rm -rf -- "${TMP:?}"' EXIT

# Junta os blocos marcados num único script.
awk -v arch="$ARCH" '
  /^<!-- teste: linux -->$/ { pegar = 1; next }
  $0 == "<!-- teste: linux-" arch " -->" { pegar = 1; next }
  /^<!-- teste:/ { pegar = 0; next }
  pegar && /^```bash$/ { dentro = 1; print "# ---- bloco " ++n; next }
  dentro && /^```$/ { dentro = 0; pegar = 0; next }
  dentro { print }
' "$GUIA" >"$TMP/guia.sh"

BLOCOS="$(grep -c '^# ---- bloco' "$TMP/guia.sh")"
echo "Blocos extraídos do guia: $BLOCOS (arquitetura $ARCH)"

cat >"$TMP/rodar.sh" <<'EOF'
set -e
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq sudo procps >/dev/null
useradd -m -s /bin/bash aluno
echo "aluno ALL=(ALL) NOPASSWD:ALL" >/etc/sudoers.d/aluno
cp /guia/guia.sh /home/aluno/guia.sh
chown aluno: /home/aluno/guia.sh
su - aluno -c 'bash -eo pipefail ~/guia.sh'
echo "GUIA_OK"
su - aluno -c 'cp -r /projeto ~/devops-anchor-app && cd ~/devops-anchor-app \
  && git config --global user.name aluno && git config --global user.email aluno@exemplo.com \
  && bash scripts/doctor.sh' || true
EOF

FALHOU=0
for img in "${IMAGENS[@]}"; do
  echo
  echo "==> $img"
  if docker run --rm -v "$TMP":/guia:ro -v "$RAIZ":/projeto:ro "$img" bash /guia/rodar.sh >"$TMP/log" 2>&1 \
     && grep -q GUIA_OK "$TMP/log"; then
    echo "OK  todos os blocos rodaram"
    sed -n '/^Sistema$/,$p' "$TMP/log"
  else
    echo "FALHA  veja o log abaixo"
    tail -40 "$TMP/log"
    FALHOU=1
  fi
done
exit "$FALHOU"
