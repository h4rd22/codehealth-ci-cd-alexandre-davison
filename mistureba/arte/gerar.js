// Gera a arte original do Mistureba (ícone, capas, passes, produtos) em PNG.
const { chromium } = require('playwright');
const path = require('path');
const D = __dirname;
const OUT = path.join(D, 'out');
require('fs').mkdirSync(OUT, { recursive: true });

let uid = 0;
const id = (p) => `${p}${++uid}`;
const OUT_STROKE = '#2a1440';

// ---------- peças ----------
function sparkle(x, y, s, c = '#fff') {
  return `<path transform="translate(${x} ${y}) scale(${s})" d="M0,-10 C1.5,-2 2,-1.5 10,0 C2,1.5 1.5,2 0,10 C-1.5,2 -2,1.5 -10,0 C-2,-1.5 -1.5,-2 0,-10Z" fill="${c}"/>`;
}

function egg(x, y, s, c1, c2, spot = '#ffffff', rot = 0, glow = null) {
  const g = id('eg');
  return `<g transform="translate(${x} ${y}) rotate(${rot}) scale(${s})">
  <defs><radialGradient id="${g}" cx="35%" cy="30%" r="80%"><stop offset="0" stop-color="${c1}"/><stop offset="1" stop-color="${c2}"/></radialGradient></defs>
  ${glow ? `<ellipse cx="0" cy="6" rx="70" ry="84" fill="${glow}" opacity=".35" filter="url(#blur)"/>` : ''}
  <ellipse cx="0" cy="62" rx="40" ry="9" fill="#000" opacity=".18"/>
  <path d="M0,-60 C32,-60 50,-10 50,18 C50,48 28,62 0,62 C-28,62 -50,48 -50,18 C-50,-10 -32,-60 0,-60Z" fill="url(#${g})" stroke="${OUT_STROKE}" stroke-width="5"/>
  <ellipse cx="-18" cy="-6" rx="9" ry="12" fill="${spot}" opacity=".85"/>
  <ellipse cx="20" cy="20" rx="12" ry="9" fill="${spot}" opacity=".85"/>
  <ellipse cx="-8" cy="36" rx="6" ry="5" fill="${spot}" opacity=".85"/>
  <ellipse cx="14" cy="-30" rx="6" ry="7" fill="${spot}" opacity=".85"/>
  <path d="M-28,-24 C-24,-40 -14,-50 -4,-52" stroke="#fff" stroke-width="8" stroke-linecap="round" fill="none" opacity=".75"/>
  </g>`;
}

