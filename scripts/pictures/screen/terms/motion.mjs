// Movement in a still: ghosts of a moving card at equal time steps, over the curve that drives it.
import { BG, RED, TEAL, add, app, bar, finger, home, pic, shot, term, trips, tripCard } from '../app.mjs'

const N = 9, X0 = 30, X1 = 300, SIZE = 92
const cardAt = (x, y, o, s = SIZE) => `<div class="a card" style="left:${x}px;top:${y}px;width:${s}px;height:${s}px;border-radius:16px;opacity:${o};box-shadow:0 0 0 2.500px ${TEAL}">${pic('kyoto', 'height:100%')}</div>`
const path = f => Array.from({ length: 81 }, (_, i) => i / 80).map((t, i) => `${i ? 'L' : 'M'}${(t * 200).toFixed(1)} ${(-f(t) * 88).toFixed(1)}`).join('')
/** The curve: time runs right, distance runs up, a dot for every ghost. */
const graph = (d, dots, extra = '') => `<svg class="a" style="left:0;top:0" width="480" height="320"><g transform="translate(140 288)"><rect x="-14" y="-124" width="228" height="138" rx="14" fill="#fff"/><path d="M0 0H200M0 0V-104" stroke="#aab5b0" stroke-width="2.500" stroke-linecap="round"/><path d="M0-88H200" stroke="#c9d1cc" stroke-width="2" stroke-dasharray="5 6"/>${extra}<path d="${d}" fill="none" stroke="${RED}" stroke-width="5" stroke-linecap="round" stroke-linejoin="round"/>${dots.map(([t, v]) => `<circle cx="${t * 200}" cy="${-v * 88}" r="5.500" fill="#fff" stroke="${RED}" stroke-width="3"/>`).join('')}</g></svg>`
const steps = Array.from({ length: N }, (_, i) => i / (N - 1))
const move = (f, { d = path(f), extra = '' } = {}) => app(
  `<div class="a" style="left:${X1}px;top:36px;width:${SIZE}px;height:${SIZE}px;border-radius:16px;border:3px dashed #9aa6a1"></div>` +
  steps.map((t, i) => cardAt(X0 + f(t) * (X1 - X0), 36, i === N - 1 ? 1 : .2 + .05 * i)).join('') + graph(d, steps.map(t => [t, f(t)]), extra))
const linear = t => t
const spring = (z, w) => t => t >= 1 ? 1 : 1 - Math.exp(-z * t) * Math.cos(w * t)
const back = t => 1 + 2.900 * (t - 1) ** 3 + 1.900 * (t - 1) ** 2
const bounce = t => { const n = 7.5625, d = 2.75; if (t < 1 / d) return n * t * t; if (t < 2 / d) return n * (t -= 1.5 / d) * t + .75; if (t < 2.5 / d) return n * (t -= 2.25 / d) * t + .9375; return n * (t -= 2.625 / d) * t + .984375 }
const inOut = t => t < .5 ? 4 * t ** 3 : 1 - (2 - 2 * t) ** 3 / 2

// The curve cubic-bezier(.65, 0, .35, 1): find the point at time x by halving.
const bezier = x => { let lo = 0, hi = 1; for (let i = 0; i < 30; i++) { const m = (lo + hi) / 2; (1.95 * m * (1 - m) ** 2 + 1.05 * m * m * (1 - m) + m ** 3 < x) ? lo = m : hi = m } return 3 * lo * lo * (1 - lo) + lo ** 3 }

