// Charts. Before is always the same numbers as a plain table.
import { INK, LINE, MUTED, RED, TEAL, add, app, shot, term } from '../app.mjs'

const [A, B, C] = ['#257de0', '#f47230', '#00b894'] // three series colours that stay apart for colour blind readers
const GRID = '#dfe3dd', AXIS = '#8b9793'
const card = (title, inner, legend = []) => app(`<div class="a card" style="left:16px;right:16px;top:14px;height:292px"><div class="r" style="height:50px;padding:0 20px;gap:18px"><span style="font-size:20px;font-weight:700;flex:1">${title}</span>${legend.map(([c, t]) => `<span class="r" style="gap:7px;font-size:16px"><i style="width:14px;height:14px;border-radius:4px;background:${c}"></i>${t}</span>`).join('')}</div>${inner}</div>`)
const table = (title, head, rows) => { const h = Math.min(46, Math.floor(232 / (rows.length + 1))), f = h < 34 ? 16 : 18; const line = (r, b) => `<div style="display:grid;grid-template-columns:1.300fr ${'1fr '.repeat(r.length - 1)};height:${h}px;align-items:center;padding:0 20px;font-size:${f}px;border-top:1px solid ${LINE};font-variant-numeric:tabular-nums;${b ? 'font-weight:700' : ''}">${r.map((c, i) => `<span style="text-align:${i ? 'right' : 'left'}">${c}</span>`).join('')}</div>`; return card(title, line(head, true) + rows.map(r => line(r)).join('')) }
/** Drawing area: 448 by 240, the plot itself runs from (46, 10) to (430, 200). */
const plot = (title, svg, legend) => card(title, `<svg width="448" height="240" viewBox="0 0 448 240" font-family="system-ui" font-size="15" fill="${INK}">${svg}</svg>`, legend)
const L = 46, R = 430, T = 10, Z = 200
const y = (v, max) => Z - v / max * (Z - T)
const text = (x, yy, t, o = '') => `<text x="${x}" y="${yy}" ${o.includes('text-anchor') ? '' : 'text-anchor="middle"'} ${o}>${t}</text>`
const grid = (max, ticks, lines = true) => ticks.map(t => (lines || !t ? `<path d="M${L} ${y(t, max)}H${R}" stroke="${t ? GRID : AXIS}" stroke-width="1.500"/>` : '') + text(L - 8, y(t, max) + 5, t, `text-anchor="end" fill="${MUTED}"`)).join('')
const names = (ns, at) => ns.map((n, i) => text(at(i), Z + 24, n)).join('')
const band = n => i => L + (i + .5) * (R - L) / n
const col = (x, w, y0, y1, c, r = 5) => `<path d="M${x} ${y0}V${y1 + r}q0-${r} ${r}-${r}h${w - 2 * r}q${r} 0 ${r} ${r}V${y0}z" fill="${c}"/>`
const line = (pts, c, w = 4) => `<path d="M${pts.map(p => p.join(' ')).join('L')}" fill="none" stroke="${c}" stroke-width="${w}" stroke-linejoin="round" stroke-linecap="round"/>`
const dot = (x, yy, c, r = 6) => `<circle cx="${x}" cy="${yy}" r="${r}" fill="${c}" stroke="#fff" stroke-width="2.500"/>`
const polar = (cx, cy, r, a) => [cx + r * Math.sin(a), cy - r * Math.cos(a)].map(v => +v.toFixed(2))

