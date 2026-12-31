// The reference app: colours, drawn photos, icons and the plain screens every term starts from.
export const shots = new Map()
export const terms = []
export const shot = (slug, body) => {
  if (shots.has(slug)) throw new Error(`picture made twice: ${slug}`)
  shots.set(slug, body)
}
/** One list line. `name` may be several names, split by commas, that share the pictures. */
export const term = (name, after, before) => {
  for (const n of name.split(',')) terms.push({ name: n.trim(), after, before })
}
/** Most terms: a new picture against an existing before picture. */
export const add = (name, slug, before, body) => { shot(slug, body); term(name, slug, before) }

export const INK = '#1a2422', MUTED = '#5f6b68', LINE = '#dfe3dd', BG = '#f3f4ef', TEAL = '#0b6e62', RED = '#cf3f2e', TINT = '#d9ebe6'

export const page = body => `<!doctype html><meta charset="utf-8"><style>
*{box-sizing:border-box;margin:0;padding:0}
html,body{width:480px;height:320px;overflow:hidden}
body{font:400 16px/1.3 -apple-system,system-ui,sans-serif;color:${INK};background:${BG};-webkit-font-smoothing:antialiased;position:relative}
svg{display:block}
.a{position:absolute}.r{display:flex;align-items:center}.c{display:flex;flex-direction:column}.m{display:flex;align-items:center;justify-content:center}
.app{position:absolute;inset:0;background:${BG};overflow:hidden}
.bar{position:absolute;left:20px;right:20px;top:0;height:56px;display:flex;align-items:center;justify-content:space-between}
.h1{font-size:25px;font-weight:700;letter-spacing:-.4px}
.t{font-size:17px;font-weight:600}.s{font-size:14px;color:${MUTED}}
.card{background:#fff;border-radius:14px;overflow:hidden}
.pic{overflow:hidden;position:relative}.pic>svg{width:100%;height:100%}
.btn{height:44px;padding:0 20px;border-radius:12px;display:inline-flex;align-items:center;justify-content:center;gap:8px;font-size:17px;font-weight:600;white-space:nowrap}
.fill{background:${TEAL};color:#fff}.line{border:1.5px solid #aab5b0;color:${INK}}.tone{background:${TINT};color:#084f47}.red{background:${RED};color:#fff}
.scrim{position:absolute;inset:0;background:rgba(12,20,18,.52)}
.pop{position:absolute;background:#fff;border-radius:16px;box-shadow:0 12px 36px rgba(10,25,20,.28),0 1px 4px rgba(10,25,20,.16)}
.field{height:52px;border:1.5px solid #aab5b0;border-radius:12px;background:#fff;display:flex;align-items:center;padding:0 14px;font-size:18px;gap:10px}
.sk{background:#d9ddd6;border-radius:7px}
.dot{border-radius:50%}
</style>${body}`

