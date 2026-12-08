# Guia de instalação do ambiente

**Curso Além do Código: de Dev a DevOps, SRE & AIOps** · Aula 0.1 · Duali Tech

Este guia é a alternativa manual ao script `scripts/setup/install-tools.sh`. Os dois instalam as mesmas ferramentas, nas mesmas versões, e chegam ao mesmo resultado. Use o guia se quiser entender e executar cada passo; use o script se preferir automatizar.

Cada comando fica num bloco próprio, pronto para copiar e colar no terminal. Copie o bloco inteiro, cole e tecle Enter. Os textos entre `<` e `>`, como `<seu-usuario>`, você troca pelos seus dados: eles sempre ficam num bloco curto, separado dos demais, para que você edite só ali.

---

## 1. Antes de começar

**O que você vai instalar:**

| Ferramenta | Para que serve no curso | Versão |
|---|---|---|
| git, make, curl, jq, unzip, gnupg | Ferramentas básicas de terminal | Do sistema |
| Docker Engine + Compose | Rodar containers (Módulos 03 a 06) | Mais recente |
| Go | Linguagem da API do projeto (Módulo 01 em diante) | 1.27.4 |
| Terraform | Infraestrutura como código (Módulo 04) | Mais recente (mínimo 1.11) |
| kubectl | Operar o Kubernetes (Módulos 04 a 06) | v1.37.3 |
| k3d | Cluster Kubernetes local (Módulos 04 a 06) | v5.9.0 |
| AWS CLI | Falar com a AWS (Módulos 00, 02 a 04) | Versão 2 mais recente |
| AWS Emulator | Emular a AWS no seu computador (Módulo 04) | 1.0.1111 |

**Requisitos:** computador com 8 GB de RAM ou mais (16 GB recomendados), internet e permissão de administrador. A instalação leva de 20 a 40 minutos, dependendo da conexão; o AWS Emulator sozinho baixa cerca de 290 MB.

**Conta no GitHub:** necessária na seção 6, para a chave SSH e o fork do projeto. Se ainda não tiver, crie uma gratuita em https://github.com/signup.

---

## 2. Escolha o seu caminho

| Seu sistema | Siga |
|---|---|
| Windows 10 (versão 2004 ou mais recente) ou Windows 11 | Seção 3 e depois a seção 4 |
| Ubuntu ou Debian | Seção 4 |
| macOS | Seção 5 |

Depois, todos fazem a seção 6.

---

## 3. Windows: preparar o WSL2

O curso roda no Linux. No Windows, você usa o WSL2 (Windows Subsystem for Linux), que roda um Ubuntu de verdade dentro do Windows.

### 3.1 Instalar o WSL e o Ubuntu

Abra o **PowerShell como administrador** (menu Iniciar, digite "PowerShell", clique com o botão direito e escolha "Executar como administrador") e rode:

```powershell
wsl --install
```

Reinicie o computador quando o comando terminar. Depois, abra o **Ubuntu** pelo menu Iniciar. Na primeira vez, ele pede um nome de usuário e uma senha para o Linux. Anote a senha: o comando `sudo` vai pedi-la.

> Se o WSL já estava instalado, o `wsl --install` não faz nada. Nesse caso, confira a versão no passo seguinte.

Confira no PowerShell se o Ubuntu está na versão 2 do WSL:

```powershell
wsl -l -v
```

Saída esperada (a coluna VERSION deve mostrar 2):

```text
  NAME      STATE           VERSION
* Ubuntu    Running         2
```

Se aparecer 1, converta para a versão 2:

```powershell
wsl --set-version Ubuntu 2
```

### 3.2 Memória do WSL

Por padrão, o WSL2 usa até 50% da memória do Windows e um swap de 25% desse total. Num computador com 8 GB, isso dá 4 GB de memória e 2 GB de swap para o Linux, o que basta para o curso com as configurações do Módulo 00.

Confira a memória que o Linux enxerga, no terminal do Ubuntu:

```bash
free -h
```

Se quiser fixar esses valores, crie o arquivo `.wslconfig` na sua pasta de usuário do Windows. No PowerShell:

```powershell
notepad "$env:USERPROFILE\.wslconfig"
```

Cole o conteúdo abaixo, ajuste os valores se quiser e salve:

```ini
[wsl2]
memory=4GB
swap=2GB
```

Depois, desligue o WSL para a mudança valer. No PowerShell:

```powershell
wsl --shutdown
```

Espere uns 8 segundos e abra o Ubuntu de novo.

### 3.3 Ligar o systemd

O Docker Engine precisa do systemd. O Ubuntu instalado pelo `wsl --install` já vem com ele ligado; outras distribuições, como o Debian, não. O bloco abaixo confere e só liga o systemd se ele estiver desligado, então pode ser rodado em qualquer caso e mais de uma vez:

```bash
if [ "$(ps -p 1 -o comm=)" = systemd ]; then
  echo "OK: o systemd já está ligado. Siga para a seção 3.4."
else
  grep -qs '^systemd=true' /etc/wsl.conf \
    || printf '\n[boot]\nsystemd=true\n' | sudo tee -a /etc/wsl.conf
  echo "Systemd configurado. Rode wsl --shutdown no PowerShell."
fi
```

Se a saída começar com `OK`, siga em frente. Se pedir o `wsl --shutdown`, rode-o no PowerShell, espere uns 8 segundos, abra o Ubuntu de novo e rode o bloco outra vez: agora deve aparecer `OK`.

### 3.4 Onde guardar os projetos

Guarde os projetos dentro do Linux, por exemplo em `~/devops-anchor-app`, e não em `/mnt/c/...`. A documentação da Microsoft recomenda isso: o acesso aos arquivos do Windows a partir do Linux é bem mais lento.

### 3.5 Docker Desktop

O curso usa o **Docker Engine dentro do WSL** (seção 4.2). Se você já usa o Docker Desktop no Windows, não instale os dois na mesma distribuição: ou ative a integração do Docker Desktop com o seu Ubuntu e pule a seção 4.2, ou desinstale o Docker Desktop antes de seguir.

Agora siga a seção 4 no terminal do Ubuntu.

---

## 4. Linux: Ubuntu e Debian (inclusive no WSL)

Rode os blocos na ordem, **no mesmo terminal**: alguns blocos usam variáveis criadas nos anteriores. Os comandos com `sudo` pedem a sua senha do Linux.

### 4.1 Pacotes básicos

Atualiza a lista de pacotes e instala as ferramentas básicas:

<!-- teste: linux -->
```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg unzip git make jq \
  openssh-client
```

### 4.2 Docker Engine

O Docker roda os containers do projeto. Os comandos seguem a documentação oficial da Docker e servem para Ubuntu e Debian.

Se você já tinha um Docker instalado por outros pacotes (por exemplo, `docker.io` do Ubuntu), remova-os antes. Se o comando disser que nada está instalado, tudo bem:

<!-- teste: linux -->
```bash
sudo apt-get remove -y $(dpkg --get-selections docker.io docker-compose \
  docker-compose-v2 docker-doc podman-docker containerd runc 2>/dev/null \
  | cut -f1)
```

Adicione a chave e o repositório oficial da Docker:

<!-- teste: linux -->
```bash
. /etc/os-release
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL "https://download.docker.com/linux/$ID/gpg" \
  -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources > /dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/$ID
Suites: ${UBUNTU_CODENAME:-$VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
```

Instale o Docker e o Compose:

<!-- teste: linux -->
```bash
sudo apt-get update
sudo apt-get install -y docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin
```

**Docker sem sudo.** Para rodar `docker` sem `sudo`, adicione o seu usuário ao grupo `docker`. Atenção: esse grupo dá privilégios equivalentes aos de root na máquina. Faça isso só no seu computador de estudo.

<!-- teste: linux -->
```bash
sudo usermod -aG docker "$USER"
```

Feche o terminal e abra de novo para o grupo valer. Depois, confira:

```bash
docker run --rm hello-world
```

A saída deve conter `Hello from Docker!`.

### 4.3 Go

O Go é a linguagem da API do projeto. Os blocos desta seção trabalham numa pasta temporária (`mktemp -d`), que o Linux apaga sozinho; o último bloco volta para a sua pasta pessoal (`cd ~`). Baixe o pacote oficial:

<!-- teste: linux -->
```bash
cd "$(mktemp -d)"
ARCH=$(dpkg --print-architecture)
curl -fsSLO "https://go.dev/dl/go1.27.4.linux-${ARCH}.tar.gz"
```

Confira o checksum. Os dois valores abaixo são os publicados em go.dev/dl, um para cada arquitetura (`amd64` nos PCs Intel e AMD, `arm64` nos processadores ARM); o bloco escolhe sozinho o da sua máquina:

<!-- teste: linux -->
```bash
case "$ARCH" in
  amd64) SHA256=7226736c2339719cda28fbf3a54d71aa63bcefe376e98cef00034268dab24840 ;;
  arm64) SHA256=3392582988a273a87ab5043ee1b2c9c17a2c3c00580bf9326c47a2e0aaaeac92 ;;
esac
echo "$SHA256 *go1.27.4.linux-${ARCH}.tar.gz" | sha256sum --check
```

A saída deve terminar em `OK`. Se aparecer `FAILED`, apague o arquivo e baixe de novo.

Instale em `/usr/local/go` (a documentação oficial manda apagar uma instalação anterior antes) e coloque o Go no PATH:

<!-- teste: linux -->
```bash
sudo rm -rf /usr/local/go
sudo tar -C /usr/local -xzf "go1.27.4.linux-${ARCH}.tar.gz"
echo 'export PATH="$PATH:/usr/local/go/bin:$HOME/go/bin"' >> ~/.profile
source ~/.profile
go version
cd ~
```

A última linha deve mostrar `go version go1.27.4`.

### 4.4 Terraform

O Terraform descreve a infraestrutura em código. Adicione o repositório oficial da HashiCorp e instale:

<!-- teste: linux -->
```bash
. /etc/os-release
curl -fsSL https://apt.releases.hashicorp.com/gpg | sudo gpg --yes --dearmor \
  -o /usr/share/keyrings/hashicorp-archive-keyring.gpg
echo "deb [arch=$(dpkg --print-architecture) \
signed-by=/usr/share/keyrings/hashicorp-archive-keyring.gpg] \
https://apt.releases.hashicorp.com ${UBUNTU_CODENAME:-$VERSION_CODENAME} main" \
  | sudo tee /etc/apt/sources.list.d/hashicorp.list
sudo apt-get update
sudo apt-get install -y terraform
terraform version
```

A versão deve ser 1.11 ou mais recente.

### 4.5 kubectl

O kubectl é a linha de comando do Kubernetes. O bloco baixa o binário e o checksum da mesma versão numa pasta temporária, confere, instala e volta para a sua pasta pessoal:

<!-- teste: linux -->
```bash
cd "$(mktemp -d)"
ARCH=$(dpkg --print-architecture)
URL=https://dl.k8s.io/release/v1.37.3/bin/linux/$ARCH
curl -fsSLO "$URL/kubectl"
curl -fsSLO "$URL/kubectl.sha256"
echo "$(cat kubectl.sha256) *kubectl" | sha256sum --check
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
kubectl version --client
cd ~
```

A conferência deve mostrar `kubectl: OK`.

### 4.6 k3d

O k3d cria um cluster Kubernetes leve dentro do Docker. O instalador oficial baixa a versão indicada em `TAG`:

<!-- teste: linux -->
```bash
curl -fsSL https://raw.githubusercontent.com/k3d-io/k3d/main/install.sh \
  | TAG=v5.9.0 bash
k3d version
```

### 4.7 AWS CLI

A AWS CLI é a linha de comando da AWS. O curso usa a versão 2. O bloco baixa o instalador numa pasta temporária e volta para a sua pasta pessoal no fim:

<!-- teste: linux -->
```bash
cd "$(mktemp -d)"
curl -fsSL "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" \
  -o awscliv2.zip
unzip -q awscliv2.zip
sudo ./aws/install
aws --version
cd ~
```

A saída deve começar com `aws-cli/2`. Se a AWS CLI v2 já estava instalada, o `./aws/install` avisa e não muda nada.

### 4.8 AWS Emulator

O AWS Emulator é um emulador local e gratuito da própria AWS, usado no Módulo 04 para testar o Terraform sem gastar. Os blocos desta seção trabalham numa pasta temporária; o último volta para a sua pasta pessoal. Baixe o pacote e a assinatura:

<!-- teste: linux -->
```bash
cd "$(mktemp -d)"
chmod 755 .
ARCH=$(dpkg --print-architecture)
PKG=aws-emulator_1.0.1111-1_${ARCH}.deb
BASE=https://downloads.aws.com/aws-emulator/packages/aws-emulator/LTS
curl -fsSLO "$BASE/$PKG"
curl -fsSLO "$BASE/$PKG.sig"
```

Confira a assinatura com a chave pública da AWS:

<!-- teste: linux -->
```bash
curl -fsSL https://downloads.aws.com/keys/gpg/current.asc | gpg --import
gpg --fingerprint 98BCF336A3BE53B734E967C52E5BF49BD940F624
gpg --verify "$PKG.sig" "$PKG"
```

Confira duas coisas na saída:
- a impressão digital deve ser `98BC F336 A3BE 53B7 34E9 67C5 2E5B F49B D940 F624`;
- a verificação deve mostrar `Good signature`. O aviso de que a chave "não está certificada com uma assinatura confiável" é normal.

Instale e confira:

<!-- teste: linux -->
```bash
sudo apt-get install -y "./$PKG"
aws-emulator -v
cd ~
```

A saída deve mostrar `Version: 1.0.1111`.

Agora siga para a seção 6.

---

## 5. macOS

> **Ainda não testado num Mac.** Os passos desta seção seguem a documentação oficial de cada ferramenta, mas não foram testados num Mac. Se algo não funcionar, abra uma issue em https://github.com/dualitech/devops-anchor-app/issues ou escreva para suporte@dualitech.com.br, dizendo o passo, a mensagem de erro e a versão do macOS.

No macOS, as ferramentas vêm pelo Homebrew e o Docker pelo Docker Desktop. O Homebrew instala a versão mais recente de cada ferramenta; o `make doctor` confere se ela atende ao mínimo do curso.

### 5.1 Ferramentas da Apple e Homebrew

Instale as ferramentas de linha de comando da Apple (trazem `git` e `make`):

```bash
xcode-select --install
```

Instale o Homebrew com o comando oficial de brew.sh:

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

No fim, o instalador mostra os próximos passos para colocar o `brew` no PATH. Execute os comandos que ele indicar e abra um novo terminal.

### 5.2 Ferramentas do curso

```bash
brew install jq go kubectl k3d
brew tap hashicorp/tap
brew install hashicorp/tap/terraform
```

### 5.3 AWS CLI

Instalador oficial da AWS para macOS. O bloco baixa o pacote numa pasta temporária e volta para a sua pasta pessoal no fim:

```bash
cd "$(mktemp -d)"
curl -fsSL https://awscli.amazonaws.com/AWSCLIV2.pkg -o AWSCLIV2.pkg
sudo installer -pkg ./AWSCLIV2.pkg -target /
aws --version
cd ~
```

### 5.4 Docker Desktop

Baixe o Docker Desktop para o seu processador, abra o arquivo `Docker.dmg`, arraste o Docker para Aplicativos e abra-o uma vez:

- Apple Silicon (M1 em diante): https://desktop.docker.com/mac/main/arm64/Docker.dmg
- Intel: https://desktop.docker.com/mac/main/amd64/Docker.dmg

O Docker Desktop é gratuito para uso pessoal, educação e empresas com menos de 250 funcionários e menos de US$ 10 milhões de receita anual.

### 5.5 AWS Emulator

No macOS, o AWS Emulator roda dentro do Docker. O passo a passo está no material de apoio do Módulo 04; ele não é necessário antes disso.

---

## 6. Conferência final

### 6.1 Autor dos commits

Configure o nome e o e-mail que aparecem nos seus commits. Troque os textos entre `<` e `>` antes de teclar Enter: edite num bloco de notas antes de colar, ou cole e corrija com as setas do teclado.

```bash
git config --global user.name "<Seu Nome>"
git config --global user.email "<voce@exemplo.com>"
```

### 6.2 Chave SSH no GitHub

O curso usa SSH para falar com o GitHub: com a chave cadastrada, você clona e envia (`git push`) sem digitar usuário nem token. Os passos seguem a documentação do GitHub.

Crie a chave. Troque o e-mail pelo mesmo da seção 6.1:

```bash
ssh-keygen -t ed25519 -C "<voce@exemplo.com>"
```

O comando faz três perguntas:
- onde salvar a chave: tecle Enter para aceitar o lugar padrão (`~/.ssh/id_ed25519`). Se ele avisar que o arquivo já existe, responda `n` e use a chave que você já tem;
- a senha da chave (*passphrase*), duas vezes. Crie uma senha e guarde-a: ela protege a chave se alguém tiver acesso ao seu computador. Os caracteres não aparecem enquanto você digita.

Ligue o agente SSH, que guarda a senha da chave enquanto o terminal estiver aberto, e mostre a chave pública:

```bash
eval "$(ssh-agent -s)"
ssh-add ~/.ssh/id_ed25519
cat ~/.ssh/id_ed25519.pub
```

O `ssh-add` pede a senha da chave. A última linha mostra a chave **pública**, que começa com `ssh-ed25519`: é ela que vai para o GitHub. O arquivo sem `.pub` é a chave privada; ela nunca sai do seu computador.

Cadastre a chave no GitHub:
1. Abra https://github.com/settings/keys e clique em **New SSH key**.
2. Em **Title**, dê um nome que identifique o computador (por exemplo, `notebook-wsl`). Em **Key type**, deixe **Authentication Key**.
3. Em **Key**, cole a linha inteira mostrada pelo `cat` e clique em **Add SSH key**.

Teste a conexão:

```bash
ssh -T git@github.com
```

Na primeira vez, o terminal pergunta se você confia no servidor e mostra uma impressão digital. Confira se ela é a que o GitHub publica para chaves ED25519 e só então responda `yes`:

```text
SHA256:+DiY3wvvV6TuJJhbpZisF/zLDA0zPMSvHdkr4UvCOqU
```

A resposta esperada é `Hi <seu-usuario>! You've successfully authenticated, but GitHub does not provide shell access.` Ela confirma o acesso; a parte do "shell access" é normal.

> **A cada terminal novo**, o agente começa vazio. Sem ele, o Git pede a senha da chave em cada `git push` ou `git pull`. Para digitar a senha uma vez só por terminal, rode de novo `eval "$(ssh-agent -s)"` e `ssh-add ~/.ssh/id_ed25519`.

### 6.3 Projeto e make doctor

Faça o fork de `dualitech/devops-anchor-app` na sua conta do GitHub (botão **Fork** na página do repositório).

Guarde o seu usuário do GitHub numa variável. Este é o único bloco que você edita: troque `<seu-usuario>` pelo seu usuário, sem os `<` `>`:

```bash
GITHUB_USER=<seu-usuario>
```

Agora copie o bloco abaixo inteiro, sem mudar nada. Ele vai para a sua pasta pessoal (`~`), clona o seu fork por SSH e roda o diagnóstico:

```bash
cd ~
git clone "git@github.com:$GITHUB_USER/devops-anchor-app.git"
cd ~/devops-anchor-app
make doctor
```

O projeto fica em `~/devops-anchor-app`. O `~` é a sua pasta pessoal no Linux (`/home/<seu-usuario-do-linux>`); para ver em que pasta o terminal está, rode `pwd`.

O `make doctor` só lê a máquina; não instala nem altera nada. O resultado esperado termina com `Ambiente pronto`. Avisos (em amarelo) não impedem o curso; falhas (em vermelho) precisam ser corrigidas.

> O fork de um repositório público é sempre público. Não commite dados pessoais, senhas, chaves ou tokens.

---

## 7. Problemas comuns

**`permission denied while trying to connect to the Docker daemon socket`**
O seu usuário ainda não está no grupo `docker`, ou o terminal foi aberto antes de entrar nele. Rode o `usermod` da seção 4.2, feche o terminal e abra de novo.

**`Cannot connect to the Docker daemon` no WSL**
O serviço do Docker não está rodando, quase sempre porque o systemd está desligado. Veja a seção 3.3.

**`go: command not found` depois de instalar o Go**
O PATH ainda não foi recarregado. Rode `source ~/.profile` ou abra um novo terminal.

**`gpg: BAD signature` no AWS Emulator**
O download veio corrompido. Apague o pacote, baixe de novo e confira outra vez. Não instale um pacote com assinatura inválida.