// Trips per month
const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'], sold = [20, 28, 24, 45, 62, 80]
const mx = i => L + 24 + i * (R - L - 48) / 5
const pts = sold.map((v, i) => [mx(i), y(v, 100)])
shot('table-months', table('Trips sold', ['Month', 'Trips'], months.map((m, i) => [m, sold[i]])))
const base = grid(100, [0, 50, 100]) + names(months, mx)
add('line chart', 'line-chart', 'table-months', plot('Trips sold', base + line(pts, TEAL) + pts.map(p => dot(...p, TEAL)).join('')))
add('area chart', 'area-chart', 'table-months', plot('Trips sold', base + `<path d="M${pts.map(p => p.join(' ')).join('L')}V${Z}H${pts[0][0]}z" fill="${TEAL}" opacity=".32"/>` + line(pts, TEAL)))
const bars = (o = {}) => sold.map((v, i) => col(band(6)(i) - 19, 38, Z, y(v, 100), TEAL) + (o.values ? text(band(6)(i), y(v, 100) - 7, v, 'font-weight="700" font-size="17"') : '')).join('')
const colNames = names(months, band(6))
shot('bar-chart', plot('Trips sold', grid(100, [0, 50, 100]) + bars() + colNames)); term('bar chart', 'bar-chart', 'table-months')
add('horizontal bar chart', 'horizontal-bar-chart', 'table-months', plot('Trips sold', months.map((m, i) => text(56, 23 + i * 38, m, 'text-anchor="end" font-size="17"') + `<path d="M68 ${4 + i * 38}h${sold[i] * 4 - 5}q5 0 5 5v16q0 5-5 5H68z" fill="${TEAL}"/>` + text(76 + sold[i] * 4, 23 + i * 38, sold[i], 'text-anchor="start" font-size="17"')).join('')))
add('lollipop chart', 'lollipop-chart', 'table-months', plot('Trips sold', grid(100, [0, 50, 100]) + sold.map((v, i) => `<path d="M${mx(i)} ${Z}V${y(v, 100)}" stroke="${TEAL}" stroke-width="4"/>` + `<circle cx="${mx(i)}" cy="${y(v, 100)}" r="13" fill="${TEAL}"/>`).join('') + names(months, mx)))
add('step chart', 'step-chart', 'line-chart', plot('Trips sold', base + `<path d="M${pts[0].join(' ')}${pts.slice(1).map(p => `H${p[0]}V${p[1]}`).join('')}" fill="none" stroke="${TEAL}" stroke-width="4" stroke-linejoin="round" stroke-linecap="round"/>`))
shot('bars-bare', plot('Trips sold', bars() + colNames))
add('chart axis, x-axis, y-axis', 'chart-axis', 'bars-bare', plot('Trips sold', grid(100, [0, 50, 100], false) + `<path d="M${L} ${T}V${Z}H${R}" stroke="${INK}" stroke-width="3" fill="none"/>` + bars() + colNames))
shot('bars-no-grid', plot('Trips sold', grid(100, [0, 25, 50, 75, 100], false) + bars() + colNames))
add('line graph gridlines, gridlines', 'gridlines', 'bars-no-grid', plot('Trips sold', grid(100, [0, 25, 50, 75, 100]).replaceAll(GRID, '#a9b4ae') + bars() + colNames))
add('data label', 'data-label', 'bar-chart', plot('Trips sold', grid(100, [0, 50, 100]) + bars({ values: true }) + colNames))
add('reference line', 'reference-line', 'bar-chart', plot('Trips sold', grid(100, [0, 50, 100]) + bars() + `<path d="M${L} ${y(70, 100)}H${R}" stroke="${RED}" stroke-width="3" stroke-dasharray="9 6"/>` + text(L + 6, y(70, 100) - 8, 'Goal 70', 'text-anchor="start" font-weight="700" font-size="17"') + colNames))
add('chart tooltip scrubbing', 'chart-scrubbing', 'line-chart', plot('Trips sold', base + `<path d="M${mx(3)} ${T}V${Z}" stroke="${INK}" stroke-width="2.500"/>` + line(pts, TEAL) + dot(...pts[3], TEAL, 10) + `<rect x="${mx(3) - 104}" y="14" width="94" height="44" rx="10" fill="#18211f"/>` + text(mx(3) - 57, 42, 'Apr 45', 'fill="#fff" font-size="18" font-weight="700"') + `<circle cx="${mx(3)}" cy="${Z - 8}" r="20" fill="rgba(20,30,28,.3)" stroke="#fff" stroke-width="3"/>`))
const honest = ['Ana', 'Ben', 'Mei'], score = [92, 95, 97]
const cut = (lo, ticks) => plot('Happy guests, %', ticks.map(t => `<path d="M${L} ${Z - (t - lo) / (100 - lo) * 190}H${R}" stroke="${t === lo ? AXIS : GRID}" stroke-width="1.500"/>` + text(L - 8, Z - (t - lo) / (100 - lo) * 190 + 5, t, `text-anchor="end" font-weight="700"`)).join('') + score.map((v, i) => col(band(3)(i) - 32, 64, Z, Z - (v - lo) / (100 - lo) * 190, TEAL)).join('') + names(honest, band(3)))
shot('full-axis', cut(0, [0, 50, 100])); add('truncated axis', 'truncated-axis', 'full-axis', cut(90, [90, 95, 100]))
add('sparkline', 'sparkline', 'sparkline-off', card('Trips sold', `<div class="r" style="padding:34px 24px;gap:28px"><span style="font-size:88px;font-weight:700;line-height:1">80</span><svg width="250" height="110">${line(sold.map((v, i) => [8 + i * 45, 104 - v * 1.2]), TEAL, 5)}${dot(233, 8 + 0, TEAL, 8)}</svg></div>`))
shot('sparkline-off', card('Trips sold', `<div class="r" style="padding:34px 24px;gap:28px"><span style="font-size:88px;font-weight:700;line-height:1">80</span><span style="font-size:18px;color:${MUTED}">20, 28, 24, 45, 62, 80</span></div>`))