// Icons: one stroke set on a 24 grid.
const paths = {
  x: 'M6 6l12 12M18 6L6 18', check: 'M5 12.5l4.5 4.5L19 7.5', plus: 'M12 5v14M5 12h14', minus: 'M5 12h14',
  back: 'M15 5l-7 7 7 7', next: 'M9 5l7 7-7 7', down: 'M5 9l7 7 7-7', up: 'M5 15l7-7 7 7',
  menu: 'M4 7h16M4 12h16M4 17h16', search: 'M10.5 4a6.5 6.5 0 100 13 6.5 6.5 0 000-13zM15.5 15.5L20 20',
  heart: 'M12 20S4 15 4 9.3A4.3 4.3 0 0112 7a4.3 4.3 0 018 2.3C20 15 12 20 12 20z',
  home: 'M4 11l8-7 8 7v9h-5.5v-6h-5v6H4z', user: 'M12 4a4 4 0 100 8 4 4 0 000-8zM4.5 20c.8-4 3.7-6 7.5-6s6.700 2 7.5 6',
  map: 'M9 5L3.500 7v12L9 17l6 2 5.500-2V5L15 7zM9 5v12M15 7v12', bell: 'M6 16V11a6 6 0 0112 0v5l1.500 2h-15zM10 20.500h4',
  share: 'M12 15V4M8 7.500L12 3.500l4 4M6 11v9h12v-9', trash: 'M5 7h14M10 7V4.500h4V7M7 7l1 13h8l1-13', edit: 'M5 19l1-4L16 5l3 3L9 18z',
  cal: 'M4 6.500h16V20H4zM4 11h16M8 4v4M16 4v4', pin: 'M12 21s-6.500-6.500-6.500-11.500a6.500 6.500 0 0113 0C18.500 14.500 12 21 12 21zM12 7.500a2.200 2.200 0 100 4.400 2.200 2.200 0 000-4.400z',
  plane: 'M10.500 13.500L3 11l1.500-1.500 7 .5L16 5.500c1-1 3-1.500 3.500-1s0 2.500-1 3.500L14 12.500l.5 7L13 21z',
  photo: 'M4 5h16v14H4zM4 16l5-5 4 4 2.500-2.500L20 17M15.500 8.500h.01', copy: 'M9 9h11v11H9zM5 15H4V4h11v1', warn: 'M12 4L2.500 20h19zM12 10v5M12 17.500v.01',
  info: 'M12 3.500a8.500 8.500 0 100 17 8.500 8.500 0 000-17zM12 11v5.500M12 7.500v.01', eye: 'M2.500 12S6 5.500 12 5.500 21.500 12 21.500 12 18 18.500 12 18.500 2.500 12 2.500 12zM12 9a3 3 0 100 6 3 3 0 000-6z',
  wifi: 'M3 9.500c5-5 13-5 18 0M6 13c3.300-3.300 8.700-3.300 12 0M9 16.300c1.700-1.600 4.300-1.600 6 0M12 19.500v.01', refresh: 'M19 12a7 7 0 11-2-5M19.500 4v4.500H15',
  bed: 'M3 19V6M3 16h18v3M21 16v-3c0-2-1-3-3-3H3M7.500 13h.01', bag: 'M5 8h14v12H5zM9 8V5h6v3', gear: 'M12 8.500a3.500 3.500 0 100 7 3.500 3.500 0 000-7zM12 3v3M12 18v3M3 12h3M18 12h3M5.600 5.600l2.200 2.200M16.200 16.200l2.200 2.200M18.400 5.600l-2.200 2.200M7.800 16.200l-2.200 2.200',
  upload: 'M12 16V5M7.500 9L12 4.500 16.500 9M4 16v4h16v-4', link: 'M10 14l4-4M8.500 11L6 13.500a3.500 3.500 0 005 5l2.500-2.500M15.500 13l2.500-2.500a3.500 3.500 0 00-5-5L10.500 8',
}
paths.clock = 'M12 3.500a8.500 8.500 0 100 17 8.500 8.500 0 000-17zM12 7.500V12l3 2'
export const icon = (name, size = 22, color = 'currentColor', w = 2, fill = 'none') =>
  `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="${fill}" stroke="${color}" stroke-width="${w}" stroke-linecap="round" stroke-linejoin="round" style="flex:none"><path d="${paths[name]}"/></svg>`
export const dots = (vertical, size = 24, color = INK) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="${color}" style="flex:none">${[5, 12, 19].map(p =>
  `<circle cx="${vertical ? 12 : p}" cy="${vertical ? p : 12}" r="2.300"/>`).join('')}</svg>`
export const star = (size, fill, stroke = fill) => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="${fill}" stroke="${stroke}" stroke-width="1.600" stroke-linejoin="round"><path d="M12 3l2.700 5.800 6.300.8-4.600 4.300 1.200 6.200L12 17l-5.600 3.100 1.200-6.200L3 9.600l6.300-.8z"/></svg>`