shot('motion-jump', app(`<div class="a" style="left:${X1}px;top:36px;width:${SIZE}px;height:${SIZE}px;border-radius:16px;border:3px dashed #9aa6a1"></div>` + cardAt(X0, 36, .5) + cardAt(X1, 36, 1) + graph('M0 0H100M100-88H200', [[0, 0], [1, 1]])))
shot('motion-linear', move(linear))
term('linear easing, linear interpolation, tweening, inbetween', 'motion-linear', 'motion-jump')
add('ease-in, easing in animation, accelerate curve', 'ease-in', 'motion-linear', move(t => t ** 2.6))
add('ease-out, decelerate curve', 'ease-out', 'motion-linear', move(t => 1 - (1 - t) ** 2.6))
add('ease-in-out, slow in and slow out, easing curve, timing function', 'ease-in-out', 'motion-linear', move(inOut))
term('animation spacing', 'ease-in-out', 'motion-linear')
add('overshoot, back easing', 'overshoot', 'ease-out', move(back))
add('spring animation, underdamped, elastic easing', 'spring', 'ease-out', move(spring(5.5, 15)))
add('damping, critically damped, damping ratio', 'damping', 'spring', move(t => t >= 1 ? 1 : 1 - Math.exp(-7 * t) * (1 + 7 * t)))
add('steps() timing, stepped easing', 'steps', 'motion-linear', move(t => Math.min(1, Math.floor(t * 4 + 1e-6) / 4), { d: 'M0 0H50V-22H100V-44H150V-66H200V-88' }))
add('cubic-bezier, cubic bezier', 'cubic-bezier', 'motion-linear', move(bezier, { d: 'M0 0C130 0 70-88 200-88', extra: `<g stroke="#2b6fc2" stroke-width="3"><path d="M0 0H130M200-88H70"/></g><g fill="#2b6fc2"><circle cx="130" cy="0" r="8"/><circle cx="70" cy="-88" r="8"/></g>` }))
const travel = h => app(steps.map((t, i) => { const y = 200 - h * 4 * t * (1 - t); return cardAt(X0 + t * 330, y, i === N - 1 ? 1 : .25 + .05 * i, 86) }).join('') + `<svg class="a" style="left:0;top:0" width="480" height="320"><path d="${steps.map((t, i) => `${i ? 'L' : 'M'}${X0 + 43 + t * 330} ${243 - 4 * h * t * (1 - t)}`).join('')}" fill="none" stroke="${RED}" stroke-width="5" stroke-dasharray="2 12" stroke-linecap="round" stroke-linejoin="round"/></svg>`)
shot('straight-path', travel(0)); add('arcs, motion path', 'arc', 'straight-path', travel(150))
// A ball-like drop, drawn along time so each bounce is visible.
const drop = f => app(`<div class="a" style="left:20px;right:20px;top:272px;height:6px;border-radius:3px;background:#9aa6a1"></div>` + Array.from({ length: 15 }, (_, i) => i / 14).map((t, i) => `<div class="a dot" style="left:${24 + t * 384}px;top:${28 + f(t) * 196}px;width:48px;height:48px;background:${TEAL};opacity:${i === 14 ? 1 : .3 + i * .03}"></div>`).join('') + `<svg class="a" style="left:0;top:0" width="480" height="320"><path d="${Array.from({ length: 141 }, (_, i) => i / 140).map((t, i) => `${i ? 'L' : 'M'}${48 + t * 384} ${52 + f(t) * 196}`).join('')}" fill="none" stroke="${RED}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/></svg>`)
shot('drop-no-bounce', drop(t => Math.min(1, 7.5625 * t * t))); add('bounce easing', 'bounce', 'drop-no-bounce', drop(bounce))

// Several things at once
const up = 'M12 20V5M5 12l7-7 7 7'
const rise = ps => app(bar('Trips') + `<div class="a r" style="left:20px;top:58px;gap:13px;align-items:flex-start">${trips.slice(0, 3).map((t, i) => `<div style="opacity:${.25 + ps[i] * .75};transform:translateY(${(1 - ps[i]) * 130}px)">${tripCard(t)}</div>`).join('')}</div>` + ps.map((p, i) => p < 1 ? `<div class="a" style="left:${20 + i * 151}px;top:58px;width:138px;height:172px;border:3px dashed #9aa6a1;border-radius:14px"></div><svg class="a" style="left:${69 + i * 151}px;top:${58 + (1 - p) * 130 - 46}px" width="40" height="40" viewBox="0 0 24 24" fill="none" stroke="${RED}" stroke-width="3.200" stroke-linecap="round" stroke-linejoin="round"><path d="${up}"/></svg>` : '').join(''))
shot('rise-together', rise([.55, .55, .55])); add('stagger, staggered reveal', 'stagger', 'rise-together', rise([1, .62, .2]))
const layers = ds => app(`<svg width="480" height="320" viewBox="0 0 480 320"><rect width="480" height="320" fill="#bfe0e6"/><circle cx="${360 - ds[0]}" cy="62" r="30" fill="#fff4d6"/><path transform="translate(${-ds[0]} 0)" d="M-20 210L90 70 190 180 300 50 440 190 560 80 700 220V330H-20z" fill="#8fb7c0"/><path transform="translate(${-ds[1]} 0)" d="M-20 220Q80 150 190 205T420 190T700 200V330H-20z" fill="#4f8b78"/><g transform="translate(${-ds[2]} 0)"><path d="M-20 272H760V330H-20z" fill="#214a40"/>${[70, 230, 330, 500, 610].map(x => `<path d="M${x} 280l-34 0 34-104 34 104z" fill="#214a40"/>`).join('')}</g>
  ${[[34, ds[0]], [186, ds[1]], [298, ds[2]]].map(([y, d]) => `<path d="M440 ${y}h${-d}m14-12l-14 12 14 12" fill="none" stroke="#fff" stroke-width="11" stroke-linecap="round" stroke-linejoin="round"/><path d="M440 ${y}h${-d}m14-12l-14 12 14 12" fill="none" stroke="${RED}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"/>`).join('')}</svg>`)