// Two or three groups per season
const seasons = ['Spring', 'Summer', 'Autumn'], kinds = [[A, 'Beach'], [B, 'City'], [C, 'Snow']], mix = [[20, 30, 10], [50, 20, 5], [15, 35, 20]]
shot('table-seasons', table('Trips by kind', ['', 'Beach', 'City', 'Snow'], seasons.map((s, i) => [s, ...mix[i]])))
const stack = (share) => { const max = share ? 100 : 80; return grid(max, share ? [0, 50, 100] : [0, 40, 80]) + mix.map((r, i) => { let acc = 0; const sum = r.reduce((a, b) => a + b); return r.map((v, j) => { const n = share ? v / sum * 100 : v, a = y(acc, max), b = y(acc + n, max); acc += n; return j === 2 ? col(band(3)(i) - 32, 64, a - 2, b, kinds[j][0]) : `<path d="M${band(3)(i) - 32} ${a - (j ? 2 : 0)}h64V${b}h-64z" fill="${kinds[j][0]}"/>` }).join('') }).join('') + names(seasons, band(3)) }
add('stacked bar chart', 'stacked-bar-chart', 'table-seasons', plot('Trips by kind', stack(false), kinds))
add('100 percent stacked bar', '100-percent-stacked-bar', 'stacked-bar-chart', plot('Trips by kind, %', stack(true), kinds))
const grouped = grid(60, [0, 30, 60]) + mix.map((r, i) => r.map((v, j) => col(band(3)(i) - 50 + j * 34, 32, Z, y(v, 60), kinds[j][0], 4)).join('')).join('') + names(seasons, band(3))
add('grouped bar chart', 'grouped-bar-chart', 'table-seasons', plot('Trips by kind', grouped, kinds))
shot('grouped-no-legend', plot('Trips by kind', grouped)); term('chart legend', 'grouped-bar-chart', 'grouped-no-legend')