// Bichinho original: corpo redondo + detalhe por tipo
function critter(x, y, s, body, belly, tipo = 'basico', extra = {}) {
  const g = id('cb');
  const dark = OUT_STROKE;
  let top = '';
  if (tipo === 'coelho')
    top = `<path d="M-30,-48 C-44,-120 -14,-124 -12,-58Z" fill="${body}" stroke="${dark}" stroke-width="5"/><path d="M30,-48 C44,-120 14,-124 12,-58Z" fill="${body}" stroke="${dark}" stroke-width="5"/><path d="M-26,-60 C-34,-100 -20,-104 -18,-64Z" fill="${belly}"/><path d="M26,-60 C34,-100 20,-104 18,-64Z" fill="${belly}"/>`;
  if (tipo === 'tubarao') top = `<path d="M-10,-58 C0,-110 30,-110 34,-104 C20,-90 22,-70 26,-52Z" fill="${body}" stroke="${dark}" stroke-width="5"/>`;
  if (tipo === 'dragao')
    top = `<path d="M-34,-44 L-50,-92 L-16,-58Z" fill="#ffe27a" stroke="${dark}" stroke-width="5" stroke-linejoin="round"/><path d="M34,-44 L50,-92 L16,-58Z" fill="#ffe27a" stroke="${dark}" stroke-width="5" stroke-linejoin="round"/>
    <path d="M-62,0 C-120,-40 -120,30 -80,40 C-90,20 -76,10 -62,20Z" fill="${belly}" stroke="${dark}" stroke-width="5"/><path d="M62,0 C120,-40 120,30 80,40 C90,20 76,10 62,20Z" fill="${belly}" stroke="${dark}" stroke-width="5"/>`;
  if (tipo === 'gato')
    top = `<path d="M-50,-30 L-46,-92 L-8,-60Z" fill="${body}" stroke="${dark}" stroke-width="5" stroke-linejoin="round"/><path d="M50,-30 L46,-92 L8,-60Z" fill="${body}" stroke="${dark}" stroke-width="5" stroke-linejoin="round"/><path d="M-40,-46 L-40,-76 L-20,-58Z" fill="#ff9ec4"/><path d="M40,-46 L40,-76 L20,-58Z" fill="#ff9ec4"/>`;
  if (tipo === 'chifre')
    top = `<path d="M-8,-60 L0,-120 L8,-60Z" fill="url(#ouro)" stroke="${dark}" stroke-width="5" stroke-linejoin="round"/>`;
  if (tipo === 'antena')
    top = `<path d="M-14,-60 C-20,-90 -30,-96 -36,-100" stroke="${dark}" stroke-width="5" fill="none"/><circle cx="-38" cy="-102" r="10" fill="#fff36b" stroke="${dark}" stroke-width="4"/><path d="M14,-60 C20,-90 30,-96 36,-100" stroke="${dark}" stroke-width="5" fill="none"/><circle cx="38" cy="-102" r="10" fill="#fff36b" stroke="${dark}" stroke-width="4"/>`;
  const crown = extra.coroa
    ? `<g transform="translate(0 -70)"><path d="M-40,10 L-46,-34 L-22,-12 L0,-44 L22,-12 L46,-34 L40,10Z" fill="url(#ouro)" stroke="${dark}" stroke-width="5" stroke-linejoin="round"/><circle cx="0" cy="-8" r="7" fill="#ff4f7b" stroke="${dark}" stroke-width="3"/></g>`
    : '';
  const flip = extra.flip ? -1 : 1;
  const olhoX = extra.olhar || 0;
  return `<g transform="translate(${x} ${y}) scale(${s * flip} ${s})">
  <defs><radialGradient id="${g}" cx="35%" cy="28%" r="85%"><stop offset="0" stop-color="#ffffff" stop-opacity=".55"/><stop offset=".35" stop-color="${body}" stop-opacity="0"/></radialGradient></defs>
  <ellipse cx="0" cy="72" rx="62" ry="12" fill="#000" opacity=".18"/>
  ${top}
  <ellipse cx="-30" cy="60" rx="20" ry="13" fill="${body}" stroke="${dark}" stroke-width="5"/>
  <ellipse cx="30" cy="60" rx="20" ry="13" fill="${body}" stroke="${dark}" stroke-width="5"/>
  <path d="M0,-66 C50,-66 70,-30 70,8 C70,48 42,66 0,66 C-42,66 -70,48 -70,8 C-70,-30 -50,-66 0,-66Z" fill="${body}" stroke="${dark}" stroke-width="5"/>
  <path d="M0,-66 C50,-66 70,-30 70,8 C70,48 42,66 0,66 C-42,66 -70,48 -70,8 C-70,-30 -50,-66 0,-66Z" fill="url(#${g})"/>
  <ellipse cx="0" cy="30" rx="40" ry="28" fill="${belly}"/>
  <g transform="translate(${olhoX} 0)">
  <ellipse cx="-24" cy="-12" rx="17" ry="20" fill="#fff" stroke="${dark}" stroke-width="4"/>
  <ellipse cx="24" cy="-12" rx="17" ry="20" fill="#fff" stroke="${dark}" stroke-width="4"/>
  <ellipse cx="-21" cy="-9" rx="10" ry="13" fill="${dark}"/><ellipse cx="27" cy="-9" rx="10" ry="13" fill="${dark}"/>
  <circle cx="-17" cy="-15" r="4.5" fill="#fff"/><circle cx="31" cy="-15" r="4.5" fill="#fff"/>
  </g>
  <ellipse cx="-44" cy="12" rx="10" ry="6" fill="#ff6fa3" opacity=".6"/><ellipse cx="44" cy="12" rx="10" ry="6" fill="#ff6fa3" opacity=".6"/>
  <path d="M-14,14 C-8,26 8,26 14,14" stroke="${dark}" stroke-width="5" fill="#ff7a8a" stroke-linecap="round"/>
  ${extra.faixa ? `<path d="M-68,-36 C-30,-48 30,-48 68,-36 L66,-22 C30,-32 -30,-32 -66,-22Z" fill="${extra.faixa}" stroke="${dark}" stroke-width="4"/>` : ''}
  ${crown}
  </g>`;
}

const DEFS = `<defs>
<filter id="blur" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="14"/></filter>
<filter id="sombra" x="-20%" y="-20%" width="140%" height="140%"><feDropShadow dx="0" dy="8" stdDeviation="6" flood-color="#000" flood-opacity=".35"/></filter>
<linearGradient id="ouro" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="#fff6a8"/><stop offset=".5" stop-color="#ffcc2e"/><stop offset="1" stop-color="#f08a00"/></linearGradient>
<linearGradient id="arco" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#ff5b8a"/><stop offset=".25" stop-color="#ffb13b"/><stop offset=".5" stop-color="#fff35c"/><stop offset=".75" stop-color="#4fe39a"/><stop offset="1" stop-color="#5aa8ff"/></linearGradient>
<linearGradient id="diamante" x1="0" y1="0" x2="1" y2="1"><stop offset="0" stop-color="#e9fdff"/><stop offset=".5" stop-color="#7fe3ff"/><stop offset="1" stop-color="#3f8cff"/></linearGradient>
</defs>`;

function raios(w, h, cx, cy, c1, c2, n = 24) {
  let s = `<rect width="${w}" height="${h}" fill="${c1}"/>`;
  const R = Math.max(w, h) * 1.5;
  for (let i = 0; i < n; i += 2) {
    const a1 = (i / n) * Math.PI * 2, a2 = ((i + 1) / n) * Math.PI * 2;
    s += `<path d="M${cx},${cy} L${cx + R * Math.cos(a1)},${cy + R * Math.sin(a1)} L${cx + R * Math.cos(a2)},${cy + R * Math.sin(a2)}Z" fill="${c2}"/>`;
  }
  return s;
}

function nuvem(x, y, s) {
  return `<g transform="translate(${x} ${y}) scale(${s})" fill="#fff" opacity=".9"><circle cx="0" cy="0" r="40"/><circle cx="45" cy="-15" r="50"/><circle cx="95" cy="0" r="38"/><rect x="0" y="0" width="95" height="38"/></g>`;
}

