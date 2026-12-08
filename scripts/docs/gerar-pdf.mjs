// make docs-pdf: gera o PDF do guia de instalação a partir de docs/instalacao-manual.md.
// Uso: node scripts/docs/gerar-pdf.mjs [--fonte <arquivo.md>] [--saida <arquivo.pdf>] [--html <arquivo.html>]
//
// O Markdown é a fonte; o PDF nunca é editado à mão. Sem dependências: converte só o Markdown
// que o guia usa (títulos, parágrafos, listas, tabelas, citações, blocos de código, `código`,
// **negrito**, *itálico*, links e URLs) e imprime com um Chrome ou Chromium local
// (variável CHROME, o Chromium do Playwright em ~/.cache ou um chrome/chromium no PATH).
//
// Os blocos de código são feitos para copiar do PDF: texto real (não imagem), fonte monoespaçada
// sem ligaduras, sem hifenização, sem quebra automática de linha e nunca partidos entre páginas.

import { execFileSync } from 'node:child_process';
import { existsSync, mkdirSync, mkdtempSync, readFileSync, readdirSync, writeFileSync } from 'node:fs';
import { homedir, tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const raiz = resolve(dirname(fileURLToPath(import.meta.url)), '../..');
const arg = (nome, padrao) => {
  const i = process.argv.indexOf(nome);
  return i > -1 ? process.argv[i + 1] : padrao;
};
const fonte = resolve(arg('--fonte', join(raiz, 'docs/instalacao-manual.md')));
const saida = resolve(arg('--saida', join(raiz, 'dist/instalacao-manual.pdf')));
const htmlSaida = resolve(arg('--html', join(mkdtempSync(join(tmpdir(), 'guia-')), 'guia.html')));
const online = 'https://github.com/dualitech/devops-anchor-app/blob/main/docs/instalacao-manual.md';

const chrome = () => {
  if (process.env.CHROME) return process.env.CHROME;
  const base = join(homedir(), '.cache/ms-playwright');
  const versoes = existsSync(base) ? readdirSync(base).filter((d) => /^chromium-\d+$/.test(d)).sort().reverse() : [];
  for (const v of versoes) {
    const c = join(base, v, 'chrome-linux64/chrome');
    if (existsSync(c)) return c;
  }
  for (const nome of ['google-chrome', 'chromium', 'chromium-browser']) {
    try {
      return execFileSync('which', [nome], { encoding: 'utf8' }).trim();
    } catch {}
  }
  throw new Error('Chrome não encontrado: defina CHROME=/caminho/do/chrome');
};

// ---------- Markdown mínimo ----------
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
const inline = (s) => {
  // Separa os trechos de código para não formatar o que está dentro deles.
  const partes = s.trim().split(/(`[^`]+`)/);
  return partes
    .map((p) => {
      if (/^`[^`]+`$/.test(p)) return `<code>${esc(p.slice(1, -1))}</code>`;
      return esc(p)
        .replace(/\[([^\]]+)\]\(([^)]+)\)/g, '<a href="$2">$1</a>')
        .replace(/(^|[\s(])(https?:\/\/[^\s<)]+[^\s<).,;:])/g, '$1<a href="$2">$2</a>')
        .replace(/\*\*(.+?)\*\*/g, '<strong>$1</strong>')
        .replace(/\*(.+?)\*/g, '<em>$1</em>');
    })
    .join('');
};

// Âncora no estilo do GitHub: minúsculas, sem pontuação, espaços viram hífens.
const ancora = (t) => t.toLowerCase().replace(/[^\p{L}\p{N}\s_-]/gu, '').trim().replace(/\s/g, '-');

