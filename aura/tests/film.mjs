// Turns the JSON of film.luau into pictures. node film.mjs FILM.json MESHES.json OUT_DIR [all | 10,40,75] [width height scale]
import { createRequire } from 'node:module'
import { createServer } from 'node:http'
import { readFileSync, writeFileSync, mkdirSync, existsSync } from 'node:fs'
const { chromium } = createRequire('/opt/node22/lib/node_modules/')('playwright')
const [, , film, meshes, out, which = 'all', width = 960, height = 540, scale = 1, part = '0/1'] = process.argv
const AURA = new URL('..', import.meta.url).pathname
const FILES = { PRISMWHEEL: 'prism_wheel', PRISMEYE: 'prism_eye', PRISMFRAME: 'prism_frame', PRISMPLUME: 'prism_plume', PRISMCUT: 'prism_cut', PRISMSHEET: 'prism_icons', PRISMSWIRL: 'prism_swirl', PRISMHOLE: 'prism_hole', PRISMDISK: 'prism_disk', PRISMCLOUD: 'prism_cloud', PRISMRIFT: 'prism_rift', VOIDARM: 'void_arm', VOIDPRINT: 'void_print', VOIDTHREAD: 'void_thread', VOIDRIFT: 'void_rift', VOIDWATER: 'void_water', VOIDDEEP: 'void_deep', VOIDWOOD: 'void_wood', VOIDASH: 'void_ash', VOIDFAR: 'void_far', VOIDSKIN: 'void_skin',
  FIENDTAIL: 'fiend_tail', FIENDARM: 'fiend_arm', FIENDPRINT: 'fiend_print', FIENDTHREAD: 'fiend_thread', FIENDRIFT: 'fiend_rift', FIENDWATER: 'fiend_water', FIENDDEEP: 'fiend_deep', FIENDWOOD: 'fiend_wood', FIENDASH: 'fiend_ash', FIENDFAR: 'fiend_far', DAWNSHINE: 'dawn_ray', DAWNSEAM: 'dawn_seam', DAWNSPLIT: 'dawn_crack', DAWNPANES: 'dawn_panes', DAWNCHIP: 'dawn_chip', DAWNSUN: 'dawn_sun', DAWNFAR: 'dawn_far', DAWNSHADEA: 'dawn_shade_a', DAWNSHADEB: 'dawn_shade_b', STORMLINEA: 'storm_line_a', STORMLINEB: 'storm_line_b', STORMLINEC: 'storm_line_c', STORMSCAR: 'storm_scar', STORMBURN: 'storm_burn', STORMSOOT: 'storm_soot', STORMPLUS: 'storm_plus', STORMMINUS: 'storm_minus', STORMSHADE: 'storm_shade', STORMFAR: 'storm_far', STONERIFT: 'stone_rift', STONESEAM: 'stone_seam', STONECRATER: 'stone_crater', VENOMFLOW: 'venom_flow', VENOMVEINS: 'venom_veins', VIPERSKIN: 'viper_skin', VENOMPOOL: 'venom_pool', NIGHTPETAL: 'night_petal', SHEDSKIN: 'shed_skin', NIGHTFAR: 'night_far', WATERFLOW: 'water_flow', WATERSPRAY: 'water_spray', SEANET: 'sea_net', SEAFAR: 'sea_far', WATERWET: 'water_wet', SEARIM: 'sea_rim', WINDLINES: 'wind_lines', WINDLEAF: 'wind_leaf', STORMSCARF: 'storm_scarf', SKYPARTA: 'sky_1', SKYPARTB: 'sky_2', SKYPARTC: 'sky_3', CLOUDDECK: 'cloud_deck', CLOUDPICA: 'cloud_a', CLOUDPICB: 'cloud_b', CLOUDPICC: 'cloud_c', CLOUDPICD: 'cloud_d', HOLEDISC: 'hole_disc', HOLEHALO: 'hole_halo', ACCELRING: 'accel_ring', PLASMABEAM: 'plasma_beam', NUKEPUFF: 'nuke_puff_8x8', GLOWWHITE: 'fx_glow_white', RINGWHITE: 'fx_ring_white', DUST: 'fx_dust', ATOMCRACK: 'atom_crack', SHELLFIRE: 'shell_fire_4x4', SIGILFIRE: 'sigil_fire', FIRESPARK: 'fire_spark', FIRERING: 'fire_ring', SHELLICE: 'shell_ice_4x4', ICEFLAKE: 'ice_flake', FROSTRING: 'frost_ring',
  SHELLATOM: 'shell_atom_4x4', SIGILATOM: 'sigil_atom', ATOMSPARK: 'atom_spark', ATOMRING: 'atom_ring', SLASH: 'fx_slash', SLASHMIRROR: 'fx_slash_mirror', IMPACT: 'fx_impact', CRACK: 'fx_crack', SPARK: 'aura_spark', RING: 'aura_ring', ENERGY: 'aura_energy_flipbook_4x4', BOLT: 'fx_bolt', BOLTB: 'fx_bolt_b', STREAM: 'fx_stream',
  RAYFULL: 'rain_ray', RAYBROKEN: 'rain_ray_broken', RAYSTAR: 'rain_star', RAYDISC: 'rain_disc', RAYRING: 'rain_ring', RAYSPIKES: 'rain_spikes', RAYSPLASH: 'rain_splash', FIRECRACK: 'fire_crack', ICEFROST: 'ice_frost', DRAGONFIRE: 'dragon_fire_4x4', IMPACTWHITE: 'fx_impact_white', ICEORB: 'ice_orb', ICESPARK: 'ice_spark',
  ICEFLARE: 'ice_flare', ICEFLOOR: 'ice_floor', ICECLOUD: 'ice_cloud', FLOW: 'ult_flow', AIM: 'ult_aim', BOOMFIRE: 'boom_fire_4x4', CIRCLEFIRE: 'ult_circle_fire', GROUNDFIRE: 'ult_ground_fire', BOOMICE: 'boom_ice_4x4', CIRCLEICE: 'ult_circle_ice', GROUNDICE: 'ult_ground_ice', BOOMATOM: 'boom_atom_4x4',
  CIRCLEATOM: 'ult_circle_atom', GROUNDATOM: 'ult_ground_atom', CUBECOSMOS: 'cube_cosmos', CUBEGLASS: 'cube_glass', GALAXY: 'ult_galaxy', BURST: 'ult_burst', VORTEX: 'ult_vortex_4x4',
  ARM: 'demon_arm', SCALES: 'scales', CHAIN: 'hell_chain', VINE: 'thorn_vine', SMOKE: 'smoke_4x4', SPLASH: 'splash_4x4', ARC: 'arc_4x4', BLAST: 'blast_4x4', FLAME: 'flame_4x4', WISP: 'wisp_4x4', TWISTER: 'twister_4x4', SWIRL: 'swirl', SLASHWHITE: 'slash', RUNE: 'rune_4x4', POOL: 'blood_pool',
  CRACKWHITE: 'crack_white', PUDDLE: 'puddle', CLAW: 'claw', BUBBLE: 'bubble', FEATHER: 'feather', STAR: 'star', HALO: 'halo', WASP: 'wasp', HOLE: 'black_hole', ECLIPSE: 'eclipse', RIFT: 'rift', WHICHWAY: 'which_way',
  SEALDEMON: 'circle_demon', SEALBOLT: 'circle_bolt', SEALWATER: 'circle_water', SEALEARTH: 'circle_earth', SEALWIND: 'circle_wind', SEALLIGHT: 'circle_light', SEALPOISON: 'circle_poison', SEALTITAN: 'circle_titan' }