function texto(x, y, size, str, fill = '#fff', stroke = OUT_STROKE, rot = 0, font = 'Luckiest Guy') {
  const sw = Math.max(6, size * 0.16);
  return `<g transform="translate(${x} ${y}) rotate(${rot})" filter="url(#sombra)"><text x="0" y="0" text-anchor="middle" font-family="${font}" font-size="${size}" fill="${fill}" stroke="${stroke}" stroke-width="${sw}" stroke-linejoin="round" paint-order="stroke" letter-spacing="2">${str}</text></g>`;
}

function arcoIris(cx, cy, r, w) {
  const cores = ['#ff5b6e', '#ff9f3b', '#ffe14d', '#57e389', '#4fb6ff', '#a77bff'];
  return cores.map((c, i) => `<path d="M${cx - (r - i * w)},${cy} A${r - i * w},${r - i * w} 0 0 1 ${cx + (r - i * w)},${cy}" stroke="${c}" stroke-width="${w + 1}" fill="none"/>`).join('');
}

function moeda(x, y, s) {
  return `<g transform="translate(${x} ${y}) scale(${s})"><circle r="30" fill="url(#ouro)" stroke="${OUT_STROKE}" stroke-width="5"/><circle r="19" fill="none" stroke="#e08a00" stroke-width="4"/><text y="11" text-anchor="middle" font-family="Luckiest Guy" font-size="30" fill="#c06a00">M</text></g>`;
}

function svg(w, h, conteudo) {
  return `<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}">${DEFS}${conteudo}</svg>`;
}

// ---------- cores dos bichos ----------
const C = {
  verde: ['#6fe07a', '#d8ffc9'], azul: ['#5ab8ff', '#d6efff'], rosa: ['#ff8fc7', '#ffe0f0'],
  roxo: ['#b07bff', '#eadcff'], laranja: ['#ffa94d', '#ffe6c7'], amarelo: ['#ffd93b', '#fff6c4'],
  ciano: ['#4fe3d0', '#d4fff8'], vermelho: ['#ff6b6b', '#ffe0e0'],
};

// ---------- imagens ----------
const imgs = {};

imgs.icone = [512, 512, () => svg(512, 512, `
  ${raios(512, 512, 256, 270, '#ffb52e', '#ffd25a', 28)}
  <circle cx="256" cy="280" r="190" fill="#fff6a8" opacity=".55" filter="url(#blur)"/>
  ${egg(256, 300, 2.7, '#fff6a8', '#ffb300', '#ffffff', 0, '#fff')}
  <path d="M120,260 L160,230 L190,262 L226,228 L256,262 L290,226 L322,262 L356,230 L392,262 L392,420 L120,420Z" fill="#fff" opacity="0"/>
  ${critter(256, 220, 1.35, ...C.rosa, 'coelho')}
  <path d="M128,300 L162,272 L196,302 L228,270 L260,302 L292,268 L324,302 L356,272 L388,300 C388,400 330,456 256,456 C182,456 128,400 128,300Z" fill="url(#ouro)" stroke="${OUT_STROKE}" stroke-width="12" stroke-linejoin="round"/>
  <ellipse cx="200" cy="370" rx="20" ry="16" fill="#fff" opacity=".8"/><ellipse cx="310" cy="400" rx="16" ry="12" fill="#fff" opacity=".8"/>
  ${sparkle(90, 110, 3)}${sparkle(430, 140, 2.4)}${sparkle(420, 380, 1.8, '#fff6a8')}${sparkle(80, 400, 2)}
  ${texto(256, 492, 64, 'MISTUREBA', '#fff')}
`)];

function capa(fundo, conteudo) {
  return () => svg(1920, 1080, fundo + conteudo);
}

const ceu = (c1, c2) => `${raios(1920, 1080, 960, 1300, c1, c2, 40)}
  ${nuvem(120, 160, 1.4)}${nuvem(1550, 120, 1.6)}${nuvem(1300, 330, 0.9)}${nuvem(380, 380, 0.8)}
  <path d="M0,820 C400,740 700,800 960,780 C1300,750 1600,720 1920,800 L1920,1080 L0,1080Z" fill="#6ad35f"/>
  <path d="M0,880 C500,820 900,880 1200,860 C1500,840 1700,830 1920,870 L1920,1080 L0,1080Z" fill="#4dbb4a"/>`;

imgs.capa1 = [1920, 1080, capa(ceu('#7fd4ff', '#a3e3ff'), `
  ${arcoIris(960, 900, 760, 34)}
  ${egg(330, 760, 1.6, '#e0f4ff', '#5ab8ff')}${egg(1590, 770, 1.7, '#ffe0f0', '#ff6fb0')}${egg(1180, 820, 1.1, '#fff6a8', '#ffb300')}${egg(700, 840, 1.0, '#eadcff', '#a06bff')}
  ${critter(520, 800, 1.6, ...C.verde, 'dragao')}
  ${critter(960, 790, 1.9, ...C.rosa, 'coelho', { coroa: true })}
  ${critter(1400, 800, 1.6, ...C.azul, 'tubarao', { flip: true })}
  ${critter(190, 900, 1.1, ...C.laranja, 'gato')}
  ${critter(1760, 910, 1.1, ...C.roxo, 'antena', { flip: true })}
  ${texto(960, 300, 230, 'MISTUREBA', 'url(#arco)')}
  ${texto(960, 450, 120, 'ROUBE E FUNDA!', '#fff36b')}
  ${sparkle(300, 330, 4)}${sparkle(1640, 360, 4.5)}${sparkle(1120, 560, 2.5)}${sparkle(780, 600, 2)}
`)];