shot('parallax-off', layers([110, 110, 110])); add('parallax', 'parallax', 'parallax-off', layers([32, 110, 230]))

// Changes from one screen to the next
const full = (p, s = '') => pic(p, `position:absolute;inset:0;${s}`)
shot('photo-first', app(full('lisbon'))); add('crossfade', 'crossfade', 'photo-first', app(full('lisbon') + full('bali', 'opacity:.52')))
const ghost = (x, y, w, h, o, r = 14) => `<div class="a" style="left:${x}px;top:${y}px;width:${w}px;height:${h}px;border-radius:${r}px;overflow:hidden;opacity:${o};box-shadow:0 0 0 3px ${TEAL}">${pic('kyoto', 'width:100%;height:100%')}</div>`
const grow = [0, .33, .66, 1].map((t, i) => ghost(171 - 151 * t, 58 - 46 * t, 138 + 302 * t, 114 + 90 * t, [1, .3, .38, .55][i])).reverse()
add('shared element transition, container transform, hero animation', 'shared-element', 'home', home({ extra: `<div class="a" style="inset:0;background:${BG};opacity:.72"></div>${grow.join('')}<svg class="a" style="left:0;top:0" width="480" height="320" fill="none" stroke="${RED}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"><path d="M164 64L42 28M60 18L40 27l12 18M316 164L438 200M420 210l20-9-12-18"/></svg>` }))
const shelf = (dx, line) => app(bar('Places') + [['bali', -1], ['lisbon', 0], ['kyoto', 1], ['oslo', 2]].map(([p, i]) => `<div class="a" style="left:${120 + i * 254 + dx}px;top:66px;width:240px;height:214px;border-radius:16px;overflow:hidden">${pic(p, 'height:100%')}</div>`).join('') + (line ? `<div class="a" style="left:238px;top:50px;bottom:22px;border-left:4px dashed ${RED}"></div>` : ''))
shot('scroll-between', shelf(-104, true)); add('snap point, scroll snap, scroll snapping', 'snap-point', 'scroll-between', shelf(0, true))
const pull = (g) => app(bar('Trips') + trips.slice(0, 4).map((t, i) => `<div class="a card r" style="left:20px;right:20px;top:${58 + (g ? 44 + i * (62 + 20 - i * 3) : i * 64)}px;height:58px;gap:14px;padding:0 14px">${pic(t[0], 'width:42px;height:42px;border-radius:9px')}<span class="t" style="font-size:19px">${t[1]}</span></div>`).join('') + finger(360, g ? 206 : 150, 50) + `<svg class="a" style="left:342px;top:${g ? 86 : 200}px" width="36" height="76" fill="none" stroke="${RED}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"><path d="M18 4v66M5 57l13 14 13-14"/></svg>`)
shot('pull-hard-stop', pull(false)); add('rubber-banding, overscroll, overscroll bounce', 'rubber-banding', 'pull-hard-stop', pull(true))
const enter = m => app(bar('Trips') + [0, 1, 2, 3].map(i => cardGhost(m ? 171 : 20 + i * 100, [.18, .3, .45, 1][i])).join('') + (m ? '' : `<svg class="a" style="left:0;top:0" width="480" height="320" fill="none" stroke="${RED}" stroke-width="6" stroke-linecap="round" stroke-linejoin="round"><path d="M60 282H400M384 268l16 14-16 14"/></svg>`))
const cardGhost = (x, o) => `<div class="a" style="left:${x}px;top:76px;opacity:${o}">${tripCard(trips[1])}</div>`
shot('slide-far', enter(false))
add('reduced motion', 'reduced-motion', 'slide-far', app(bar('Trips') + cardGhost(320, .55)))
