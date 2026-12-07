"""Confere se cada linha de comando do guia sai igual quando copiada do PDF.

Uso: python3 scripts/docs/conferir-pdf.py docs/instalacao-manual.md <texto-extraido-do-pdf.txt>
O texto vem de `pdftotext <pdf> <txt>` (pacote poppler-utils). Espaços no início da linha são
ignorados: em comandos com continuação (\\), a indentação não muda o resultado.
"""

import re
import sys

guia, texto = sys.argv[1], sys.argv[2]
md = open(guia, encoding="utf-8").read()
pdf = {linha.strip() for linha in open(texto, encoding="utf-8").read().splitlines()}

total = 0
divergentes = []
for corpo in re.findall(r"```(?:bash|powershell|ini)\n(.*?)\n```", md, re.S):
    for linha in corpo.splitlines():
        if not linha.strip():
            continue
        total += 1
        if linha.strip() not in pdf:
            divergentes.append(linha.strip())

for linha in divergentes:
    print(f"DIVERGENTE  {linha}")
suspeitos = [c for c in "“”‘’ﬁﬂ–—" if c in "".join(pdf)]
for c in suspeitos:
    print(f"SUSPEITO  o PDF contém o caractere {c!r}, que quebra comandos copiados")

if divergentes or suspeitos:
    sys.exit(1)
print(f"OK  as {total} linhas de comando saem iguais do PDF.")
