// Cover and icon of the game. node make.mjs WORK_DIR TEXTURES_DIR FONT.ttf OUT_DIR
// WORK_DIR holds cover.jpg and icon.jpg: pictures of our island (tests/island_film.luau + film.mjs, see README)
import { createRequire } from 'node:module'
import { readFileSync } from 'node:fs'
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright')
const [, , W, T, FONT, OUT] = process.argv
const b64 = (p, t) => `data:${t};base64,${readFileSync(p).toString('base64')}`
const spin = (n, s) => Array.from({ length: n }, (_, i) => `<g transform="rotate(${i * 360 / n})">${s}</g>`).join('')
// name, bright, mid, dark, magic circle of the game, symbol in a square of -60..60
const E = {
  fire: ['#ffd23c', '#ff6a12', '#8c1503', 'ult_circle_fire', '<path class="s" d="M4-66C10-42 40-28 43 10C45 42 24 60 0 60C-25 60-44 42-42 12C-41-6-31-17-25-30C-21-20-17-14-11-11C-13-32-8-52 4-66Z"/><path class="d" d="M2-6C6 8 20 14 20 32C20 45 11 53 0 53C-12 53-20 45-20 33C-20 20-6 12 2-6Z"/>'],
  ice: ['#e4fbff', '#36b4ff', '#0b3f9c', 'ult_circle_ice', spin(6, '<path class="l" d="M0 0V-58M0-38L-15-51M0-38L15-51M0-19L-11-29M0-19L11-29"/>')],
  atom: ['#ffc4ff', '#c22bff', '#430a85', 'ult_circle_atom', [0, 60, 120].map(a => `<ellipse class="l t" rx="60" ry="22" transform="rotate(${a + 30})"/>`).join('') + '<circle class="s" r="14"/>'],
  wind: ['#e3fff5', '#1fd6a4', '#07594f', 'circle_wind', '<path class="l" d="M-56-14H14C38-14 42-50 16-50C2-50-3-39 2-30M-56 8H36C64 8 64 46 38 46C24 46 19 35 25 26M-44 30H-4C16 30 16 58-2 58C-12 58-16 51-13 44"/>'],
  water: ['#c9f1ff', '#1a7bff', '#071f86', 'circle_water', '<path class="s" d="M0-64C14-36 42-12 42 18C42 43 23 60 0 60C-23 60-42 43-42 18C-42-12-14-36 0-64Z"/><path class="d" d="M-27 18C-27 36-15 46 0 47C-9 40-14 31-14 17C-14 8-10 0-6-8C-16-2-27 6-27 18Z"/>'],
  poison: ['#eaff8a', '#62d512', '#1d5a06', 'circle_poison', '<path class="s" d="M0-58C36-58 54-36 54-8C54 8 46 20 34 26V44C34 52 28 56 22 56H-22C-28 56-34 52-34 44V26C-46 20-54 8-54-8C-54-36-36-58 0-58Z"/><ellipse class="d" cx="-22" cy="-6" rx="14" ry="16"/><ellipse class="d" cx="22" cy="-6" rx="14" ry="16"/><path class="d" d="M0 12L8 27H-8ZM-14 38H-8V57H-14ZM8 38H14V57H8Z"/>'],
  earth: ['#ffe0ad', '#d9822b', '#5c2c0a', 'circle_earth', '<path class="s" d="M-64 46L-22-30L-4-2L16-52L64 46Z"/><path class="d" d="M16-52L31-20L20-26L14-14L6-26ZM-22-30L-11-13L-20-15L-26-6L-33-10Z"/>'],
  bolt: ['#fffbb0', '#ffc400', '#7a4a00', 'circle_bolt', '<path class="s" d="M16-66L-40 10H-6L-18 66L42-16H8Z"/>'],
  light: ['#ffffff', '#ffe27a', '#b37a12', 'circle_light', spin(8, '<path class="s" d="M0-66L11-38H-11Z"/>') + '<circle class="s" r="29"/>'],
  demon: ['#ffb0a0', '#e5112f', '#4d0312', 'circle_demon', '<path class="s" d="M-30-22C-54-26-58-46-50-64C-46-46-34-42-16-38C-6-41 6-41 16-38C34-42 46-46 50-64C58-46 54-26 30-22C42-4 40 22 24 40L0 62L-24 40C-40 22-42-4-30-22Z"/><path class="d" d="M-30-8L-6 6C-8 18-28 14-30-8ZM30-8L6 6C8 18 28 14 30-8ZM-18 30H18L10 42L5 33L0 43L-5 33L-10 42Z"/>'],
}
const badge = (k, x, y, r) => {
  const [a, b, c, ring] = E[k]
  return `<g transform="translate(${x} ${y}) scale(${r / 100})" style="--a:${a};--c:${c}">
  <circle r="116" fill="${b}" opacity=".55" filter="url(#glow)"/><circle r="103" cy="5" fill="#0c0d18"/><circle r="100" fill="#12131f"/>
  <circle r="93" fill="url(#g${k})"/><image href="${b64(`${T}/${ring}.png`, 'image/png')}" x="-91" y="-91" width="182" height="182" opacity=".5"/>
  <circle r="89" fill="none" stroke="${a}" stroke-width="7"/><g transform="scale(.98)" filter="url(#sym)">${E[k][4]}</g>
  <path d="M-74-34A82 82 0 0 1 74-34A110 70 0 0 0-74-34Z" fill="#fff" opacity=".22"/></g>`
}
const line = (t, x, y, s, w) => { // outline, thickness below, face
  const a = `x="${x}" y="${y}" font-size="${s}" text-anchor="middle"`
  return `<g><text ${a} dy="${s * .07}" fill="#14151f" stroke="#14151f" stroke-width="${w}">${t}</text><text ${a} fill="#2a2c3a" stroke="#2a2c3a" stroke-width="${w}">${t}</text><text ${a} fill="url(#face)" filter="url(#stone)">${t}</text></g>`
}
const page = (w, h, bg, order, at, r, lines) => `<!doctype html><style>@font-face{font-family:L;src:url(${b64(FONT, 'font/ttf')})}body{margin:0}
text{font-family:L;stroke-linejoin:round;letter-spacing:.015em}.s{fill:#fff;stroke:var(--c);stroke-width:7;stroke-linejoin:round;paint-order:stroke}.d{fill:var(--c)}
.l{fill:none;stroke:#fff;stroke-width:10;stroke-linecap:round;stroke-linejoin:round}.t{stroke-width:8}</style>
<svg xmlns="http://www.w3.org/2000/svg" width="${w}" height="${h}" viewBox="0 0 ${w} ${h}"><defs>
${order.map(k => `<radialGradient id="g${k}" cy=".35" r=".75"><stop offset="0" stop-color="${E[k][1]}"/><stop offset=".45" stop-color="${E[k][1]}"/><stop offset="1" stop-color="${E[k][2]}"/></radialGradient>`).join('')}
<linearGradient id="face" x1="0" x2="0" y1="0" y2="1"><stop offset=".3" stop-color="#fff"/><stop offset="1" stop-color="#cfdcf2"/></linearGradient>
<radialGradient id="dim"><stop offset="0" stop-color="#0a1230" stop-opacity=".34"/><stop offset=".6" stop-color="#0a1230" stop-opacity=".15"/><stop offset="1" stop-color="#0a1230" stop-opacity="0"/></radialGradient>
<filter id="glow" x="-50%" y="-50%" width="200%" height="200%"><feGaussianBlur stdDeviation="13"/></filter>
<filter id="sym" x="-30%" y="-30%" width="160%" height="160%"><feDropShadow dy="4" stdDeviation="3" flood-color="#000" flood-opacity=".55"/></filter>
<filter id="stone" x="0" y="0" width="100%" height="100%"><feTurbulence type="fractalNoise" baseFrequency=".035 .05" numOctaves="4" seed="4" result="n"/><feDiffuseLighting in="n" surfaceScale="3.2" lighting-color="#fff" result="k"><feDistantLight azimuth="235" elevation="62"/></feDiffuseLighting><feColorMatrix in="k" type="matrix" values=".8 0 0 0 .3 0 .8 0 0 .3 0 0 .8 0 .32 0 0 0 1 0" result="k2"/><feBlend in="SourceGraphic" in2="k2" mode="multiply"/><feComposite in2="SourceAlpha" operator="in"/></filter>
<filter id="soft"><feGaussianBlur stdDeviation="${w / 1500}"/><feColorMatrix type="saturate" values="1.15"/></filter></defs>
<image href="${b64(`${W}/${bg}`, 'image/jpeg')}" x="-8" y="-8" width="${w + 16}" height="${h + 16}" preserveAspectRatio="xMidYMid slice" filter="url(#soft)"/>
<rect width="${w}" height="${h}" fill="url(#dim)"/>${order.map((k, i) => badge(k, ...at(i / order.length * 2 * Math.PI, i), r)).join('')}${lines.map(l => line(...l)).join('')}</svg>`
const ORDER = ['light', 'fire', 'bolt', 'earth', 'demon', 'atom', 'poison', 'wind', 'water', 'ice']
const browser = await chromium.launch()
async function shot(html, w, h, k, name) {
  const p = await browser.newPage({ viewport: { width: w, height: h }, deviceScaleFactor: k })
  await p.setContent(html); await p.evaluate(() => document.fonts.ready); await p.waitForTimeout(300)
  await p.screenshot({ path: `${OUT}/${name}` }); await p.close()
}
await Promise.all([
  shot(page(1920, 1080, 'cover.jpg', ORDER, a => [960 + 765 * Math.sin(a), 535 - 405 * Math.cos(a)], 104, [['ELEMENTAL', 960, 525, 262, 46], ['CLASH TYCOON', 960, 735, 196, 40]]), 1920, 1080, 1, 'oblozhka-2.png'),
  shot(page(1024, 1024, 'icon.jpg', ORDER, (a, i) => { const t = (i < 3 ? i : i > 7 ? i - 10 : i - 5) * 33 * Math.PI / 180, up = i < 3 || i > 7 ? -1 : 1; return [512 - up * 386 * Math.sin(t), 512 + up * 386 * Math.cos(t)] }, 112, [['ELEMENTAL', 512, 512, 190, 38], ['CLASH', 512, 700, 232, 42]]), 1024, 1024, 1, 'ikonka-2.png')])
await browser.close()
