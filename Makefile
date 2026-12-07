# devops-anchor-app: comandos do curso "Além do Código".
# Rode `make` ou `make help` para ver a lista.

SHELL := /usr/bin/env bash
.DEFAULT_GOAL := help

.PHONY: help doctor emu-up emu-down emu-status emu-env \
        local-up local-down aws-up aws-destroy check-bill

help: ## Mostra os comandos disponíveis
	@awk 'BEGIN {FS = ":.*## "} /^[a-zA-Z_-]+:.*## / {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}' $(MAKEFILE_LIST)

doctor: ## Confere se a máquina está pronta para o curso (só lê, não instala)
	@bash scripts/doctor.sh

# ---------------------------------------------------------------- AWS Emulator (Módulo 04)

emu-up: ## Sobe o AWS Emulator local (os recursos ficam em memória)
	@bash scripts/emulator.sh up

emu-down: ## Para o AWS Emulator e apaga os recursos emulados
	@bash scripts/emulator.sh down

emu-status: ## Mostra se o AWS Emulator está rodando
	@bash scripts/emulator.sh status

emu-env: ## Imprime as variáveis do emulador. Uso: eval "$(make -s emu-env)"
	@bash scripts/emulator.sh env

# ---------------------------------------------------------------- construídos durante o curso

local-up: ## Sobe o ambiente local (você cria no Módulo 03)
	@echo "Ainda não existe: você cria este comando no Módulo 03 (Docker Compose)."; exit 1

local-down: ## Derruba o ambiente local (você cria no Módulo 03)
	@echo "Ainda não existe: você cria este comando no Módulo 03 (Docker Compose)."; exit 1

check-bill: ## Procura recursos AWS ligados que geram custo (você cria na Aula 2.4)
	@echo "Ainda não existe: você cria este comando na Aula 2.4 (finops/audit-waste.sh)."; exit 1

aws-up: ## Cria a infraestrutura na AWS real (você cria na Aula 4.2)
	@echo "Ainda não existe: você cria este comando na Aula 4.2."; exit 1

aws-destroy: ## Destrói a infraestrutura na AWS real (você cria na Aula 4.2)
	@echo "Ainda não existe: você cria este comando na Aula 4.2."; exit 1
