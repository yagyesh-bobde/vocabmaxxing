// Ways to move around, and searching.
import { BG, INK, LINE, MUTED, TEAL, TINT, add, app, bar, dots, home, icon, list, pic, row, shot, term, trips, tripCard } from '../app.mjs'

const tabs = (sel, names = [['home', 'Trips'], ['map', 'Map'], ['heart', 'Saved'], ['user', 'Me']], extra = () => '') => `<div class="a r" style="left:0;right:0;bottom:0;height:68px;background:#fff;border-top:1px solid ${LINE}">${names.map(([i, t], n) => `<div class="c" style="flex:1;align-items:center;gap:2px;font-size:14px;font-weight:600;color:${n === sel ? TEAL : MUTED};position:relative">${icon(i, 28, n === sel ? TEAL : MUTED, 2.200)}${t}${extra(n)}</div>`).join('')}</div>`
add('tab bar, bottom tab navigator, bottom navigation bar', 'tab-bar', 'home', home({ extra: tabs(0) }))
add('badge count, badge on tab', 'badge-count', 'tab-bar', home({ extra: tabs(0, undefined, n => n === 2 ? `<div class="m" style="position:absolute;left:62px;top:-7px;min-width:25px;height:25px;border-radius:13px;background:#cf3f2e;color:#fff;font-size:16px;font-weight:700;border:2px solid #fff">3</div>` : '') }))
add('bottom app bar', 'bottom-app-bar', 'home', home({ extra: `<div class="a r" style="left:0;right:0;bottom:0;height:72px;background:${TINT};padding:0 24px;gap:32px;color:#084f47">${['search', 'edit', 'share', 'trash'].map(i => icon(i, 28, '#084f47', 2.200)).join('')}<div class="m" style="margin-left:auto;width:52px;height:52px;border-radius:16px;background:${TEAL}">${icon('plus', 30, '#fff', 2.500)}</div></div>` }))
const shifted = (side, w) => `<div class="a" style="left:${w}px;top:0;width:${480 - w}px;height:320px">${home({ cards: trips.slice(0, 3).map(t => tripCard(t, (440 - w - 26) / 3)).join('') })}</div>${side}`
add('navigation rail', 'navigation-rail', 'home', shifted(`<div class="a c" style="left:0;top:0;bottom:0;width:78px;background:#fff;border-right:1px solid ${LINE};padding-top:18px;gap:14px">${[['home', 'Trips'], ['map', 'Map'], ['heart', 'Saved'], ['user', 'Me']].map(([i, t], n) => `<div class="c" style="align-items:center;gap:2px;font-size:14px;font-weight:600;color:${n ? MUTED : '#084f47'}"><div class="m" style="width:54px;height:34px;border-radius:17px;${n ? '' : `background:${TINT}`}">${icon(i, 26, n ? MUTED : '#084f47', 2.200)}</div>${t}</div>`).join('')}</div>`, 78))
const side = (sel, items = [['home', 'Trips'], ['map', 'Map'], ['heart', 'Saved'], ['gear', 'Settings']]) => `<div class="a c" style="left:0;top:0;bottom:0;width:150px;background:#e4e9e2;padding:18px 10px;gap:4px">${items.map(([i, t], n) => `<div class="r" style="height:44px;border-radius:10px;padding:0 10px;gap:10px;font-size:17px;${n === sel ? 'background:#fff;font-weight:600' : ''}">${icon(i, 23, n === sel ? TEAL : INK)}${t}</div>`).join('')}</div>`
add('sidebar navigation, sidebar', 'sidebar-navigation', 'home', shifted(side(0), 150))

