# devops-anchor-app

Projeto âncora do curso **Além do Código: de Dev a DevOps, SRE & AIOps**, da [Duali Tech](https://dualitech.com.br).

Você constrói, aula a aula, uma API de pagamentos em Go e leva o mesmo código do terminal à produção: containers, CI/CD, Terraform, Kubernetes, observabilidade e agentes de IA na operação. No fim, o repositório vira o seu portfólio.

> **Este repositório começa quase vazio de propósito.** Os arquivos de cada etapa são criados por você durante as aulas.

## Começando

1. **Faça um fork** deste repositório na sua conta do GitHub.
   > O fork de um repositório público é sempre público. Não commite dados pessoais, senhas, chaves ou tokens: tudo o que você enviar fica visível para qualquer pessoa.
2. **Crie a sua chave SSH e cadastre no GitHub**, seguindo a seção 6.2 do [guia de instalação](docs/instalacao-manual.md#62-chave-ssh-no-github). No Debian, instale antes o mínimo: `sudo apt-get install -y git make openssh-client`.
3. **Clone o seu fork por SSH** na sua pasta pessoal. No Windows, clone dentro do Linux do WSL, não em `/mnt/c/`: o acesso ao disco do Windows é bem mais lento. Troque `<seu-usuario>` no primeiro bloco e copie o segundo inteiro:
   ```bash
   GITHUB_USER=<seu-usuario>
   ```
   ```bash
   cd ~
   git clone "git@github.com:$GITHUB_USER/devops-anchor-app.git"
   cd ~/devops-anchor-app
   ```
4. **Instale as ferramentas** (Ubuntu ou Debian, inclusive no WSL2, e macOS com Homebrew):
   ```bash
   scripts/setup/install-tools.sh --dry-run   # mostra o que seria feito
   scripts/setup/install-tools.sh             # instala, perguntando antes
   ```
   O script mantém o que já estiver instalado numa versão aceita, confere os checksums e assinaturas publicados e segue a documentação oficial de cada ferramenta. Alguns passos pedem a sua senha (`sudo`).

   **Prefere fazer à mão?** O [guia de instalação](docs/instalacao-manual.md) explica cada passo e traz os comandos prontos para copiar, inclusive a preparação do WSL2 no Windows. Ele instala as mesmas versões do script. O PDF do guia está no material de apoio da Aula 0.1 e nas [releases](https://github.com/dualitech/devops-anchor-app/releases).
5. **Confira o ambiente:**
   ```bash
   make doctor
   ```
   O `make doctor` só lê a máquina; não instala nem altera nada. Corrija as falhas que ele apontar, seguindo a Aula 0.1, e rode de novo.

## Comandos

Rode `make` para ver a lista.

| Comando | O que faz | Disponível |
|---|---|---|
| `make doctor` | Confere sistema, memória, ferramentas e Git | Desde o início |
| `make emu-up` / `make emu-down` | Sobe e para o AWS Emulator local | Desde o início (usado no Módulo 04) |
| `make emu-status` | Mostra se o emulador está rodando | Desde o início |
| `eval "$(make -s emu-env)"` | Aponta a AWS CLI e o Terraform deste terminal para o emulador | Desde o início |
| `make check-bill` | Procura recursos AWS ligados que geram custo | Você cria na Aula 2.4 |
| `make local-up` / `make local-down` | Sobe e derruba o ambiente local | Você cria no Módulo 03 |
| `make aws-up` / `make aws-destroy` | Cria e destrói a infraestrutura na AWS real | Você cria na Aula 4.2 |

As versões mínimas que o `make doctor` confere e as versões que o script de instalação usa ficam em [`versions.env`](versions.env).

## Docker sem sudo

No Linux e no WSL, o curso usa o Docker Engine. Para rodar `docker` sem `sudo`, a documentação oficial manda adicionar o seu usuário ao grupo `docker`:

```bash
sudo usermod -aG docker "$USER"
```

Depois, feche e abra o terminal. Atenção: o grupo `docker` dá privilégios equivalentes aos de root na máquina ([documentação do Docker](https://docs.docker.com/engine/install/linux-postinstall/)). Use isso só no seu computador de estudo.

No macOS, o curso usa o Docker Desktop, que não precisa desse passo.

## AWS Emulator

No Módulo 04, o Terraform é testado primeiro no [AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/what-is-service.html), um emulador local e gratuito da própria AWS, e só depois na AWS real.

- Tudo fica em memória: ao rodar `make emu-down`, os recursos emulados somem.
- A telemetria do emulador fica desligada nos comandos deste projeto.
- O `make -s emu-env` tira as credenciais reais da AWS do terminal, para nenhum comando cair na sua conta por engano.

## Conta AWS

As aulas que usam a AWS real rodam na **sua** conta, e a AWS cobra diretamente de você pelo que for usado. Siga os procedimentos das aulas, configure o alerta de orçamento da Aula 2.4 e destrua o que criar.

## Agentes de IA

O contexto do projeto para agentes de IA está em [`AGENTS.md`](AGENTS.md). O Claude Code o lê pelo [`CLAUDE.md`](CLAUDE.md).

## Licença

[Apache 2.0](LICENSE).