imgs.capa2 = [1920, 1080, capa(ceu('#c49bff', '#d8bcff'), `
  ${critter(360, 620, 2.1, ...C.azul, 'tubarao')}
  ${texto(640, 650, 220, '+', '#fff')}
  ${critter(900, 620, 2.1, ...C.laranja, 'gato', { flip: true })}
  ${texto(1170, 650, 200, '=', '#fff')}
  <circle cx="1530" cy="600" r="300" fill="#fff36b" opacity=".6" filter="url(#blur)"/>
  ${critter(1530, 640, 3.0, '#ffd93b', '#fff6c4', 'chifre', { coroa: true })}
  ${sparkle(1300, 340, 4)}${sparkle(1780, 380, 3.5)}${sparkle(1760, 820, 2.5)}${sparkle(1290, 820, 2.2)}
  ${texto(960, 200, 150, 'FUNDA E CRIE', '#fff')}
  ${texto(960, 340, 130, 'MISTUREBAS RARAS!', '#fff36b')}
`)];

imgs.capa3 = [1920, 1080, capa(ceu('#ff9ec4', '#ffbedb'), `
  <circle cx="420" cy="640" r="230" fill="#ffd93b" opacity=".5" filter="url(#blur)"/>
  <circle cx="960" cy="640" r="230" fill="#7fe3ff" opacity=".5" filter="url(#blur)"/>
  <circle cx="1500" cy="640" r="250" fill="#ff7bd5" opacity=".5" filter="url(#blur)"/>
  ${critter(420, 680, 2.2, '#ffcc2e', '#fff3a6', 'gato')}
  ${critter(960, 680, 2.2, '#7fe3ff', '#e9fdff', 'chifre')}
  ${critter(1500, 680, 2.4, '#ff7bd5', '#fff36b', 'dragao', { flip: true })}
  ${texto(400, 960, 66, 'DOURADA x2', '#fff36b')}
  ${texto(960, 960, 66, 'DIAMANTE x3', '#bff6ff')}
  ${texto(1530, 960, 66, 'ARCO-ÍRIS x5', 'url(#arco)')}
  ${texto(960, 250, 170, 'MUTAÇÕES!', 'url(#arco)')}
  ${sparkle(250, 420, 3)}${sparkle(1120, 430, 3)}${sparkle(1700, 400, 3.5)}${sparkle(760, 470, 2)}
`)];

imgs.capa4 = [1920, 1080, capa(ceu('#6fe0b0', '#9cefcb'), `
  ${egg(380, 640, 2.4, '#e0f4ff', '#5ab8ff', '#fff', -12)}
  ${egg(1540, 640, 2.4, '#fff6a8', '#ffb300', '#fff', 12)}
  <g transform="translate(960 640)">
    <rect x="-300" y="-230" width="600" height="440" rx="40" fill="#fff" stroke="${OUT_STROKE}" stroke-width="12"/>
    ${[0, 1, 2].map((i) => `<rect x="-250" y="${-170 + i * 130}" width="80" height="80" rx="16" fill="#57e389" stroke="${OUT_STROKE}" stroke-width="8"/><path d="M-232,${-130 + i * 130} L-214,${-110 + i * 130} L-184,${-150 + i * 130}" stroke="#fff" stroke-width="14" fill="none" stroke-linecap="round" stroke-linejoin="round"/><rect x="-140" y="${-150 + i * 130}" width="${360 - i * 60}" height="40" rx="20" fill="#e6dcff"/>`).join('')}
  </g>
  ${critter(1230, 860, 1.4, ...C.verde, 'coelho', { flip: true })}
  ${critter(700, 880, 1.2, ...C.vermelho, 'antena')}
  ${texto(960, 230, 150, 'MISSÕES DIÁRIAS', '#fff')}
  ${texto(960, 1030, 100, 'OVO GRÁTIS A CADA 5 MIN!', '#fff36b')}
  ${sparkle(240, 330, 3)}${sparkle(1700, 330, 3)}
`)];

// ---------- passes e produtos (512) ----------
function cartao(c1, c2, conteudo, rotulo, corRotulo = '#fff') {
  return () => svg(512, 512, `${raios(512, 512, 256, 256, c1, c2, 24)}
  <circle cx="256" cy="240" r="170" fill="#fff" opacity=".35" filter="url(#blur)"/>
  ${conteudo}
  ${rotulo ? texto(256, 480, rotulo.length > 9 ? 62 : 80, rotulo, corRotulo) : ''}`);
}

imgs.passe_vip = [512, 512, cartao('#ffb52e', '#ffd25a', `${critter(256, 250, 1.9, '#ffd93b', '#fff6c4', 'gato', { coroa: true })}${moeda(90, 120, 1.4)}${moeda(420, 140, 1.2)}${moeda(410, 330, 1)}${sparkle(100, 330, 2.5)}`, 'VIP 2x', '#fff36b')];
imgs.passe_sortedupla = [512, 512, cartao('#57d36b', '#86e692', `
  <g transform="translate(256 220)" stroke="${OUT_STROKE}" stroke-width="8">
    <circle cx="-50" cy="-50" r="62" fill="#3ccf5a"/><circle cx="50" cy="-50" r="62" fill="#3ccf5a"/><circle cx="-50" cy="50" r="62" fill="#3ccf5a"/><circle cx="50" cy="50" r="62" fill="#3ccf5a"/>
    <path d="M0,60 C10,120 30,150 40,170" fill="none" stroke-width="14" stroke-linecap="round"/>
  </g>
  <circle cx="256" cy="220" r="40" fill="#7af08c"/>
  ${egg(120, 380, 0.9, '#fff6a8', '#ffb300')}${egg(400, 380, 0.9, '#ffe0f0', '#ff6fb0')}
  ${sparkle(110, 110, 2.5)}${sparkle(410, 100, 2.2)}
  ${texto(256, 250, 110, '2x', '#fff36b')}`, 'SORTE DUPLA', '#fff')];