// Top bars
const cards = y => `<div class="a r" style="left:20px;top:${y}px;gap:13px">${trips.slice(0, 3).map(t => tripCard(t, 138, 190)).join('')}</div>`
shot('no-bar', app(cards(20)))
add('top app bar', 'top-app-bar', 'no-bar', app(`<div class="a r" style="left:0;right:0;top:0;height:62px;background:${TEAL};color:#fff;padding:0 20px;gap:18px">${icon('menu', 28, '#fff')}<span style="font-size:23px;font-weight:700;flex:1">Trips</span>${icon('search', 27, '#fff')}${dots(true, 27, '#fff')}</div>` + cards(82)))
const compact = `<div class="a m" style="left:0;right:0;top:0;height:52px;background:#fff;border-bottom:1px solid ${LINE};font-size:19px;font-weight:600">Trips</div>`
shot('small-title', app(compact + `<div class="a card" style="left:20px;right:20px;top:68px">${trips.slice(0, 4).map((t, i) => row(t, '', i ? `border-top:1px solid ${LINE}` : '')).join('')}</div>`))
add('large title', 'large-title', 'small-title', app(`<div class="a" style="left:20px;top:34px;font-size:46px;font-weight:700;letter-spacing:-1px">Trips</div><div class="a card" style="left:20px;right:20px;top:108px">${trips.slice(0, 4).map((t, i) => row(t, '', i ? `border-top:1px solid ${LINE}` : '')).join('')}</div>`))
const tall = pic('lisbon', 'position:absolute;left:0;right:0;top:0;height:176px') + `<div class="a" style="left:0;right:0;top:60px;height:116px;background:linear-gradient(transparent,rgba(70,25,8,.75))"></div><div class="a" style="left:20px;top:112px;font-size:40px;font-weight:700;color:#fff;text-shadow:0 2px 10px rgba(60,20,0,.6)">Lisbon</div>`
const days = (y, from = 1, n = 5) => `<div class="a card" style="left:20px;right:20px;top:${y}px">${Array.from({ length: n }, (_, i) => `<div class="r" style="height:56px;padding:0 18px;font-size:18px;${i ? `border-top:1px solid ${LINE}` : ''}"><b style="width:76px">Day ${from + i}</b><span style="color:${MUTED}">${['Old town', 'Tram 28', 'Belem', 'The beach', 'Food market', 'Fly home', 'Rest'][(from + i - 1) % 7]}</span></div>`).join('')}</div>`
shot('tall-header', app(days(194) + tall))
add('collapsing header', 'collapsing-header', 'tall-header', app(days(38, 2, 6) + pic('lisbon', 'position:absolute;left:0;right:0;top:0;height:56px') + `<div class="a r" style="left:0;right:0;top:0;height:56px;padding:0 20px;background:rgba(80,30,10,.42);color:#fff;font-size:22px;font-weight:700;box-shadow:0 2px 10px rgba(0,0,0,.25)">Lisbon</div>`))
const scrolled = head => app(`<div class="a" style="left:0;right:0;top:0">${days(-84, 1, 8)}</div>` + head)
shot('header-gone', scrolled(''))
add('sticky header', 'sticky-header', 'header-gone', scrolled(`<div class="a r" style="left:0;right:0;top:0;height:58px;background:#fff;padding:0 20px;box-shadow:0 3px 14px rgba(10,25,20,.25)"><span class="h1">Lisbon</span></div>`))
const inner = (left, right = '') => app(bar('Lisbon', right, left) + pic('lisbon', 'position:absolute;left:20px;right:20px;top:58px;height:180px;border-radius:14px') + `<div class="a" style="left:20px;top:252px;font-size:19px">Five days by the sea</div>`)
shot('trip-page', inner(''))
const round = i => `<div class="m dot" style="width:42px;height:42px;background:#fff;box-shadow:0 1px 5px rgba(10,25,20,.2)">${icon(i, 27, INK, 2.400)}</div>`
add('back button', 'back-button', 'trip-page', inner(round('back')))
add('close button', 'close-button', 'trip-page', inner('', round('x')))