// Parts of one whole
const spend = [[A, 'Hotel', 45], [B, 'Flight', 30], [C, 'Food', 25]]
shot('table-spend', table('Where the money goes', ['', 'Share'], spend.map(s => [s[1], s[2] + '%'])))
const slices = (inner) => { let a = 0; return spend.map(([c, n, v]) => { const b = a + v / 100 * 2 * Math.PI, m = (a + b) / 2, r = 104, big = v > 50 ? 1 : 0; const [x0, y0] = polar(150, 114, r, a), [x1, y1] = polar(150, 114, r, b), [i0, j0] = polar(150, 114, inner, a), [i1, j1] = polar(150, 114, inner, b), [tx, ty] = polar(150, 114, inner ? 77 : 66, m); a = b; return `<path d="M${i0} ${j0}L${x0} ${y0}A${r} ${r} 0 ${big} 1 ${x1} ${y1}L${i1} ${j1}${inner ? `A${inner} ${inner} 0 ${big} 0 ${i0} ${j0}` : ''}z" fill="${c}" stroke="#fff" stroke-width="3"/>` + text(tx, ty + 6, v + '%', `font-size="${inner ? 15 : 18}" font-weight="700" fill="${c === A ? '#fff' : INK}"`) }).join('') + spend.map(([c, n], i) => `<rect x="300" y="${58 + i * 42}" width="20" height="20" rx="5" fill="${c}"/>` + text(332, 75 + i * 42, n, 'text-anchor="start" font-size="20"')).join('') }
add('pie chart', 'pie-chart', 'table-spend', plot('Where the money goes', slices(0)))
add('donut chart', 'donut-chart', 'table-spend', plot('Where the money goes', slices(50) + text(150, 123, '$640', 'font-size="28" font-weight="700"')))
add('waffle chart', 'waffle-chart', 'table-spend', plot('Where the money goes', Array.from({ length: 100 }, (_, i) => `<rect x="${40 + (i % 10) * 22}" y="${4 + Math.floor(i / 10) * 22}" width="19" height="19" rx="4" fill="${i < 45 ? A : i < 75 ? B : C}"/>`).join('') + spend.map(([c, n], i) => `<rect x="300" y="${58 + i * 42}" width="20" height="20" rx="5" fill="${c}"/>` + text(332, 75 + i * 42, n, 'text-anchor="start" font-size="20"')).join('')))
const places = [['Lisbon', 40], ['Kyoto', 25], ['Oslo', 15], ['Bali', 12], ['Cairo', 8]]
shot('table-places', table('Visits', ['Place', 'Visits'], places))
// 408 by 220 split so that every area matches its number.
const tm = [[20, 4, 163.2, 220], [183.2, 4, 244.8, 91.67], [183.2, 95.67, 104.9, 128.33], [288.1, 95.67, 139.9, 77], [288.1, 172.67, 139.9, 51.33]]
const tint = ['#0b5f55', '#1b7a6d', '#3b9284', '#5aa799', '#7dbcaf']
add('treemap', 'treemap', 'table-places', plot('Visits', tm.map(([x, yy, w, h], i) => `<rect x="${x + 1.5}" y="${yy + 1.5}" width="${w - 3}" height="${h - 3}" rx="6" fill="${tint[i]}"/>` + text(x + 14, yy + 28, places[i][0], `text-anchor="start" font-size="19" font-weight="700" fill="${i < 2 ? '#fff' : '#06231f'}"`)).join('')))