imgs.passe_mochila = [512, 512, cartao('#4fa8ff', '#7fc0ff', `
  <g transform="translate(256 250)" stroke="${OUT_STROKE}" stroke-width="8" stroke-linejoin="round">
    <path d="M-60,-120 C-60,-170 60,-170 60,-120" fill="none" stroke-width="14"/>
    <rect x="-120" y="-130" width="240" height="270" rx="60" fill="#ff8a3d"/>
    <rect x="-80" y="10" width="160" height="100" rx="30" fill="#ffb26b"/>
    <path d="M-120,-40 L120,-40" stroke-width="8"/>
  </g>
  ${egg(170, 130, 0.95, '#e0f4ff', '#5ab8ff', '#fff', -18)}${egg(340, 125, 0.95, '#eadcff', '#a06bff', '#fff', 16)}
  ${sparkle(80, 300, 2)}${sparkle(440, 320, 2)}`, 'MOCHILA x2', '#fff')];
imgs.passe_rapido = [512, 512, cartao('#ff5b6e', '#ff8a96', `
  ${[0, 1, 2, 3].map((i) => `<path d="M30,${170 + i * 55} L${180 - i * 20},${170 + i * 55}" stroke="#fff" stroke-width="16" stroke-linecap="round" opacity=".85"/>`).join('')}
  ${critter(300, 250, 1.75, ...C.azul, 'tubarao', { olhar: 8 })}
  <path d="M330,330 L380,250 L350,250 L400,170 L320,270 L350,270Z" fill="#fff36b" stroke="${OUT_STROKE}" stroke-width="7" stroke-linejoin="round" transform="translate(40 -150)"/>`, 'VELOCIDADE', '#fff')];
imgs.passe_cadeado = [512, 512, cartao('#7a5cff', '#9c84ff', `
  <g transform="translate(256 260)" stroke="${OUT_STROKE}" stroke-width="10" stroke-linejoin="round">
    <path d="M-80,-40 L-80,-100 C-80,-200 80,-200 80,-100 L80,-40" fill="none" stroke-width="40" stroke="${OUT_STROKE}"/>
    <path d="M-80,-40 L-80,-100 C-80,-200 80,-200 80,-100 L80,-40" fill="none" stroke-width="24" stroke="#c9d3e6"/>
    <rect x="-130" y="-50" width="260" height="210" rx="40" fill="url(#ouro)"/>
    <circle cx="0" cy="40" r="26" fill="${OUT_STROKE}"/><rect x="-10" y="40" width="20" height="60" rx="8" fill="${OUT_STROKE}"/>
  </g>
  ${sparkle(90, 120, 2.5)}${sparkle(420, 110, 2)}`, '90 SEG', '#fff36b')];
imgs.passe_basegrande = [512, 512, cartao('#3fc9a8', '#6fdcc0', `
  <g transform="translate(256 270)" stroke="${OUT_STROKE}" stroke-width="9" stroke-linejoin="round">
    <path d="M-170,-20 L0,-170 L170,-20Z" fill="#ff6b8a"/>
    <rect x="-140" y="-25" width="280" height="190" fill="#fff4d6"/>
    <rect x="-40" y="60" width="80" height="105" rx="10" fill="#b0763e"/>
    <rect x="-115" y="10" width="60" height="55" rx="8" fill="#9fe3ff"/><rect x="55" y="10" width="60" height="55" rx="8" fill="#9fe3ff"/>
  </g>
  ${texto(410, 140, 110, '+4', '#fff36b')}${sparkle(90, 110, 2.2)}`, 'BASE GRANDE', '#fff')];

imgs.prod_sorte = [512, 512, cartao('#57d36b', '#86e692', `${critter(256, 260, 1.7, ...C.verde, 'antena')}${egg(100, 150, 0.8, '#fff6a8', '#ffb300')}${egg(410, 150, 0.8, '#eadcff', '#a06bff')}${sparkle(256, 80, 3)}${sparkle(90, 330, 2)}${sparkle(430, 330, 2)}`, 'SORTE 2x', '#fff36b')];
imgs.prod_ovoarcoiris = [512, 512, cartao('#ff7bd5', '#ffa3e3', `<circle cx="256" cy="250" r="190" fill="#fff" opacity=".5" filter="url(#blur)"/>${egg(256, 250, 2.6, '#ffffff', '#ff7bd5', '#fff36b', 0)}<path d="M256,92 C326,92 356,200 356,256" stroke="url(#arco)" stroke-width="0"/>${egg(256, 250, 2.6, '#fffbe0', '#a77bff', 'url(#arco)')}${sparkle(90, 110, 3)}${sparkle(420, 120, 2.5)}${sparkle(420, 380, 2)}`, 'ARCO-ÍRIS', 'url(#arco)')];
imgs.prod_moedas = [512, 512, cartao('#ffb52e', '#ffd25a', `
  <g transform="translate(256 270)" stroke="${OUT_STROKE}" stroke-width="9" stroke-linejoin="round">
    <path d="M-40,-130 L40,-130 L20,-90 C120,-70 150,40 130,100 C110,160 -110,160 -130,100 C-150,40 -120,-70 -20,-90Z" fill="#c98b4a"/>
    <path d="M-50,-92 L50,-92" stroke-width="14"/>
  </g>
  ${texto(256, 330, 120, 'M', '#fff36b')}
  ${moeda(110, 380, 1.3)}${moeda(400, 390, 1.2)}${moeda(420, 120, 1)}${sparkle(90, 140, 2.2)}`, 'MOEDAS', '#fff36b')];