// Website navigation
const web = (head, body = '') => app(head + body)
const hero = y => pic('kyoto', `position:absolute;left:0;right:0;top:${y}px;bottom:0`)
shot('site-no-nav', web('', hero(0)))
add('navbar', 'navbar', 'site-no-nav', web(`<div class="r" style="height:62px;background:#fff;padding:0 22px;gap:24px;font-size:18px"><b style="font-size:23px;color:${TEAL};flex:1">Trips</b><span>Places</span><span>Deals</span><span>Help</span></div>`, hero(62)))
const crumbs = c => web('', `<div class="a r" style="left:24px;top:22px;gap:8px;font-size:19px;color:${MUTED}">${c}</div>` + `<div class="a" style="left:24px;top:58px;font-size:32px;font-weight:700">Lisbon</div>` + pic('lisbon', 'position:absolute;left:24px;right:24px;top:112px;height:186px;border-radius:14px'))
shot('page-no-crumbs', crumbs(''))
add('breadcrumbs', 'breadcrumbs', 'page-no-crumbs', crumbs(`<span style="color:#1463cc">Home</span>${icon('next', 18)}<span style="color:#1463cc">Europe</span>${icon('next', 18)}<span style="color:#1463cc">Portugal</span>${icon('next', 18)}<b style="color:${INK}">Lisbon</b>`))
const three = list({ items: trips.slice(0, 3) })
add('pagination', 'pagination', 'list-three', three.replace(/<\/div>$/, `<div class="a r" style="left:0;right:0;top:260px;justify-content:center;gap:8px;font-size:19px;font-weight:600">${[icon('back', 22), 1, 2, 3, 4, icon('next', 22)].map(n => `<div class="m" style="width:44px;height:44px;border-radius:12px;${n === 2 ? `background:${TEAL};color:#fff` : 'background:#fff'}">${n}</div>`).join('')}</div></div>`))
const article = nav => app(`<div class="a c" style="left:176px;right:24px;top:-40px;gap:12px;font-size:17px;line-height:1.5"><div style="height:44px"></div><b style="font-size:26px;margin-top:16px">Eat</b><span>Try the grilled fish by the river, then a custard tart while it is warm.</span><b style="font-size:26px;margin-top:8px">Sleep</b><span>Stay near the castle for quiet nights and a view of the roofs.</span></div>${nav}`)
const toc = sel => `<div class="a c" style="left:24px;top:22px;width:126px;font-size:19px;gap:0">${['See', 'Eat', 'Sleep', 'Move'].map((t, i) => `<div class="r" style="height:44px;padding-left:14px;border-left:4px solid ${i === sel ? TEAL : '#cfd6d0'};${i === sel ? `color:${TEAL};font-weight:700` : ''}">${t}</div>`).join('')}</div>`
shot('article', article(''))
add('table of contents', 'table-of-contents', 'article', article(toc(-1)))
add('scrollspy, current page indicator', 'scrollspy', 'table-of-contents', article(toc(1)))
shot('page-end', app(pic('bali', 'position:absolute;left:20px;right:20px;top:20px;height:150px;border-radius:14px') + `<div class="a" style="left:20px;top:182px;font-size:18px">Sun and sand in July.</div>`))
add('site footer', 'site-footer', 'page-end', app(pic('bali', 'position:absolute;left:20px;right:20px;top:20px;height:150px;border-radius:14px') + `<div class="a" style="left:20px;top:182px;font-size:18px">Sun and sand in July.</div><div class="a r" style="left:0;right:0;bottom:0;height:98px;background:#18211f;color:#fff;padding:0 24px;font-size:17px;gap:28px"><b style="font-size:22px;flex:1">Trips</b><span>About</span><span>Help</span><span>Jobs</span><span>Privacy</span></div>`))