const linhas = readFileSync(fonte, 'utf8').replace(/\r/g, '').split('\n');
const blocos = [];
for (let i = 0; i < linhas.length; ) {
  const l = linhas[i];
  if (!l.trim()) { i++; continue; }
  const junta = (teste) => { const r = []; while (i < linhas.length && teste(linhas[i])) r.push(linhas[i++]); return r; };
  if (/^<!--.*-->$/.test(l.trim())) { i++; }
  else if (/^```/.test(l)) {
    const lang = l.slice(3).trim();
    const corpo = [];
    i++;
    while (i < linhas.length && !/^```$/.test(linhas[i])) corpo.push(linhas[i++]);
    i++;
    blocos.push({ t: 'code', lang, v: corpo.join('\n') });
  }
  else if (/^# /.test(l)) { blocos.push({ t: 'h1', v: l.slice(2) }); i++; }
  else if (/^## /.test(l)) { blocos.push({ t: 'h2', v: l.slice(3) }); i++; }
  else if (/^### /.test(l)) { blocos.push({ t: 'h3', v: l.slice(4) }); i++; }
  else if (/^---+$/.test(l.trim())) { blocos.push({ t: 'hr' }); i++; }
  else if (/^>/.test(l)) blocos.push({ t: 'citacao', v: junta((x) => /^>/.test(x)).map((x) => x.replace(/^>\s?/, '')).join(' ') });
  else if (/^\|/.test(l)) blocos.push({ t: 'tabela', v: junta((x) => /^\|/.test(x)) });
  else if (/^- /.test(l)) blocos.push({ t: 'ul', v: junta((x) => /^- /.test(x)).map((x) => x.slice(2)) });
  else if (/^\d+\. /.test(l)) blocos.push({ t: 'ol', v: junta((x) => /^\d+\. /.test(x)).map((x) => x.replace(/^\d+\. /, '')) });
  else blocos.push({ t: 'p', v: junta((x) => x.trim() && !/^(#|>|\||---|- |\d+\. |```|<!--)/.test(x)).join(' ') });
}

const rotulos = {
  bash: 'Terminal',
  powershell: 'PowerShell (Windows)',
  ini: 'Conteúdo do arquivo',
  text: 'Saída esperada',
};

const celulas = (linha) => linha.trim().replace(/^\||\|$/g, '').split('|').map((c) => c.trim());
const tabela = (ls) => {
  const [cab, , ...corpo] = ls.map(celulas);
  const th = cab.map((c) => `<th scope="col">${inline(c)}</th>`).join('');
  const tr = corpo.map((r) => `<tr>${r.map((c) => `<td>${inline(c)}</td>`).join('')}</tr>`).join('');
  return `<table><thead><tr>${th}</tr></thead><tbody>${tr}</tbody></table>`;
};

// Seção atual, para o link "copiar online" de cada bloco apontar para o título mais próximo.
let secao = '';
const render = (b) => {
  if (b.t === 'h2' || b.t === 'h3') secao = ancora(b.v);
  switch (b.t) {
    case 'h2': {
      const [, n, resto] = b.v.match(/^(\d+)\.\s*(.*)$/) ?? [, '', b.v];
      return `<h2>${n ? `<span class="num">${n.padStart(2, '0')}</span>` : ''}<span>${inline(resto)}</span>`
        + `<a class="online" href="${online}#${ancora(b.v)}">ver online</a></h2>`;
    }
    case 'h3': return `<h3>${inline(b.v)}</h3>`;
    case 'p': return `<p>${inline(b.v)}</p>`;
    case 'citacao': return `<blockquote>${inline(b.v)}</blockquote>`;
    case 'tabela': return tabela(b.v);
    case 'ul': return `<ul>${b.v.map((x) => `<li>${inline(x)}</li>`).join('')}</ul>`;
    case 'ol': return `<ol>${b.v.map((x) => `<li>${inline(x)}</li>`).join('')}</ol>`;
    case 'code': {
      const classe = b.lang === 'text' ? 'saida' : b.lang === 'ini' ? 'arquivo' : 'comando';
      const rotulo = rotulos[b.lang] ?? 'Código';
      // PDF não acessa a área de transferência: o link leva ao bloco no GitHub, que tem botão de copiar.
      const copiar = classe === 'saida' ? '' : `<a class="copiar" href="${online}#${secao}">copiar online ↗</a>`;
      return `<figure class="bloco ${classe}"><figcaption><span>${rotulo}</span>${copiar}</figcaption><pre><code>${esc(b.v)}</code></pre></figure>`;
    }
    case 'hr': return '';
  }
};

// Abertura: título, linha de subtítulo e parágrafos até o primeiro ---.
const corte = blocos.findIndex((b) => b.t === 'hr');
const [titulo, subtitulo, ...introducao] = blocos.slice(0, corte);
const secoes = [];
for (const b of blocos.slice(corte + 1)) {
  if (b.t === 'h2') secoes.push([b]);
  else if (b.t !== 'hr' && secoes.length) secoes.at(-1).push(b);
}

const logo = '<svg viewBox="0 0 64 64" width="34" height="34" aria-hidden="true"><rect width="64" height="64" rx="12" fill="#0B0F14"/><rect x="16" y="14" width="12" height="36" fill="#22D3EE"/><path d="M32 20h9a7 7 0 0 1 7 7v10a7 7 0 0 1-7 7h-9z" fill="#8B5CF6"/></svg>';
const textoTitulo = titulo.v.replace(/\*/g, '');

const css = `
@page{size:A4;margin:14mm 14mm 16mm;@bottom-right{content:counter(page) " / " counter(pages);font:400 8pt "Ubuntu Sans","Ubuntu",sans-serif;color:#8C99AA}
  @bottom-left{content:"Duali Tech · Guia de instalação do ambiente";font:400 8pt "Ubuntu Sans","Ubuntu",sans-serif;color:#8C99AA}}
*{box-sizing:border-box}
html{-webkit-print-color-adjust:exact;print-color-adjust:exact}
body{margin:0;font:400 10pt/1.5 "Ubuntu Sans","Ubuntu",system-ui,sans-serif;color:#1B2430;hyphens:none}
strong{font-weight:700;color:#0B0F14}
a{color:#0E7490;text-decoration:none;word-break:break-all}
.faixa{background:#0B0F14;color:#E6EDF3;border-radius:10px;padding:16pt 18pt 15pt;margin-bottom:12pt;position:relative;overflow:hidden}
.faixa::after{content:"";position:absolute;right:-30pt;top:-30pt;width:140pt;height:140pt;border-radius:50%;background:radial-gradient(circle,rgba(139,92,246,.35),transparent 70%)}
.marca{display:flex;align-items:center;gap:8pt;font-size:11.5pt;font-weight:800;line-height:1;color:#E6EDF3;margin-bottom:12pt}
.marca span{font-weight:400}
h1{font-size:22pt;line-height:1.15;letter-spacing:-.02em;margin:0 0 8pt;font-weight:800;color:#fff}
.faixa p{margin:0 0 6pt;color:#A7B3C2}
.faixa p strong{color:#22D3EE}
.faixa .versao-online{margin:8pt 0 0;color:#CBD5E1;font-size:9pt}
.faixa .versao-online a{color:#22D3EE}
.intro p{margin:0 0 6pt}
section{margin-top:12pt}
section.nova{break-before:page}
h2{display:flex;align-items:baseline;gap:8pt;font-size:14pt;letter-spacing:-.01em;margin:0 0 6pt;color:#0B0F14;break-after:avoid}
h2 .num{font:700 10pt/1 "Ubuntu Sans Mono","Ubuntu Mono",monospace;color:#fff;background:#6D28D9;border-radius:5px;padding:3pt 5pt}
h2 .online{margin-left:auto;font:400 8pt "Ubuntu Sans","Ubuntu",sans-serif;color:#0E7490;word-break:normal}
h3{font-size:11pt;margin:10pt 0 4pt;color:#4C1D95;break-after:avoid}
p{margin:0 0 6pt}
ul,ol{margin:2pt 0 8pt;padding-left:16pt}
li{margin:2pt 0}
code{font:500 .9em "Ubuntu Sans Mono","Ubuntu Mono","DejaVu Sans Mono",monospace;font-variant-ligatures:none;background:#EEF1F5;border-radius:3pt;padding:0 2pt}
blockquote{margin:6pt 0 8pt;background:#F4F1FD;border-left:3pt solid #6D28D9;border-radius:4pt;padding:5pt 8pt;break-inside:avoid}
table{width:100%;border-collapse:collapse;margin:4pt 0 8pt;font-size:9.2pt}
tr{break-inside:avoid}
thead{display:table-header-group}
th,td{border:.6pt solid #C9D2DD;padding:3.5pt 6pt;text-align:left;vertical-align:top}
thead th{background:#EEF2F6;font-weight:700;color:#0B0F14}
.bloco{margin:4pt 0 8pt;break-inside:avoid;border-radius:6pt;overflow:hidden;border:.6pt solid #C9D2DD}
.bloco figcaption{display:flex;justify-content:space-between;align-items:center;font:700 7.5pt/1 "Ubuntu Sans","Ubuntu",sans-serif;letter-spacing:.06em;text-transform:uppercase;padding:4pt 8pt}
.bloco figcaption .copiar{color:inherit;text-decoration:none;letter-spacing:.02em;text-transform:none;font-weight:400;opacity:.85}
.bloco pre{margin:0;padding:6pt 8pt 7pt;white-space:pre;overflow:hidden}
.bloco pre code{display:block;background:none;padding:0;border-radius:0;font:400 8.2pt/1.45 "Ubuntu Sans Mono","Ubuntu Mono","DejaVu Sans Mono",monospace;font-variant-ligatures:none;hyphens:none}
.comando{border-color:#0B0F14}
.comando figcaption{background:#0B0F14;color:#22D3EE}
.comando pre{background:#111821;color:#E6EDF3}
.arquivo figcaption{background:#EEF2F6;color:#4C1D95}
.arquivo pre{background:#F8FAFC}
.saida figcaption{background:#EEF2F6;color:#4A5768}
.saida pre{background:#F8FAFC;color:#4A5768}
`;

// Cada seção principal (Windows, Linux, macOS, conferência) começa numa página nova.
const novaPagina = (titulo) => /^(3|4|5|6)\./.test(titulo);
const secaoHtml = (s) =>
  `<section${novaPagina(s[0].v) ? ' class="nova"' : ''}>${s.map(render).join('')}</section>`;

const html = `<!DOCTYPE html>
<html lang="pt-BR"><head><meta charset="utf-8"><title>${esc(textoTitulo)}</title>
<meta name="author" content="Duali Tech"><style>${css}</style></head>
<body>
<header class="faixa">
  <div class="marca">${logo}<div>Duali <span>Tech</span></div></div>
  <h1>${inline(titulo.v)}</h1>
  <p>${inline(subtitulo.v)}</p>
  <p class="versao-online">Versão online, sempre atualizada e com botão de copiar: <a href="${online}">${online}</a></p>
</header>
<div class="intro">${introducao.map(render).join('')}</div>
<main>${secoes.map(secaoHtml).join('')}</main>
</body></html>`;

mkdirSync(dirname(saida), { recursive: true });
writeFileSync(htmlSaida, html);
execFileSync(chrome(), [
  '--headless', '--disable-gpu', '--no-sandbox', '--no-pdf-header-footer',
  // Sem as tags de acessibilidade: com elas, alguns visualizadores juntam as linhas dos blocos ao copiar.
  '--disable-pdf-tagging',
  '--generate-pdf-document-outline', `--print-to-pdf=${saida}`, `file://${htmlSaida}`,
], { stdio: ['ignore', 'ignore', 'pipe'] });
console.log(`ok    ${saida}`);
console.log(`      HTML intermediário: ${htmlSaida}`);