// Spread and pairs of numbers
const pairs = [[1, 110], [2, 230], [3, 260], [3, 380], [4, 420], [5, 480], [6, 660], [7, 640], [8, 850], [9, 880]]
shot('table-pairs', table('Days and cost', ['Days', ...pairs.slice(0, 5).map(p => p[0])], [['Cost', ...pairs.slice(0, 5).map(p => '$' + p[1])], ['<b>Days</b>', ...pairs.slice(5).map(p => `<b>${p[0]}</b>`)], ['Cost', ...pairs.slice(5).map(p => '$' + p[1])]]))
const px = d => L + d / 10 * (R - L)
const axes = grid(1000, [0, 500, 1000]) + [2, 4, 6, 8, 10].map(d => text(px(d), Z + 22, d, `fill="${MUTED}"`)).join('') + text(238, Z + 38, 'Days', `fill="${MUTED}"`)
const cloud = pairs.map(([d, c]) => dot(px(d), y(c, 1000), TEAL, 9)).join('')
add('scatter plot', 'scatter-plot', 'table-pairs', plot('Days and cost, $', axes + cloud))
add('trend line', 'trend-line', 'scatter-plot', plot('Days and cost, $', axes + cloud + `<path d="M${px(.6)} ${y(76, 1000)}L${px(9.6)} ${y(954, 1000)}" stroke="${RED}" stroke-width="4" stroke-linecap="round"/>`))
const bub = [['Lisbon', 3, 300, 60], ['Kyoto', 8, 800, 35], ['Oslo', 5.500, 480, 14], ['Bali', 7.500, 360, 45]]
shot('table-bubbles', table('Places', ['', 'Days', 'Cost', 'Visits'], bub.map(b => [b[0], b[1], '$' + b[2], b[3]])))
add('bubble chart', 'bubble-chart', 'table-bubbles', plot('Days and cost, $', axes + bub.map(([n, d, c, v]) => `<circle cx="${px(d)}" cy="${y(c, 1000)}" r="${Math.sqrt(v) * 5.200}" fill="${TEAL}" opacity=".78" stroke="#fff" stroke-width="2.500"/>` + (v > 20 ? text(px(d), y(c, 1000) + 5, n, 'fill="#fff" font-weight="700" font-size="16"') : text(px(d), y(c, 1000) - 25, n, 'font-weight="700" font-size="16"'))).join('')))
const ages = [2, 5, 11, 16, 12, 7, 3], ageBins = ['10', '20', '30', '40', '50', '60', '70', '80']
shot('table-ages', table('Age of travellers', ['Ages', 'People'], ages.map((n, i) => [`${ageBins[i]} to ${+ageBins[i] + 9}`, n])))
const bw = (R - L) / 7
add('histogram', 'histogram', 'table-ages', plot('Age of travellers', grid(20, [0, 10, 20]) + ages.map((n, i) => `<rect x="${L + i * bw + 1}" y="${y(n, 20)}" width="${bw - 2}" height="${Z - y(n, 20)}" fill="${TEAL}"/>`).join('') + ageBins.map((a, i) => text(L + i * bw, Z + 24, a)).join('')))
const boxes = [['Lisbon', 60, 90, 120, 160, 220], ['Kyoto', 90, 150, 190, 240, 290], ['Oslo', 80, 110, 130, 200, 260]]
shot('table-boxes', table('Hotel price, $', ['', 'Low', '25%', 'Middle', '75%', 'High'], boxes))
add('box plot', 'box-plot', 'table-boxes', plot('Hotel price, $', grid(300, [0, 100, 200, 300]) + boxes.map(([n, a, b, m, c, d], i) => { const x = band(3)(i), q = v => y(v, 300); return `<path d="M${x} ${q(a)}V${q(b)}M${x} ${q(c)}V${q(d)}M${x - 18} ${q(a)}h36M${x - 18} ${q(d)}h36" stroke="${INK}" stroke-width="3"/><rect x="${x - 34}" y="${q(c)}" width="68" height="${q(b) - q(c)}" rx="4" fill="#9fd0c7" stroke="${INK}" stroke-width="3"/><path d="M${x - 34} ${q(m)}h68" stroke="${INK}" stroke-width="6"/>` }).join('') + names(boxes.map(b => b[0]), band(3))))
const avg = [['Lisbon', 60, 12], ['Kyoto', 78, 7], ['Oslo', 42, 16]]
const means = grid(100, [0, 50, 100]) + avg.map(([n, v], i) => col(band(3)(i) - 34, 68, Z, y(v, 100), '#6fb8ab')).join('') + names(avg.map(a => a[0]), band(3))
shot('means-only', plot('Score', means))
add('error bars', 'error-bars', 'means-only', plot('Score', means + avg.map(([n, v, e], i) => { const x = band(3)(i); return `<path d="M${x} ${y(v - e, 100)}V${y(v + e, 100)}M${x - 16} ${y(v - e, 100)}h32M${x - 16} ${y(v + e, 100)}h32" stroke="${INK}" stroke-width="4" stroke-linecap="round"/>` }).join('')))