// Photos: drawn places, so nothing is borrowed.
let uid = 0
const sky = (a, b, c) => { const i = `sky${++uid}`; return [`<defs><linearGradient id="${i}" x1="0" y1="0" x2="0" y2="1"><stop offset="0" stop-color="${a}"/><stop offset=".55" stop-color="${b}"/><stop offset="1" stop-color="${c}"/></linearGradient></defs>`, `<rect width="200" height="150" fill="url(#${i})"/>`].join('') }
const house = (x, y, w, h, wall, roof) => `<path d="M${x} ${y}h${w}v${h}h-${w}z" fill="${wall}"/><path d="M${x - 2} ${y}l${w / 2 + 2}-${w * .38} ${w / 2 + 2} ${w * .38}z" fill="${roof}"/><path d="M${x + w * .2} ${y + 7}h${w * .2}v8h-${w * .2}zM${x + w * .6} ${y + 7}h${w * .2}v8h-${w * .2}z" fill="#5c6f7d" opacity=".7"/>`
const places = {
  lisbon: () => sky('#f7a96b', '#fbd09a', '#fdeccb') + `<circle cx="142" cy="46" r="15" fill="#fff4d6"/><path d="M0 84Q50 58 100 76T200 66V150H0z" fill="#d98a68"/>` +
    house(14, 82, 26, 50, '#fdf3e3', '#c4553a') + house(44, 74, 24, 58, '#f6d7a8', '#b54a34') + house(74, 86, 28, 46, '#fff8ec', '#cc6040') + house(108, 76, 24, 56, '#e8b7a0', '#a8432f') + house(138, 84, 28, 48, '#fdf3e3', '#c4553a') + house(170, 74, 24, 58, '#f6d7a8', '#b54a34') +
    `<path d="M0 124Q60 112 110 122T200 116V150H0z" fill="#3f7b6b"/>`,
  kyoto: () => sky('#9ecbd9', '#cfe5e2', '#f6ece0') + `<path d="M0 92L52 44 84 74 122 34 200 98V150H0z" fill="#7fa9ac"/><path d="M122 34l-16 17 9-3 7 6 8-7 9 3z" fill="#fff"/><path d="M0 108Q50 88 104 102T200 94V150H0z" fill="#4d8272"/>` +
    `<g fill="#cc3f2c"><path d="M62 66q38 9 76 0v9q-38 7-76 0z"/><path d="M68 84h64v7H68z"/><path d="M75 74h9v56h-9zM116 74h9v56h-9z"/></g><path d="M0 130Q100 118 200 130V150H0z" fill="#2f5f53"/><circle cx="22" cy="104" r="15" fill="#f0a9b4"/><circle cx="36" cy="112" r="12" fill="#f5c0c7"/><circle cx="176" cy="106" r="16" fill="#f0a9b4"/><circle cx="160" cy="114" r="11" fill="#f5c0c7"/>`,
  oslo: () => sky('#284b78', '#5c8fb0', '#bfe0dd') + `<path d="M0 100V52L34 26 74 88 86 100zM200 100V38L160 18 122 82 110 100z" fill="#2f5870"/><path d="M34 26L18 38l10 0 7 8 5-7 9 2zM160 18l-13 22 9-4 7 7 8-9 10 3z" fill="#eef6f7"/><path d="M0 96H200V150H0z" fill="#3d86a0"/><path d="M78 96h44l26 54H52z" fill="#8ec9cf" opacity=".5"/>` +
    house(22, 90, 20, 22, '#c8402f', '#5a2a26') + house(46, 94, 17, 18, '#eab04a', '#6b4326') + `<path d="M0 112h78q-20 14-78 16z" fill="#26483f"/><path d="M118 118h34l-6 9h-23z" fill="#fff"/><path d="M134 116V94l15 20z" fill="#fdf3e3"/>`,
  cairo: () => sky('#f0b35e', '#f8d79a', '#fcefd2') + `<circle cx="52" cy="42" r="13" fill="#fffbe9"/><path d="M96 98l46-58 50 58z" fill="#d59a55"/><path d="M142 40l50 58h-34z" fill="#b0763b"/><path d="M36 102l30-36 32 36z" fill="#dda663"/><path d="M66 66l32 36H76z" fill="#b9803f"/><path d="M0 100Q60 88 120 100T200 96V150H0z" fill="#e8bd78"/><path d="M0 122Q70 104 130 122T200 118V150H0z" fill="#d49c55"/>`,
  bali: () => sky('#57b7c4', '#a7dcd6', '#fdf0cf') + `<path d="M0 82H200V128H0z" fill="#2b9aa6"/><path d="M0 82H200V92H0z" fill="#1f7f90"/><path d="M0 118Q80 100 200 122V150H0z" fill="#f3d9a0"/><path d="M150 128Q144 86 158 50" stroke="#7a5233" stroke-width="7" fill="none" stroke-linecap="round"/><g fill="#23694f"><path d="M158 50q-30-18-46 8 24-10 46-8zM158 50q22-26 42-6-22-4-42 6zM158 50q-20 4-24 32 10-22 24-32zM158 50q20 4 24 32-8-22-24-32zM158 50q-16-26-34-24 20 6 34 24z"/></g>`,
}
export const pic = (name, style = '') => `<div class="pic" style="${style}"><svg viewBox="0 0 200 150" preserveAspectRatio="xMidYMid slice">${places[name]()}</svg></div>`
export const face = (size, i = 0, style = '') => { // a simple drawn person, not anybody real
  const [bg, skin, hair, top] = [['#f3c98b', '#8d5a3c', '#2a1d18', '#0b6e62'], ['#a9d5d0', '#e9b893', '#6b3b22', '#cf3f2e'], ['#d9c4ea', '#c98f66', '#1f1a22', '#3b5ea8'], ['#f5b9a8', '#f1c7a5', '#c98a3a', '#2f5f53']][i % 4]
  return `<svg width="${size}" height="${size}" viewBox="0 0 40 40" style="border-radius:50%;flex:none;${style}"><rect width="40" height="40" fill="${bg}"/><path d="M6 42c0-10 6-14 14-14s14 4 14 14z" fill="${top}"/><path d="M16 22h8v8q-4 4-8 0z" fill="${skin}"/><circle cx="20" cy="17" r="7.500" fill="${skin}"/><path d="M12 17c-1-8 4-11 8-11s9 3 8 11c-2-4-5-6-8-6s-6 2-8 6z" fill="${hair}"/></svg>`
}