**O `make doctor` aponta a memória do WSL abaixo do mínimo**
Ajuste o `.wslconfig` (seção 3.2) e rode `wsl --shutdown` no PowerShell.

**Docker Desktop e Docker Engine no mesmo WSL**
Use só um. Veja a seção 3.5.

**`Duplicated config key 'boot.systemd' in /etc/wsl.conf` ao abrir o WSL**
O trecho que liga o systemd foi acrescentado duas vezes ao `/etc/wsl.conf`. Veja o arquivo com os números das linhas:

```bash
cat -n /etc/wsl.conf
```

Apague a segunda ocorrência das linhas `[boot]` e `systemd=true`, trocando `<linha>` pelo número da linha do segundo `[boot]` mostrado acima:

```bash
sudo sed -i '<linha>,+1d' /etc/wsl.conf
```

Confira com `cat /etc/wsl.conf` que cada seção aparece uma vez só e, no PowerShell, rode `wsl --shutdown`.

**`Permission denied (publickey)` no `ssh -T` ou no `git clone`**
O GitHub não reconheceu a sua chave. Confira se a chave pública está em https://github.com/settings/keys e se o agente tem a chave carregada: `ssh-add -l` deve listar uma chave `ED25519`. Se disser que não há chaves, rode `eval "$(ssh-agent -s)"` e `ssh-add ~/.ssh/id_ed25519` e teste de novo.

**`ssh: connect to host github.com port 22: Connection timed out`**
A rede bloqueia a porta 22, comum em empresas e faculdades. O GitHub aceita SSH pela porta 443, no endereço `ssh.github.com`. Acrescente esta configuração e teste de novo:

```bash
printf 'Host github.com\nHostname ssh.github.com\nPort 443\nUser git\n' >> ~/.ssh/config
ssh -T git@github.com
```

Na primeira conexão pela porta 443, o terminal pergunta de novo se você confia no servidor: confira a mesma impressão digital da seção 6.2 antes de responder `yes`.

**O Git pede a senha da chave a cada comando**
O agente SSH não está com a chave carregada neste terminal. Rode `eval "$(ssh-agent -s)"` e `ssh-add ~/.ssh/id_ed25519` (veja o aviso no fim da seção 6.2).

**Clonei o projeto no lugar errado**
Acontece quando o `git clone` roda com o terminal numa pasta temporária, por exemplo depois de um bloco da seção 4. O `make doctor` avisa quando o projeto está fora da sua pasta pessoal. Para achar o clone:

```bash
find /tmp -maxdepth 2 -type d -name devops-anchor-app
```

Mova a pasta que aparecer para a sua pasta pessoal, trocando `<pasta>` pelo caminho mostrado:

```bash
mv <pasta> ~/devops-anchor-app
```

Se preferir, apague o clone errado e repita a seção 6.3.

**O problema não está aqui?**
Abra uma issue em https://github.com/dualitech/devops-anchor-app/issues ou escreva para suporte@dualitech.com.br, com o passo do guia, a mensagem de erro completa e o seu sistema (Windows com WSL, Linux ou macOS). Não envie senhas, chaves ou tokens.

---

## Fontes oficiais

- WSL: https://learn.microsoft.com/windows/wsl/install · https://learn.microsoft.com/windows/wsl/wsl-config · https://learn.microsoft.com/windows/wsl/systemd · https://learn.microsoft.com/windows/wsl/filesystems
- Docker Engine: https://docs.docker.com/engine/install/ubuntu/ · https://docs.docker.com/engine/install/debian/ · https://docs.docker.com/engine/install/linux-postinstall/
- Docker Desktop para Mac: https://docs.docker.com/desktop/setup/install/mac-install/
- Go: https://go.dev/doc/install · https://go.dev/dl/
- Terraform: https://developer.hashicorp.com/terraform/install
- kubectl: https://kubernetes.io/docs/tasks/tools/install-kubectl-linux/ · https://kubernetes.io/docs/tasks/tools/install-kubectl-macos/
- k3d: https://k3d.io/stable/
- AWS CLI: https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html
- AWS Emulator: https://docs.aws.amazon.com/emulator/latest/userguide/getting-started-linux.html
- Homebrew: https://brew.sh