imgs.prod_presente = [512, 512, cartao('#ff5b6e', '#ff8a96', `
  <g transform="translate(256 270)" stroke="${OUT_STROKE}" stroke-width="9" stroke-linejoin="round">
    <rect x="-140" y="-60" width="280" height="200" rx="20" fill="#5ab8ff"/>
    <rect x="-160" y="-110" width="320" height="70" rx="18" fill="#7fc8ff"/>
    <rect x="-25" y="-110" width="50" height="250" fill="#fff36b"/>
    <path d="M0,-110 C-60,-200 -140,-150 -70,-110Z M0,-110 C60,-200 140,-150 70,-110Z" fill="#fff36b"/>
  </g>
  ${sparkle(90, 110, 2.5)}${sparkle(430, 120, 2.5)}`, 'AGORA!', '#fff36b')];

// ---------- insígnias (512, o Roblox mostra em círculo: tudo dentro do círculo central) ----------
function insignia(c1, c2, conteudo, rotulo, corRotulo = '#fff') {
  return () => svg(512, 512, `${raios(512, 512, 256, 256, c1, c2, 20)}
  <circle cx="256" cy="256" r="236" fill="none" stroke="#fff" stroke-width="14" opacity=".55"/>
  <circle cx="256" cy="230" r="150" fill="#fff" opacity=".35" filter="url(#blur)"/>
  ${conteudo}
  ${texto(256, 420, rotulo.length > 9 ? 50 : 62, rotulo, corRotulo)}`);
}
imgs.insignia_bemvindo = [512, 512, insignia('#4fb6ff', '#7fcbff', `
  ${egg(256, 270, 2.0, '#fff6a8', '#ffb300', '#ffffff', 0, '#fff')}
  ${critter(256, 205, 1.0, ...C.rosa, 'coelho')}
  <path d="M156,262 L182,240 L208,264 L232,238 L256,264 L280,236 L304,264 L330,240 L356,262 C356,340 312,384 256,384 C200,384 156,340 156,262Z" fill="url(#ouro)" stroke="${OUT_STROKE}" stroke-width="9" stroke-linejoin="round"/>
  ${sparkle(120, 150, 2.4)}${sparkle(392, 160, 2)}`, 'BEM-VINDO!', '#fff36b')];
imgs.insignia_fusao = [512, 512, insignia('#a77bff', '#c3a4ff', `
  ${critter(150, 200, 0.85, ...C.azul, 'tubarao')}
  ${critter(362, 200, 0.85, ...C.laranja, 'gato', { flip: true })}
  ${texto(256, 180, 90, '+', '#fff')}
  <circle cx="256" cy="322" r="80" fill="#fff6a8" opacity=".7" filter="url(#blur)"/>
  ${critter(256, 322, 0.85, ...C.amarelo, 'basico', { coroa: true })}
  ${sparkle(110, 320, 2)}${sparkle(402, 320, 2)}${sparkle(256, 92, 2.2)}`, '1ª FUSÃO', '#fff36b')];
imgs.insignia_lendaria = [512, 512, insignia('#ffb52e', '#ffd25a', `
  <circle cx="256" cy="240" r="130" fill="#fff6a8" opacity=".8" filter="url(#blur)"/>
  ${critter(256, 250, 1.45, '#ffd93b', '#fff6c4', 'dragao', { coroa: true })}
  ${sparkle(110, 140, 2.8)}${sparkle(404, 140, 2.4)}${sparkle(410, 320, 1.8, '#fff6a8')}${sparkle(100, 320, 1.8)}`, 'LENDÁRIA!', '#fff')];
imgs.insignia_mitica = [512, 512, insignia('#ff4f7b', '#ff86a3', `
  <circle cx="256" cy="240" r="140" fill="#ffd0e0" opacity=".8" filter="url(#blur)"/>
  ${critter(256, 255, 1.45, '#b07bff', '#eadcff', 'chifre', { coroa: true })}
  ${sparkle(100, 150, 2.8, '#fff36b')}${sparkle(410, 150, 2.6)}${sparkle(420, 330, 2)}${sparkle(92, 330, 2, '#fff36b')}`, 'MÍTICA!', '#fff36b')];
imgs.insignia_colecionador = [512, 512, insignia('#3fc9a8', '#6fdcc0', `
  ${critter(160, 175, 0.7, ...C.verde, 'antena')}${critter(256, 160, 0.7, ...C.rosa, 'coelho')}${critter(352, 175, 0.7, ...C.azul, 'tubarao')}
  ${critter(190, 292, 0.7, ...C.laranja, 'gato')}${critter(322, 292, 0.7, ...C.roxo, 'chifre')}
  ${texto(256, 368, 64, '20', '#fff36b')}
  ${sparkle(86, 260, 2)}${sparkle(426, 260, 2)}`, 'COLECIONADOR', '#fff')];