const json = readFileSync(film, 'utf8'), textures = {}
for (const [, name] of json.matchAll(/\["([A-Z]{3,})",/g)) {
  if (!FILES[name] || !existsSync(`${AURA}textures/${FILES[name]}.png`)) throw Error('no picture for ' + name)
  textures[name] = FILES[name] + '.png'
}
const server = createServer((q, r) => {
  const p = q.url === '/' ? `${AURA}tests/film.html` : q.url === '/film.json' ? film : q.url === '/meshes.json' ? meshes : q.url.startsWith('/textures/') ? AURA + q.url.slice(1) : null
  if (!p) return r.writeHead(404).end()
  r.writeHead(200, { 'content-type': p.endsWith('html') ? 'text/html' : 'application/octet-stream' }).end(readFileSync(p))
}).listen(0)
const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] })
const page = await browser.newPage()
page.on('console', m => console.log(m.text()))
await page.goto(`http://localhost:${server.address().port}/`)
const count = await page.evaluate(o => init(o), { width: +width, height: +height, scale: +scale, textures, weak: !!process.env.WEAK })
mkdirSync(out, { recursive: true })
const [mine, of] = part.split('/').map(Number), start = Date.now()
const list = which === 'all' ? [...Array(count).keys()].filter(i => i % of === mine) : which.split(',').map(Number).filter(i => i < count)
let most = [0, 0, 0]
for (const i of list) {
  const [url, n] = await page.evaluate(([i, q]) => picture(i, q), [i, 0.93])
  most = most.map((x, k) => Math.max(x, n[k]))
  writeFileSync(`${out}/${String(i).padStart(4, '0')}.jpg`, Buffer.from(url.split(',')[1], 'base64'))
}
console.log(`${list.length} pictures of ${count}, ${((Date.now() - start) / list.length).toFixed(0)} ms each, at most ${most[0]} solid and ${most[1]} clear triangles in ${most[2]} things`)
await browser.close(); server.close()