// Tabs, steps and pages
const tabPage = head => app(bar('Trips') + head + `<div class="a card" style="left:20px;right:20px;top:122px">${trips.slice(0, 3).map((t, i) => row(t, '', i ? `border-top:1px solid ${LINE}` : '')).join('')}</div>`)
const tab = (mark, names = ['Soon', 'Later', 'Past'], flex = true) => `<div class="a r" style="left:20px;${flex ? 'right:20px' : ''};top:58px;height:50px;font-size:19px;font-weight:600;border-bottom:1.500px solid #cfd6d0;gap:${flex ? 0 : 34}px">${names.map((t, i) => `<div class="m" style="${flex ? 'flex:1;' : ''}height:50px;${i && mark ? `color:${MUTED}` : mark ? `color:${TEAL}` : ''};${!i && mark ? `box-shadow:inset 0 -5px 0 ${TEAL}` : ''}">${t}</div>`).join('')}</div>`
shot('tabs-none', tabPage(''))
add('tabs', 'tabs', 'tabs-none', tabPage(tab(true)))
shot('tabs-no-mark', tabPage(tab(false)))
term('active tab indicator', 'tabs', 'tabs-no-mark')
add('scrollable tabs', 'scrollable-tabs', 'tabs', tabPage(tab(true, ['Soon', 'Later', 'Past', 'Saved', 'Shared', 'Ideas', 'Old'], false) + `<div class="a" style="right:0;top:56px;width:70px;height:50px;background:linear-gradient(90deg,rgba(243,244,239,0),${BG})"></div>`))
const steps = s => app(`<div class="a card c" style="left:40px;right:40px;top:104px;height:180px;padding:24px 28px;gap:16px"><div style="font-size:24px;font-weight:700">Pick your dates</div><div class="field" style="height:58px;font-size:20px">${icon('cal', 26)}12 to 17 May</div></div>${s}`)
shot('steps-none', steps(''))
const dot = (n, t, st) => `<div class="c" style="align-items:center;gap:4px;font-size:15px;font-weight:600;color:${st === 2 ? MUTED : INK};width:60px"><div class="m dot" style="width:38px;height:38px;font-size:18px;${st === 2 ? `border:2.500px solid #aab5b0;background:#fff;color:${MUTED}` : `background:${TEAL};color:#fff`};${st === 1 ? `box-shadow:0 0 0 5px ${TINT}` : ''}">${st === 0 ? icon('check', 24, '#fff', 3.200) : n}</div>${t}</div>`
const join = on => `<div style="flex:1;height:4px;border-radius:2px;margin:0 -4px 22px;background:${on ? TEAL : '#c3cbc5'}"></div>`
add('progress stepper', 'progress-stepper', 'steps-none', steps(`<div class="a r" style="left:50px;right:50px;top:20px">${dot(1, 'Place', 0)}${join(true)}${dot(2, 'Dates', 1)}${join(false)}${dot(3, 'Guests', 2)}${join(false)}${dot(4, 'Pay', 2)}</div>`))
add('step progress text', 'step-progress-text', 'steps-none', steps(`<div class="a" style="left:40px;top:44px;font-size:24px;font-weight:700;color:${TEAL}">Step 2 of 4</div>`))
const slide = d => app(pic('bali', 'position:absolute;left:20px;right:20px;top:20px;height:232px;border-radius:18px') + d)
shot('slide', slide(''))
add('page dots', 'page-dots', 'slide', slide(`<div class="a r" style="left:0;right:0;top:272px;justify-content:center;gap:14px">${[0, 1, 2, 3].map(i => `<div class="dot" style="width:16px;height:16px;background:${i === 1 ? TEAL : '#bcc6c0'}"></div>`).join('')}</div>`))