// Strength, steps and flow
const week = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'], parts = ['Morning', 'Noon', 'Night'], busy = [[2, 3, 2, 4, 5, 8, 7], [3, 4, 4, 5, 7, 9, 9], [1, 1, 2, 3, 8, 9, 4]]
shot('table-week', table('Busy hours', ['', ...week], parts.map((p, i) => [p, ...busy[i]])))
const ramp = ['#e4f1ee', '#cbe5df', '#aed6ce', '#8fc5bb', '#6fb3a7', '#4f9f92', '#33897b', '#1a7365', '#0b5b50']
add('heatmap, heat map', 'heatmap', 'table-week', plot('Busy hours', parts.map((p, r) => text(88, 40 + r * 66, p, 'text-anchor="end" font-size="17"') + busy[r].map((v, c) => `<rect x="${98 + c * 48}" y="${4 + r * 66}" width="45" height="63" rx="6" fill="${ramp[v - 1]}"/>`).join('')).join('') + week.map((w, c) => text(120 + c * 48, 224, w)).join('')))
const fun = [['Saw it', 100], ['Opened', 60], ['Started', 32], ['Booked', 14]]
shot('table-funnel', table('From visit to booking', ['Step', 'People'], fun))
add('funnel chart', 'funnel-chart', 'table-funnel', plot('From visit to booking', fun.map(([n, v], i) => { const w = v * 2.9, nx = (fun[i + 1]?.[1] ?? 14) * 2.9, cx = 285, t = 2 + i * 57; return `<path d="M${cx - w / 2} ${t}h${w}L${cx + nx / 2} ${t + 53}h${-nx}z" fill="${['#0b5f55', '#1b7a6d', '#3b9284', '#5aa799'][i]}"/>` + text(20, t + 33, n, 'text-anchor="start" font-size="18"') + text(cx, t + 33, v, `font-size="19" font-weight="700" fill="${i < 2 ? '#fff' : '#06231f'}"`) }).join('')))
const cash = [['Budget', 80, 0], ['Hotel', -35, 80], ['Food', -20, 45], ['Refund', 15, 25], ['Left', 40, 0]]
shot('table-cash', table('Trip money, $', ['', 'Change'], cash.map(([n, v], i) => [n, i && i < 4 ? (v > 0 ? '+' : '−') + Math.abs(v) : v])))
add('waterfall chart', 'waterfall-chart', 'table-cash', plot('Trip money, $', grid(80, [0, 40, 80]) + cash.map(([n, v, from], i) => { const top = y(Math.max(from, from + v), 80), low = y(Math.min(from, from + v), 80), x = band(5)(i); return `<rect x="${x - 29}" y="${top}" width="58" height="${low - top}" rx="4" fill="${i === 0 || i === 4 ? '#5f6b68' : v > 0 ? A : B}"/>` + (i < 4 ? `<path d="M${x + 29} ${y(from + v, 80)}H${band(5)(i + 1) - 29}" stroke="${INK}" stroke-width="2"/>` : '') + text(x, (top + low) / 2 + 6, i && i < 4 ? (v > 0 ? '+' : '−') + Math.abs(v) : v, `font-weight="700" font-size="17" fill="${i === 1 || i === 2 ? INK : '#fff'}"`) }).join('') + names(cash.map(c => c[0]), band(5))))
const candles = [['Mon', 40, 52, 56, 36], ['Tue', 52, 47, 60, 42], ['Wed', 47, 66, 70, 45], ['Thu', 66, 58, 72, 52], ['Fri', 58, 80, 86, 55]]
shot('table-candles', table('Price, $', ['', 'Open', 'Close', 'High', 'Low'], candles))
const cy = v => Z - (v - 30) / 60 * 190
add('candlestick chart', 'candlestick-chart', 'table-candles', plot('Price, $', [30, 60, 90].map(t => `<path d="M${L} ${cy(t)}H${R}" stroke="${GRID}" stroke-width="1.500"/>` + text(L - 8, cy(t) + 5, t, `text-anchor="end" fill="${MUTED}"`)).join('') + candles.map(([n, o, c, h, l], i) => { const x = band(5)(i), up = c > o; return `<path d="M${x} ${cy(h)}V${cy(l)}" stroke="${up ? '#0b7a3b' : RED}" stroke-width="4"/><rect x="${x - 19}" y="${cy(Math.max(o, c))}" width="38" height="${Math.abs(cy(o) - cy(c))}" rx="3" fill="${up ? '#fff' : RED}" stroke="${up ? '#0b7a3b' : RED}" stroke-width="4"/>` }).join('') + names(candles.map(c => c[0]), band(5)), [['#0b7a3b', 'Up'], [RED, 'Down']]))
shot('table-flow', table('From booking to trip', ['', 'Beach', 'City'], [['Phone', 45, 15], ['Laptop', 10, 30]]))
const k = 1.900, ribbon = (y0, y1, v, c) => `<path d="M112 ${y0}C230 ${y0} 230 ${y1} 348 ${y1}v${v * k}C230 ${y1 + v * k} 230 ${y0 + v * k} 112 ${y0 + v * k}z" fill="${c}" opacity=".5"/>`
add('sankey diagram', 'sankey-diagram', 'table-flow', plot('From booking to trip', ribbon(6, 6, 45, A) + ribbon(6 + 45 * k, 6 + 55 * k + 26, 15, A) + ribbon(6 + 60 * k + 26, 6 + 45 * k, 10, B) + ribbon(6 + 70 * k + 26, 6 + 70 * k + 26, 30, B) + [[96, 6, 60, A, 'Phone', 84, 'end'], [96, 6 + 60 * k + 26, 40, B, 'Laptop', 84, 'end'], [348, 6, 55, TEAL, 'Beach', 376, 'start'], [348, 6 + 55 * k + 26, 45, TEAL, 'City', 376, 'start']].map(([x, yy, v, c, n, tx, an]) => `<rect x="${x}" y="${yy}" width="16" height="${v * k}" rx="3" fill="${c}"/>` + text(tx, yy + v * k / 2 + 6, n, `text-anchor="${an}" font-size="18" font-weight="600"`)).join('')))
const skill = [['Food', 9], ['Beach', 8], ['Art', 6], ['Price', 7], ['Night', 5]]
shot('table-skill', table('Lisbon, out of 10', ['', 'Score'], skill))
const web = r => skill.map((_, i) => polar(224, 124, r, i * 2 * Math.PI / 5).join(' ')).join('L')
add('radar chart', 'radar-chart', 'table-skill', plot('Lisbon, out of 10', [32, 64, 96].map(r => `<path d="M${web(r)}z" fill="none" stroke="#c3cbc5" stroke-width="2"/>`).join('') + skill.map((_, i) => `<path d="M224 124L${polar(224, 124, 96, i * 2 * Math.PI / 5).join(' ')}" stroke="#c3cbc5" stroke-width="2"/>`).join('') + `<path d="M${skill.map(([, v], i) => polar(224, 124, v * 9.6, i * 2 * Math.PI / 5).join(' ')).join('L')}z" fill="${TEAL}" fill-opacity=".35" stroke="${TEAL}" stroke-width="4" stroke-linejoin="round"/>` + skill.map(([n, v], i) => dot(...polar(224, 124, v * 9.6, i * 2 * Math.PI / 5), TEAL) + text(...[224 + 128 * Math.sin(i * 2 * Math.PI / 5), 130 - 114 * Math.cos(i * 2 * Math.PI / 5)], n, 'font-size="17"')).join('')))
shot('table-full', table('Rooms full', ['', 'Now'], [['Full', '72%'], ['Empty', '28%']]))
const arc = (a, b, c) => `<path d="M${polar(224, 180, 130, a).join(' ')}A130 130 0 0 1 ${polar(224, 180, 130, b).join(' ')}" fill="none" stroke="${c}" stroke-width="34"/>`
add('gauge chart', 'gauge-chart', 'table-full', plot('Rooms full', arc(-Math.PI / 2, Math.PI / 2, '#d5dcd6') + arc(-Math.PI / 2, -Math.PI / 2 + .72 * Math.PI, TEAL) + `<path d="M224 180L${polar(224, 180, 100, -Math.PI / 2 + .72 * Math.PI).join(' ')}" stroke="${INK}" stroke-width="7" stroke-linecap="round"/><circle cx="224" cy="180" r="12" fill="${INK}"/>` + text(224, 226, '72%', 'font-size="28" font-weight="700"') + text(94, 204, '0', 'font-size="17"') + text(354, 204, '100', 'font-size="17"')))
const target = [18, 24, 34, 40, 52, 60]
shot('table-target', table('Trips sold', ['Month', 'This year', 'Last year'], months.map((m, i) => [m, sold[i], target[i]])))
add('combo chart', 'combo-chart', 'table-target', plot('Trips sold', grid(100, [0, 50, 100]) + sold.map((v, i) => col(band(6)(i) - 19, 38, Z, y(v, 100), '#8cc4ba')).join('') + line(target.map((v, i) => [band(6)(i), y(v, 100)]), B) + target.map((v, i) => dot(band(6)(i), y(v, 100), B)).join('') + colNames, [['#8cc4ba', 'This year'], [B, 'Last year']]))
const then = [['Lisbon', 30, 75], ['Kyoto', 55, 60], ['Oslo', 70, 40]]
shot('table-change', table('Visits', ['', '2025', '2026'], then))
add('slope chart', 'slope-chart', 'table-change', plot('Visits', `<path d="M140 8V200M310 8V200" stroke="${GRID}" stroke-width="2.500"/>` + then.map(([n, a, b], i) => { const p = v => 205 - v * 2.4; return line([[140, p(a)], [310, p(b)]], [A, B, C][i], 5) + dot(140, p(a), [A, B, C][i], 9) + dot(310, p(b), [A, B, C][i], 9) + text(326, p(b) + 6, `${n} ${b}`, 'text-anchor="start" font-size="18"') + text(124, p(a) + 6, a, 'text-anchor="end" font-size="18"') }).join('') + text(140, 228, '2025', 'font-size="17"') + text(310, 228, '2026', 'font-size="17"')))
add('dumbbell chart', 'dumbbell-chart', 'table-change', plot('Visits', then.map(([n, a, b], i) => { const p = v => 100 + v * 4, yy = 38 + i * 66; return text(84, yy + 6, n, 'text-anchor="end" font-size="18"') + `<path d="M${p(a)} ${yy}H${p(b)}" stroke="#aebbb5" stroke-width="8"/>` + dot(p(a), yy, B, 13) + dot(p(b), yy, A, 13) }).join('') + [0, 40, 80].map(v => text(100 + v * 4, 226, v, `fill="${MUTED}"`)).join(''), [[B, '2025'], [A, '2026']]))
const plan = [['Visa', 0, 2], ['Flights', 1, 3], ['Hotel', 2, 5], ['Pack', 5, 6]]
shot('table-plan', table('Trip plan', ['Task', 'Starts', 'Ends'], plan.map(([n, a, b]) => [n, 'Week ' + (a + 1), 'Week ' + b])))
add('Gantt chart', 'gantt-chart', 'table-plan', plot('Trip plan', Array.from({ length: 7 }, (_, i) => `<path d="M${100 + i * 54} 4V204" stroke="${GRID}" stroke-width="1.500"/>` + (i < 6 ? text(127 + i * 54, 226, i + 1, `fill="${MUTED}" font-size="16"`) : '')).join('') + plan.map(([n, a, b], i) => text(88, 36 + i * 50, n, 'text-anchor="end" font-size="18"') + `<rect x="${101.5 + a * 54}" y="${13 + i * 50}" width="${(b - a) * 54 - 3}" height="34" rx="8" fill="${TEAL}"/>`).join('')))