// ---------- ícones da HUD: folha 1024x1024 com fundo transparente, grade 4x4 de 256 ----------
// ordem (linha a linha): ovos, fusao, base, loja / dex, missoes, trocar, melhorar /
// roleta, moeda, bolha, cadeado / soltar, ajustes, presente, coroa
const S = OUT_STROKE;
const iconesHud = [
  // ovos
  () => `${egg(-26, 6, 1.25, '#fff6a8', '#ffb300', '#fff', -12)}${egg(36, 20, 1.05, '#ffe0f0', '#ff6fb0', '#fff', 14)}`,
  // fusao: frasco borbulhando
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><path d="M-26,-80 L26,-80 L26,-30 L72,52 C82,72 70,90 48,90 L-48,90 C-70,90 -82,72 -72,52 L-26,-30Z" fill="#eadcff"/>
    <path d="M-50,22 L50,22 L72,58 C78,72 70,84 52,84 L-52,84 C-70,84 -78,72 -72,58Z" fill="#b07bff" stroke="none"/>
    <path d="M-26,-80 L26,-80 L26,-30 L72,52 C82,72 70,90 48,90 L-48,90 C-70,90 -82,72 -72,52 L-26,-30Z" fill="none"/>
    <rect x="-34" y="-96" width="68" height="22" rx="8" fill="#ff8fc7"/></g>
    <circle cx="-16" cy="50" r="10" fill="#fff" opacity=".8"/><circle cx="20" cy="40" r="7" fill="#fff" opacity=".8"/><circle cx="4" cy="-50" r="9" fill="#b07bff" stroke="${S}" stroke-width="5"/><circle cx="-12" cy="-104" r="7" fill="#b07bff" stroke="${S}" stroke-width="4"/>
    ${sparkle(62, -40, 1.6, '#fff36b')}`,
  // base: casinha
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><path d="M-92,-6 L0,-90 L92,-6Z" fill="#ff6b8a"/><rect x="-72" y="-10" width="144" height="98" fill="#fff4d6"/>
    <rect x="-20" y="30" width="40" height="58" rx="6" fill="#b0763e"/><rect x="-60" y="10" width="30" height="28" rx="5" fill="#9fe3ff"/><rect x="30" y="10" width="30" height="28" rx="5" fill="#9fe3ff"/></g>`,
  // loja: sacola com moeda
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><path d="M-36,-40 C-36,-100 36,-100 36,-40" fill="none" stroke-width="12"/>
    <path d="M-76,-44 L76,-44 L66,86 L-66,86Z" fill="#57d36b"/><path d="M-76,-44 L76,-44 L74,-14 L-74,-14Z" fill="#86e692"/></g>
    ${moeda(0, 36, 1.3)}`,
  // dex: livro com bichinho
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><path d="M0,-66 C-30,-84 -70,-84 -92,-72 L-92,78 C-70,66 -30,66 0,84 C30,66 70,66 92,78 L92,-72 C70,-84 30,-84 0,-66Z" fill="#4fe3d0"/>
    <path d="M0,-66 L0,84" fill="none"/><path d="M-80,-60 C-56,-68 -24,-66 -8,-56 L-8,66 C-24,58 -56,56 -80,62Z" fill="#fff" stroke-width="5"/><path d="M80,-60 C56,-68 24,-66 8,-56 L8,66 C24,58 56,56 80,62Z" fill="#fff" stroke-width="5"/></g>
    ${critter(-44, 4, 0.42, ...C.rosa, 'coelho')}<path d="M24,-30 L66,-30 M24,-6 L66,-6 M24,18 L56,18" stroke="#c9c2e0" stroke-width="8" stroke-linecap="round"/>`,
  // missoes: prancheta com checks
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><rect x="-70" y="-80" width="140" height="172" rx="16" fill="#ffa94d"/><rect x="-54" y="-60" width="108" height="136" rx="8" fill="#fff"/>
    <rect x="-30" y="-96" width="60" height="32" rx="10" fill="#c9d3e6"/></g>
    ${[0, 1, 2].map((i) => `<path d="M-40,${-30 + i * 40} l10,10 l18,-20" stroke="#3ccf5a" stroke-width="10" fill="none" stroke-linecap="round" stroke-linejoin="round"/><path d="M0,${-22 + i * 40} L36,${-22 + i * 40}" stroke="#c9c2e0" stroke-width="9" stroke-linecap="round"/>`).join('')}`,
  // trocar: duas setas
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><path d="M-80,-30 L40,-30 L40,-62 L92,-14 L40,34 L40,2 L-80,2Z" fill="#5ab8ff"/>
    <path d="M80,30 L-40,30 L-40,-2 L-92,46 L-40,94 L-40,62 L80,62Z" fill="#ff8fc7" transform="translate(0 -10)"/></g>`,
  // melhorar: estrela com seta
  () => `<path d="M0,-92 L26,-30 L92,-26 L42,16 L58,82 L0,46 L-58,82 L-42,16 L-92,-26 L-26,-30Z" fill="url(#ouro)" stroke="${S}" stroke-width="9" stroke-linejoin="round"/>
    <path d="M0,-30 L26,0 L10,0 L10,30 L-10,30 L-10,0 L-26,0Z" fill="#fff" stroke="${S}" stroke-width="5" stroke-linejoin="round"/>`,
  // roleta
  () => `<g stroke="${S}" stroke-width="8">${['#ff5b6e', '#ffd93b', '#57d36b', '#5ab8ff', '#b07bff', '#ff8fc7'].map((c, i) => {
      const a1 = (i / 6) * Math.PI * 2 - Math.PI / 2, a2 = ((i + 1) / 6) * Math.PI * 2 - Math.PI / 2, r = 84;
      return `<path d="M0,0 L${r * Math.cos(a1)},${r * Math.sin(a1)} A${r},${r} 0 0 1 ${r * Math.cos(a2)},${r * Math.sin(a2)}Z" fill="${c}" stroke-width="5"/>`;
    }).join('')}<circle r="84" fill="none" stroke-width="10"/><circle r="18" fill="url(#ouro)"/></g>
    <path d="M-16,-104 L16,-104 L0,-74Z" fill="#fff" stroke="${S}" stroke-width="7" stroke-linejoin="round"/>`,
  // moeda
  () => `${moeda(0, 0, 2.9)}${sparkle(62, -62, 1.8)}`,
  // bolha
  () => `<circle r="84" fill="#bdeeff" opacity=".85" stroke="${S}" stroke-width="9"/><circle r="84" fill="none" stroke="#5ab8ff" stroke-width="4"/>
    <path d="M-50,-30 C-44,-56 -22,-70 2,-72" stroke="#fff" stroke-width="14" stroke-linecap="round" fill="none"/><circle cx="40" cy="44" r="10" fill="#fff" opacity=".8"/>`,
  // cadeado
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><path d="M-46,-10 L-46,-40 C-46,-100 46,-100 46,-40 L46,-10" fill="none" stroke-width="30"/>
    <path d="M-46,-10 L-46,-40 C-46,-100 46,-100 46,-40 L46,-10" fill="none" stroke="#c9d3e6" stroke-width="16"/>
    <rect x="-76" y="-16" width="152" height="112" rx="22" fill="url(#ouro)"/><circle cx="0" cy="30" r="14" fill="${S}"/><rect x="-6" y="30" width="12" height="34" rx="5" fill="${S}"/></g>`,
  // soltar: seta para baixo com ovo
  () => `${egg(0, -40, 0.9, '#fff6a8', '#ffb300')}<path d="M-24,10 L24,10 L24,40 L56,40 L0,92 L-56,40 L-24,40Z" fill="#c9d3e6" stroke="${S}" stroke-width="9" stroke-linejoin="round"/>`,
  // ajustes: engrenagem
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round">${[...Array(8)].map((_, i) => `<rect x="-18" y="-96" width="36" height="40" rx="8" fill="#c9d3e6" transform="rotate(${i * 45})"/>`).join('')}
    <circle r="68" fill="#c9d3e6"/><circle r="26" fill="#7a6aa8"/></g>`,
  // presente
  () => `<g stroke="${S}" stroke-width="9" stroke-linejoin="round"><rect x="-74" y="-22" width="148" height="108" rx="12" fill="#5ab8ff"/><rect x="-86" y="-54" width="172" height="40" rx="10" fill="#7fc8ff"/>
    <rect x="-14" y="-54" width="28" height="140" fill="#fff36b"/><path d="M0,-54 C-34,-104 -80,-80 -40,-54Z M0,-54 C34,-104 80,-80 40,-54Z" fill="#fff36b"/></g>`,
  // coroa (VIP)
  () => `<path d="M-84,50 L-94,-50 L-44,-6 L0,-76 L44,-6 L94,-50 L84,50Z" fill="url(#ouro)" stroke="${S}" stroke-width="10" stroke-linejoin="round"/>
    <rect x="-84" y="46" width="168" height="30" rx="8" fill="url(#ouro)" stroke="${S}" stroke-width="9"/><circle cx="0" cy="8" r="14" fill="#ff4f7b" stroke="${S}" stroke-width="5"/>
    <circle cx="-50" cy="18" r="9" fill="#5ab8ff" stroke="${S}" stroke-width="4"/><circle cx="50" cy="18" r="9" fill="#57d36b" stroke="${S}" stroke-width="4"/>`,
];
imgs.hud_icones = [1024, 1024, () => svg(1024, 1024, iconesHud.map((f, i) => `<g transform="translate(${128 + (i % 4) * 256} ${128 + Math.floor(i / 4) * 256})">${f()}</g>`).join('')), true];

(async () => {
  const b64 = require('fs').readFileSync(['fonts/_gP_1RrxsjcxVyin9l9n_j2RSg.ttf', 'fonts/LuckiestGuy-Regular.ttf'].map((f) => path.join(D, f)).find((f) => require('fs').existsSync(f))).toString('base64');
  const fontCss = `@font-face{font-family:'Luckiest Guy';src:url(data:font/ttf;base64,${b64}) format('truetype')}`;
  const browser = await chromium.launch();
  const page = await browser.newPage({ deviceScaleFactor: 1 });
  const so = process.argv[2];
  for (const [nome, [w, h, f, transparente]] of Object.entries(imgs)) {
    if (so && nome !== so) continue;
    await page.setViewportSize({ width: w, height: h });
    await page.setContent(`<html><head><style>${fontCss} html,body{margin:0;padding:0;overflow:hidden;background:transparent}</style></head><body>${f()}</body></html>`);
    await page.evaluate(() => document.fonts.ready);
    await page.waitForTimeout(150);
    await page.screenshot({ path: path.join(OUT, nome + '.png'), omitBackground: !!transparente });
    console.log('ok', nome);
  }
  await browser.close();
})();