// The plain screens.
export const trips = [['lisbon', 'Lisbon', '12 May'], ['kyoto', 'Kyoto', '3 June'], ['oslo', 'Oslo', '20 July'], ['cairo', 'Cairo', '8 Oct'], ['bali', 'Bali', '1 Dec']]
export const bar = (title = 'Trips', right = '', left = '') => `<div class="bar"><div class="r" style="gap:12px">${left}<span class="h1">${title}</span></div><div class="r" style="gap:16px">${right}</div></div>`
export const tripCard = ([p, name, date], w = 138, h = 172, extra = '') => `<div class="card" style="width:${w}px;height:${h}px;flex:none;position:relative">${pic(p, `height:${h - 58}px`)}<div style="padding:8px 12px"><div class="t">${name}</div><div class="s">${date}</div></div>${extra}</div>`
export const row = ([p, name, date], right = '', style = '', h = 64) => `<div class="r" style="height:${h}px;gap:14px;padding:0 14px;background:#fff;${style}">${pic(p, 'width:44px;height:44px;border-radius:10px;flex:none')}<div style="flex:1"><div class="t">${name}</div><div class="s">${date}</div></div>${right}</div>`
export const app = (inner, style = '') => `<div class="app" style="${style}">${inner}</div>`

/** Home: a title, three trip cards and the next trip. */
export const home = ({ right = '', left = '', extra = '', style = '', cards = trips.slice(0, 3).map(t => tripCard(t)).join('') } = {}) => app(
  bar('Trips', right, left) + `<div class="a r" style="left:20px;top:58px;gap:13px">${cards}</div>
  <div class="a card r" style="left:20px;right:20px;top:246px;height:58px;padding:0 16px;gap:12px">${icon('plane', 24, TEAL)}<div class="t" style="flex:1">Next flight</div><div class="s" style="font-size:16px">12 May</div></div>${extra}`, style)
/** List: the same trips as rows. */
export const list = ({ right = () => '', barRight = '', extra = '', title = 'Trips', items = trips.slice(0, 4) } = {}) => app(
  bar(title, barRight) + `<div class="a card" style="left:20px;right:20px;top:58px">${items.map((t, i) => row(t, right(i), i ? `border-top:1px solid ${LINE}` : '')).join('')}</div>${extra}`)
/** Detail: one trip, with room for buttons under the words. */
export const detail = (actions = '', { extra = '', name = 'Lisbon', body = 'Five days of tiles, trams and sea air.', media = '' } = {}) => app(
  pic('lisbon', 'position:absolute;left:0;top:0;width:210px;height:320px') + media + `<div class="a c" style="left:234px;top:44px;width:226px;gap:10px"><div style="font-size:32px;font-weight:700;letter-spacing:-.6px">${name}</div><div style="font-size:17px;color:${MUTED};line-height:1.4">${body}</div><div class="r" style="gap:10px;margin-top:14px">${actions}</div></div>${extra}`)
/** Panel: one big question on a card, for form fields and controls. */
export const panel = (title, body, { extra = '', style = '' } = {}) => app(
  `<div class="a card c" style="left:50px;right:50px;top:40px;height:240px;padding:26px 30px;gap:18px;overflow:visible;${style}"><div style="font-size:24px;font-weight:700;letter-spacing:-.3px">${title}</div>${body}</div>${extra}`)
export const cursor = (x, y, s = 28) => `<svg class="a" style="left:${x}px;top:${y}px;filter:drop-shadow(0 2px 3px rgba(0,0,0,.35))" width="${s}" height="${s}" viewBox="0 0 24 24"><path d="M5 2l14 12-6.500.8 3.600 6.700-3 1.500-3.400-6.800L5 21z" fill="#111" stroke="#fff" stroke-width="1.500" stroke-linejoin="round"/></svg>`
export const finger = (x, y, s = 44) => `<div class="a dot" style="left:${x - s / 2}px;top:${y - s / 2}px;width:${s}px;height:${s}px;background:rgba(20,30,28,.28);border:2.500px solid rgba(255,255,255,.95);box-shadow:0 2px 8px rgba(0,0,0,.3)"></div>`

shot('home', home())
shot('list', list())
