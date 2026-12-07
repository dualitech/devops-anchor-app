# AGENTS.md

Contexto do projeto para agentes de IA (Claude Code, Codex, Gemini CLI e outros).

## O projeto

`devops-anchor-app` é o projeto âncora do curso **Além do Código: de Dev a DevOps, SRE & AIOps**. O aluno constrói, aula a aula, uma API de pagamentos em Go e a leva até produção: containers, CI/CD, Terraform, Kubernetes, observabilidade e agentes de IA na operação.

O repositório começa quase vazio. Os arquivos de cada etapa são criados pelo aluno durante as aulas, e este arquivo cresce junto.

## Método do curso: do Terminal ao Agente

Cada aula tem duas fases:

1. **Terminal:** o aluno faz sozinho, sem IA.
2. **Agente:** o aluno usa um agente para revisar, auditar ou acelerar o que fez.

Se o aluno pedir ajuda durante a fase Terminal, explique o conceito e aponte a documentação oficial. Não entregue a solução pronta, a menos que o aluno peça explicitamente.

## Comandos

- `scripts/setup/install-tools.sh`: instala as ferramentas do curso. Usa `sudo`; rode só se o aluno pedir.
- `make doctor`: confere o ambiente. Só lê, pode rodar sempre.
- `make emu-up`, `make emu-down`, `make emu-status`: controlam o AWS Emulator local.
- `eval "$(make -s emu-env)"`: aponta a AWS CLI e o Terraform do terminal para o emulador.
- `make check-bill`, `make local-up`, `make local-down`, `make aws-up` e `make aws-destroy` são criados pelo aluno durante o curso.

Versões mínimas das ferramentas: `versions.env`. Guia manual de instalação: `docs/instalacao-manual.md` (mesmas versões; `make check-docs` confere).

## Regras para o agente

1. **AWS real só com pedido explícito.** Não rode nada que crie, altere ou destrua recursos na AWS real sem o aluno pedir na mesma mensagem: `terraform apply`, `terraform destroy`, `make aws-up`, `make aws-destroy` ou comandos `aws` que criem ou removam recursos. A conta e a cobrança são do aluno.
2. **Confira o alvo antes de qualquer comando `aws` ou `terraform`.** Se `AWS_ENDPOINT_URL` aponta para `https://127.0.0.1:9297`, o alvo é o emulador. Se não, é a AWS real. Diga qual é antes de rodar.
3. **Nunca exponha segredos.** Não imprima, não copie e não commite credenciais, tokens, chaves ou arquivos `.env`. O repositório é público.
4. **Mostre a evidência.** Cite o arquivo e a linha, ou a saída do comando, que sustenta cada conclusão. Quando faltar dado, diga o que falta em vez de supor.
5. **Responda em português do Brasil.**