// Search
const sb = (t, s = '', color = MUTED) => `<div class="a r" style="left:20px;right:20px;top:12px;height:52px;border-radius:26px;background:#fff;box-shadow:0 1px 6px rgba(10,25,20,.2);padding:0 18px;gap:12px;font-size:19px;color:${color};${s}">${icon('search', 26, MUTED)}${t}</div>`
const down = y => `<div class="a card" style="left:20px;right:20px;top:${y}px">${trips.slice(0, 4).map((t, i) => row(t, '', i ? `border-top:1px solid ${LINE}` : '')).join('')}</div>`
shot('rows-only', app(down(20)))
add('search bar', 'search-bar', 'rows-only', app(sb('Search trips') + down(80)))
const results = (hl, y = 80) => { const f = (a, b) => `<div class="r" style="height:56px;padding:0 18px;font-size:19px;border-top:1px solid ${LINE}"><span>${a}${hl ? '<mark style="background:#ffd95e;border-radius:4px;padding:2px 1px">sea</mark>' : 'sea'}${b}</span></div>`; return `<div class="a card" style="left:20px;right:20px;top:${y}px">${f('Hotel by the ', '')}${f('Fresh ', 'food market')}${f('Kayak on the ', '')}${f('Open ', ' swim')}</div>` }
shot('results', app(sb('sea', '', INK) + results(false)))
add('search highlighting', 'search-highlighting', 'results', app(sb('sea', '', INK) + results(true)))
term('search results page', 'results', 'search-bar')
const nothing = x => app(sb('Lisbn', '', INK) + `<div class="a c" style="left:20px;right:20px;top:112px;align-items:center;gap:12px;text-align:center"><div style="font-size:22px;font-weight:700">Nothing for “Lisbn”</div>${x}</div>`)
shot('search-nothing', nothing(''))
add('did you mean', 'did-you-mean', 'search-nothing', nothing(`<div style="font-size:21px">Did you mean <b style="color:#1463cc;text-decoration:underline;text-underline-offset:4px">Lisbon</b>?</div>`))
add('no results state, zero results suggestions', 'no-results-state', 'search-nothing', app(sb('Lisbn', '', INK) + `<div class="a c" style="left:20px;right:20px;top:88px;align-items:center;gap:12px;text-align:center"><div class="m dot" style="width:76px;height:76px;background:${TINT}">${icon('search', 40, TEAL, 2)}</div><div style="font-size:22px;font-weight:700">Nothing for “Lisbn”</div><div class="r" style="gap:10px">${['Lisbon', 'Lisburn', 'Oslo'].map(t => `<span class="btn tone" style="height:42px;border-radius:21px">${t}</span>`).join('')}</div></div>`))
shot('home-search', home({ right: icon('search', 28) }))
add('search overlay', 'search-overlay', 'home-search', home({ right: icon('search', 28), extra: `<div class="scrim"></div><div class="a" style="left:0;right:0;top:0;height:196px;background:#fff;border-radius:0 0 20px 20px;padding:14px 20px"><div class="r" style="height:52px;gap:12px;font-size:21px;border-bottom:2px solid ${TEAL}">${icon('search', 26, TEAL)}<span style="flex:1;color:${MUTED}">Search trips</span>${icon('x', 26)}</div>${['Lisbon', 'Beach hotels'].map(t => `<div class="r" style="height:54px;font-size:19px;gap:12px">${icon('clock', 24, MUTED)}${t}</div>`).join('')}</div>` }))
term('recent searches', 'search-overlay', 'home-search')
const filterRow = c => app(bar('Trips') + (c ? `<div class="a r" style="left:20px;top:60px;gap:10px">${c}</div>` : '') + down(c ? 118 : 60))
add('applied filters', 'applied-filters', 'list', filterRow(['Europe', 'Under $500', 'May'].map(t => `<span class="r" style="height:42px;border-radius:21px;padding:0 10px 0 18px;gap:8px;background:${TEAL};color:#fff;font-size:17px;font-weight:600">${t}${icon('x', 19, '#fff', 2.800)}</span>`).join('')))
shot('list-sorted-off', app(bar('Trips') + down(60)))
add('sort control', 'sort-control', 'list-sorted-off', app(bar('Trips', `<div class="r" style="height:42px;border-radius:12px;background:#fff;border:1.500px solid #aab5b0;padding:0 12px 0 16px;gap:8px;font-size:17px;font-weight:600">Date<svg width="24" height="24" viewBox="0 0 24 24" fill="none" stroke="${INK}" stroke-width="2.400" stroke-linecap="round" stroke-linejoin="round"><path d="M8 5v14M4.500 15.500L8 19l3.500-3.500M16 19V5M12.500 8.500L16 5l3.500 3.500"/></svg></div>`) + down(60)))
