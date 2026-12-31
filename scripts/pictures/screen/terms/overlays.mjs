// Everything that opens on top of the screen.
import { INK, LINE, MUTED, RED, TEAL, TINT, add, app, bar, cursor, detail, dots, face, home, icon, list, pic, row, shot, term, trips } from '../app.mjs'

const scrim = '<div class="scrim"></div>'
const over = (extra, o = {}) => home({ ...o, extra })
const btn = (t, k = 'fill', s = '') => `<div class="btn ${k}" style="${s}">${t}</div>`
const box = (w, h, inner, style = '') => `<div class="pop c" style="left:${(480 - w) / 2}px;top:${(320 - h) / 2}px;width:${w}px;height:${h}px;padding:22px 24px;${style}">${inner}</div>`
const say = (title, text) => `<div style="font-size:22px;font-weight:700">${title}</div><div style="color:${MUTED};margin-top:6px;font-size:17px">${text}</div>`
const buttons = (...b) => `<div class="r" style="gap:10px;margin-top:auto;justify-content:flex-end">${b.join('')}</div>`
const item = (ic, t, o = {}) => `<div class="r" style="height:${o.h ?? 42}px;padding:0 14px;gap:12px;font-size:17px;${o.color ? `color:${o.color};` : ''}${o.style ?? ''}">${ic ? icon(ic, 21, o.color ?? INK) : ''}<span style="flex:1">${t}</span>${o.right ?? ''}</div>`
const menu = (x, y, w, items, style = '') => `<div class="pop" style="left:${x}px;top:${y}px;width:${w}px;padding:6px 0;border-radius:14px;${style}">${items}</div>`
const more = `<div class="m" style="width:40px;height:40px;border-radius:12px;background:#e4e8e1">${dots(false)}</div>`

// Dialogs
const save = box(310, 170, say('Save this trip?', 'You can change it later.') + buttons(btn('Not now', 'line'), btn('Save')))
add('modal dialog, modal, blocking dialog', 'modal-dialog', 'home', over(scrim + save))
term('overlay', 'modal-dialog', 'home')
shot('dialog-no-scrim', over(save))
term('scrim, backdrop', 'modal-dialog', 'dialog-no-scrim')
add('non-modal dialog', 'non-modal-dialog', 'home', over(`<div class="pop" style="left:228px;top:84px;width:232px;height:176px;overflow:hidden"><div class="r" style="height:42px;padding:0 14px;background:#e8ece6;justify-content:space-between"><b>Notes</b>${icon('x', 20)}</div><div style="padding:14px 16px;font-size:17px;line-height:1.5">Pack sun cream<br>Book the tram<span style="display:inline-block;width:2px;height:20px;background:${TEAL};vertical-align:-4px;margin-left:2px"></span></div></div>`))
add('alert dialog', 'alert-dialog', 'home', over(scrim + box(300, 230, `<div class="dot m" style="width:46px;height:46px;background:#fbe3df;margin-bottom:10px">${icon('warn', 26, RED)}</div>` + say('Payment failed', 'Lisbon is not booked yet.') + buttons(btn('Try again', 'red')), 'align-items:center;text-align:center')))
add('confirmation dialog', 'confirmation-dialog', 'home', over(scrim + box(310, 170, say('Delete Lisbon?', 'This can’t be undone.') + buttons(btn('Cancel', 'line'), btn('Delete', 'red')))))
add('prompt dialog', 'prompt-dialog', 'home', over(scrim + box(310, 190, `<div style="font-size:22px;font-weight:700;margin-bottom:12px">Name this trip</div><div class="field" style="border-color:${TEAL};border-width:2px">Summer<span style="width:2px;height:22px;background:${TEAL};margin-left:-8px"></span></div>` + buttons(btn('Cancel', 'line'), btn('OK')))))
add('permission dialog', 'permission-dialog', 'home', over(scrim + `<div class="pop c" style="left:105px;top:66px;width:270px;height:188px;text-align:center"><div style="padding:22px 20px 0;font-weight:700;font-size:18px">Let “Trips” use your location?</div><div style="padding:6px 20px;color:${MUTED}">To show places near you.</div><div class="r" style="margin-top:auto;border-top:1px solid ${LINE};height:50px;font-size:17px;color:#1769d2"><div class="m" style="flex:1;height:100%;border-right:1px solid ${LINE}">Don’t allow</div><div class="m" style="flex:1;font-weight:600">Allow</div></div></div>`))
add('full-screen modal', 'full-screen-modal', 'home', app(`<div style="position:absolute;inset:0;background:#fff"><div class="r" style="height:58px;padding:0 20px;gap:14px;border-bottom:1px solid ${LINE}">${icon('x', 26)}<b style="font-size:20px;flex:1">New trip</b><span style="font-size:18px;font-weight:600;color:${TEAL}">Save</span></div><div class="c" style="padding:24px 60px;gap:16px"><div class="field" style="color:${MUTED}">Where to?</div><div class="field" style="color:${MUTED}">${icon('cal', 22)}Dates</div><div class="field" style="color:${MUTED}">${icon('user', 22)}Guests</div></div></div>`))
add('stacked modals', 'stacked-modals', 'modal-dialog', over(scrim + save + scrim + box(260, 136, `<div style="font-size:20px;font-weight:700">Are you sure?</div>` + buttons(btn('No', 'line'), btn('Yes')), 'transform:translate(26px,30px)')))
add('interstitial', 'interstitial', 'home', app(pic('bali', 'position:absolute;inset:0') + `<div class="a" style="inset:0;background:linear-gradient(90deg,rgba(5,40,45,.72),rgba(5,40,45,.05) 75%)"></div><div class="a c" style="left:32px;top:74px;gap:10px;color:#fff;width:250px;align-items:flex-start"><div style="font-size:34px;font-weight:700;line-height:1.1">Bali, half price</div><div style="font-size:18px">This week only</div>${btn('See the deal', 'fill', 'background:#fff;color:#084f47;margin-top:10px')}</div><div class="a dot m" style="right:20px;top:20px;width:40px;height:40px;background:rgba(0,0,0,.45)">${icon('x', 24, '#fff')}</div>`))
const lit = app(`<div style="position:absolute;inset:0;background:#0b0e0d"></div>` + pic('kyoto', 'position:absolute;left:62px;top:26px;width:356px;height:268px;border-radius:6px') + `<div class="a" style="right:16px;top:16px">${icon('x', 28, '#fff')}</div><div class="a" style="left:16px;top:146px">${icon('back', 30, '#fff')}</div><div class="a" style="right:16px;top:146px">${icon('next', 30, '#fff')}</div>`)
add('lightbox', 'lightbox', 'home', lit)

// Sheets and side panels
const grab = `<div style="width:44px;height:5px;border-radius:3px;background:#b8c1bc;margin:10px auto 0"></div>`
const sheet = (h, inner, style = '') => `<div class="a" style="left:0;right:0;bottom:0;height:${h}px;background:#fff;border-radius:22px 22px 0 0;box-shadow:0 -6px 28px rgba(10,25,20,.24);${style}">${inner}</div>`
const sheetBody = `<div style="padding:12px 24px 0"><div style="font-size:22px;font-weight:700">Lisbon</div><div class="s" style="font-size:16px">12 to 17 May</div></div>`
const sheetRows = item('bed', 'Hotel', { style: 'padding:0 24px;height:44px' }) + item('plane', 'Flight', { style: 'padding:0 24px;height:44px' })
const half = sheet(180, grab + sheetBody + sheetRows)
add('bottom sheet, modal bottom sheet', 'bottom-sheet', 'home', over(scrim + half))
add('persistent bottom sheet', 'persistent-bottom-sheet', 'home', over(sheet(116, grab + sheetBody + `<div class="a" style="right:24px;top:36px">${btn('Open')}</div>`)))
add('peek height', 'peek-height', 'home', over(sheet(66, grab + `<div class="r" style="padding:9px 24px;justify-content:space-between"><b style="font-size:20px">Lisbon</b>${icon('up', 24)}</div>`)))
add('expanding sheet', 'expanding-sheet', 'peek-height', over(scrim + sheet(276, grab + sheetBody + sheetRows + item('map', 'Places', { style: 'padding:0 24px;height:44px' }) + `<div style="padding:12px 24px">${btn('Open trip', 'fill', 'width:100%')}</div>`)))
shot('sheet-no-grabber', over(scrim + sheet(180, '<div style="height:15px"></div>' + sheetBody + sheetRows)))
add('grabber handle', 'grabber-handle', 'sheet-no-grabber', over(scrim + sheet(180, `<div style="width:64px;height:7px;border-radius:4px;background:${TEAL};margin:8px auto 0"></div>` + sheetBody + sheetRows)))
const stop = (h, t) => `<div class="a" style="left:0;right:0;bottom:${h}px;border-top:3px dashed #ffd27a"></div><div class="a" style="right:14px;bottom:${h - 28}px;background:#ffd27a;border-radius:8px;padding:1px 9px;font-weight:700;font-size:15px">${t}</div>`
add('detent', 'detent', 'bottom-sheet', over(scrim + half + stop(292, 'Full') + stop(180, 'Half') + stop(66, 'Low')))
add('action sheet', 'action-sheet', 'home', over(scrim + `<div class="a c" style="left:90px;right:90px;bottom:14px;gap:10px;text-align:center;font-size:19px;color:#1769d2"><div style="background:#fff;border-radius:16px"><div class="m" style="height:52px">Share trip</div><div class="m" style="height:52px;border-top:1px solid ${LINE}">Copy trip</div><div class="m" style="height:52px;border-top:1px solid ${LINE};color:${RED}">Delete trip</div></div><div class="m" style="background:#fff;border-radius:16px;height:52px;font-weight:700">Cancel</div></div>`))
const appIcon = (ic, t, c) => `<div class="c" style="align-items:center;gap:6px;font-size:14px"><div class="m" style="width:54px;height:54px;border-radius:14px;background:${c}">${icon(ic, 28, '#fff')}</div>${t}</div>`
add('share sheet', 'share-sheet', 'home', over(scrim + sheet(236, grab + `<div class="r" style="padding:14px 26px;gap:22px;border-bottom:1px solid ${LINE}">${['Ana', 'Ben', 'Mei', 'Kofi'].map((n, i) => `<div class="c" style="align-items:center;gap:4px;font-size:14px">${face(54, i)}${n}</div>`).join('')}</div><div class="r" style="padding:16px 26px;gap:22px">${appIcon('link', 'Link', '#5f6b68')}${appIcon('photo', 'Photos', '#e08a2c')}${appIcon('bell', 'Remind', '#7a55c7')}${appIcon('copy', 'Copy', '#2b76c9')}</div>`)))
add('page sheet', 'page-sheet', 'home', `<div style="position:absolute;inset:0;background:#000"></div><div class="a" style="inset:0;transform:scale(.92) translateY(-4px);border-radius:14px;overflow:hidden;filter:brightness(.7)">${home()}</div><div class="a" style="left:0;right:0;top:32px;bottom:0;background:#fff;border-radius:16px 16px 0 0"><div class="r" style="height:56px;padding:0 20px;justify-content:space-between;font-size:18px"><span style="color:${TEAL}">Cancel</span><b>New trip</b><b style="color:${TEAL}">Add</b></div><div class="c" style="padding:12px 60px;gap:16px"><div class="field" style="color:${MUTED}">Where to?</div><div class="field" style="color:${MUTED}">${icon('cal', 22)}Dates</div></div></div>`)
const nav = `<div class="r" style="gap:12px;padding:20px 20px 14px">${face(46, 0)}<b style="font-size:19px">Ana</b></div>` + [['home', 'Trips'], ['map', 'Map'], ['heart', 'Saved'], ['gear', 'Settings']].map(([i, t], n) => item(i, t, { h: 46, style: `padding:0 20px;${n ? '' : `background:${TINT};font-weight:600`}` })).join('')
const drawer = `<div class="a" style="left:0;top:0;bottom:0;width:224px;background:#fff;box-shadow:6px 0 28px rgba(10,25,20,.28)">${nav}</div>`
shot('home-menu', home({ left: icon('menu', 28) }))
add('navigation drawer, drawer, drawer navigation', 'navigation-drawer', 'home-menu', home({ left: icon('menu', 28), extra: scrim + drawer }))
add('push drawer', 'push-drawer', 'home-menu', `<div class="a" style="left:0;top:0;bottom:0;width:224px;background:#fff">${nav}</div><div class="a" style="left:224px;top:0;width:480px;height:320px;box-shadow:-4px 0 20px rgba(10,25,20,.2)">${home({ left: icon('menu', 28) })}</div>`)
const filter = `<div class="r" style="justify-content:space-between;padding:18px 20px 10px"><b style="font-size:20px">Filters</b>${icon('x', 24)}</div>` + ['Beach', 'City', 'Mountains'].map((t, i) => `<div class="r" style="padding:0 20px;height:46px;gap:12px;font-size:18px"><div class="m" style="width:24px;height:24px;border-radius:7px;${i ? 'border:2px solid #9aa6a1' : `background:${TEAL}`}">${i ? '' : icon('check', 19, '#fff', 3)}</div>${t}</div>`).join('') + `<div style="padding:16px 20px">${btn('Show 8', 'fill', 'width:100%')}</div>`
add('side sheet', 'side-sheet', 'home', over(`<div class="a" style="right:0;top:0;bottom:0;width:214px;background:#fff;border-left:1px solid ${LINE};box-shadow:-6px 0 28px rgba(10,25,20,.22)">${filter}</div>`))
add('slide-over', 'slide-over', 'home', over(`<div class="pop" style="right:10px;top:10px;bottom:10px;width:206px;border-radius:20px;overflow:hidden">${filter}</div>`))

// Small floating things
const heartBar = `<div class="m" style="width:40px;height:40px;border-radius:12px;background:#e4e8e1">${icon('bell', 24)}</div>`
shot('home-bell', home({ right: heartBar }))
const arrow = (x, y, up = true, c = '#fff') => `<div class="a" style="left:${x}px;top:${y}px;width:22px;height:22px;background:${c};transform:rotate(45deg);border-radius:4px;${up ? 'box-shadow:-3px -3px 8px rgba(10,25,20,.08)' : ''}"></div>`
const pops = (caret) => home({ right: heartBar, extra: `<div class="pop" style="left:214px;top:66px;width:248px;height:150px;padding:16px 18px"><b style="font-size:19px">Trip alerts</b><div style="color:${MUTED};font-size:17px;margin:4px 0 14px">Gate and delay news</div>${btn('Turn on', 'fill', 'width:100%')}</div>${caret ? arrow(429, 57) : ''}` })
add('popover', 'popover', 'home-bell', pops(true))
shot('popover-no-caret', pops(false))
term('caret', 'popover', 'popover-no-caret')
const tip = (x, y, w, t, ax) => `<div class="a m" style="left:${x}px;top:${y}px;width:${w}px;height:40px;border-radius:10px;background:#18211f;color:#fff;font-size:17px">${t}</div>${arrow(ax, y - 5, false, '#18211f').replace('width:22px;height:22px', 'width:14px;height:14px')}`
shot('home-hover', home({ right: heartBar, extra: cursor(446, 32) }))
add('tooltip', 'tooltip', 'home-hover', home({ right: heartBar, extra: tip(338, 58, 122, 'Trip alerts', 433) + cursor(446, 32) }))
add('rich tooltip', 'rich-tooltip', 'home-hover', home({ right: heartBar, extra: `<div class="a c" style="left:230px;top:62px;width:230px;height:138px;border-radius:14px;background:#18211f;color:#fff;padding:14px 18px"><b style="font-size:19px">Trip alerts</b><span style="font-size:16px;opacity:.85;margin-top:3px">Get news about gates and late flights.</span><b style="margin-top:auto;color:#7fd8c8;font-size:17px">Learn more</b></div>` + arrow(429, 56, false, '#18211f').replace('width:22px;height:22px', 'width:16px;height:16px') + cursor(446, 32) }))
shot('home-point', home({ extra: cursor(262, 200) }))
add('hover card', 'hover-card', 'home-point', over(`<div class="pop" style="left:118px;top:34px;width:244px;height:160px;overflow:hidden">${pic('kyoto', 'height:78px')}<div style="padding:10px 16px"><b style="font-size:19px">Kyoto, Japan</b><div class="s" style="font-size:16px">7 days, 4 places saved</div></div></div>` + cursor(262, 200)))
const hole = (x, y, r) => `<div class="a dot" style="left:${x - r}px;top:${y - r}px;width:${2 * r}px;height:${2 * r}px;box-shadow:0 0 0 600px rgba(12,20,18,.72)"></div>`
add('spotlight overlay', 'spotlight-overlay', 'home-bell', home({ right: heartBar, extra: hole(440, 28, 32) }))
add('coach mark', 'coach-mark', 'home-bell', home({ right: heartBar, extra: hole(440, 28, 32) + `<div class="a" style="left:150px;top:96px;width:220px;color:#fff;font-size:23px;font-weight:700;line-height:1.25">Tap here for flight alerts</div><svg class="a" style="left:360px;top:62px" width="80" height="80" fill="none" stroke="#fff" stroke-width="3.500" stroke-linecap="round" stroke-linejoin="round"><path d="M4 62Q58 62 68 10M56 20L68 8l8 15"/></svg>` }))
add('teaching bubble', 'teaching-bubble', 'home-bell', home({ right: heartBar, extra: `<div class="a c" style="left:210px;top:68px;width:250px;height:142px;border-radius:16px;background:${TEAL};color:#fff;padding:16px 18px;box-shadow:0 10px 28px rgba(10,25,20,.3)"><b style="font-size:19px">Never miss a flight</b><span style="font-size:16px;margin-top:3px">The bell sends you gate news.</span><div class="r" style="margin-top:auto;justify-content:flex-end">${btn('Got it', 'fill', 'background:#fff;color:#084f47;height:38px')}</div></div>${arrow(429, 60, false, TEAL)}` }))
add('hotspot', 'hotspot', 'home', over(`<div class="a dot" style="left:205px;top:88px;width:70px;height:70px;background:rgba(207,63,46,.25)"></div><div class="a dot" style="left:219px;top:102px;width:42px;height:42px;background:rgba(207,63,46,.45)"></div><div class="a dot" style="left:230px;top:113px;width:20px;height:20px;background:${RED};border:3px solid #fff"></div>`))

// Menus
const trio = item('edit', 'Edit') + item('share', 'Share') + item('trash', 'Delete', { color: RED })
shot('home-more', home({ right: more }))
add('dropdown menu, popover menu', 'dropdown-menu', 'home-more', home({ right: more, extra: menu(276, 56, 184, trio) }))
term('overflow menu', 'dropdown-menu', 'home-more')
shot('home-point-photo', home({ extra: cursor(250, 108) }))
add('context menu', 'context-menu', 'home-point-photo', over(`<div class="a" style="left:171px;top:58px;width:138px;height:172px;border-radius:14px;border:3px solid ${TEAL}"></div>` + menu(268, 128, 176, trio) + cursor(250, 108)))
add('meatball menu', 'meatball-menu', 'home', home({ right: `<div class="m dot" style="width:44px;height:44px;background:${TINT}">${dots(false, 30, '#084f47')}</div>` }))
add('kebab menu', 'kebab-menu', 'home', home({ right: `<div class="m dot" style="width:44px;height:44px;background:${TINT}">${dots(true, 30, '#084f47')}</div>` }))
add('hamburger menu', 'hamburger-menu', 'home', home({ left: `<div class="m dot" style="width:44px;height:44px;background:${TINT}">${icon('menu', 28, '#084f47', 2.500)}</div>` }))
add('cascading menu', 'cascading-menu', 'dropdown-menu', home({ right: more, extra: menu(276, 56, 184, item('edit', 'Edit') + item('share', 'Share', { right: icon('next', 18), style: `background:${TINT}` }) + item('trash', 'Delete', { color: RED })) + menu(114, 98, 158, item('link', 'Link') + item('photo', 'Photo') + item('copy', 'Text')) }))
add('menu separator', 'menu-separator', 'dropdown-menu', home({ right: more, extra: menu(276, 56, 184, item('edit', 'Edit') + item('share', 'Share') + `<div style="height:2px;background:#aeb8b3;margin:7px 0"></div>` + item('trash', 'Delete', { color: RED })) }))
const sorts = on => home({ right: more, extra: menu(276, 56, 184, item('', 'By date', { right: on ? icon('check', 26, TEAL, 3.5) : '' }) + item('', 'By name') + item('', 'By place')) })
shot('menu-unchecked', sorts(false))
add('checkable menu item', 'checkable-menu-item', 'menu-unchecked', sorts(true))
const flipRows = o => list({ right: () => dots(false, 24, MUTED), extra: o })
shot('menu-cut-off', flipRows(menu(262, 266, 176, trio)))
add('collision flipping', 'collision-flipping', 'menu-cut-off', flipRows(menu(262, 116, 176, trio)))
const petal = (a, ic, on) => { const x = 240 + 88 * Math.cos(a), y = 152 + 88 * Math.sin(a); return `<div class="a dot m" style="left:${x - 29}px;top:${y - 29}px;width:58px;height:58px;background:${on ? TEAL : '#fff'};box-shadow:0 4px 14px rgba(0,0,0,.28)">${icon(ic, 28, on ? '#fff' : INK)}</div>` }
add('radial menu', 'radial-menu', 'home', over(`<div class="a" style="inset:0;background:rgba(12,20,18,.35)"></div>` + ['share', 'heart', 'edit', 'trash', 'map', 'copy'].map((ic, i) => petal(-Math.PI / 2 + i * Math.PI / 3, ic, i === 0)).join('') + `<div class="a dot m" style="left:212px;top:124px;width:56px;height:56px;background:#18211f">${icon('x', 28, '#fff')}</div>`))
add('command palette, quick switcher', 'command-palette', 'home', over(scrim + `<div class="pop" style="left:70px;top:36px;width:340px;height:226px;overflow:hidden"><div class="r" style="height:56px;padding:0 18px;gap:12px;font-size:20px;border-bottom:1px solid ${LINE}">${icon('search', 24, MUTED)}<span>new<span style="display:inline-block;width:2px;height:22px;background:${TEAL};vertical-align:-4px;margin-left:1px"></span></span></div><div style="padding:8px">${item('plus', 'New trip', { h: 50, style: `background:${TINT};border-radius:10px;font-weight:600`, right: '<span style="font-size:15px;opacity:.7">return</span>' })}${item('map', 'New place', { h: 50 })}${item('edit', 'New note', { h: 50 })}</div></div>`))
const site = (extra = '') => app(`<div class="r" style="height:56px;background:#fff;padding:0 22px;gap:26px;font-size:17px;border-bottom:1px solid ${LINE}"><b style="font-size:22px;color:${TEAL};flex:1">Trips</b><span class="r" style="gap:4px;font-weight:600">Places ${icon('down', 16)}</span><span>Deals</span><span>Help</span></div>` + pic('bali', 'height:264px') + `<div class="a" style="left:28px;top:104px;font-size:36px;font-weight:700;line-height:1.1;width:230px">Go somewhere new</div>${extra}`)
shot('website', site())
add('mega menu', 'mega-menu', 'website', site(`<div class="a r" style="left:0;right:0;top:56px;height:198px;background:#fff;box-shadow:0 14px 28px rgba(10,25,20,.25);padding:18px 24px;gap:24px;align-items:flex-start">${[['Europe', 'Lisbon', 'Oslo', 'Rome'], ['Asia', 'Kyoto', 'Bali', 'Hanoi'], ['Africa', 'Cairo', 'Accra', 'Fez']].map(c => `<div class="c" style="gap:9px;font-size:17px;width:78px"><b style="color:${TEAL}">${c[0]}</b>${c.slice(1).map(x => `<span>${x}</span>`).join('')}</div>`).join('')}${pic('kyoto', 'width:120px;height:150px;border-radius:12px')}</div>`))
add('flyout panel', 'flyout-panel', 'website', site(`<div class="pop" style="left:226px;top:62px;width:232px;padding:8px">${[['lisbon', 'Lisbon', 'From $210'], ['kyoto', 'Kyoto', 'From $690'], ['oslo', 'Oslo', 'From $180']].map(t => row(t, '', 'padding:0 8px;height:58px')).join('')}</div>`))
const notes = extra => app(bar('Notes') + `<div class="a card" style="left:20px;right:20px;top:58px;height:242px;padding:20px 22px;font-size:20px;line-height:1.7">Pack sun cream<br>${extra}</div>`)
shot('notes', notes('/'))
add('slash commands', 'slash-commands', 'notes', notes('/') + menu(52, 142, 210, item('check', 'Checklist', { style: `background:${TINT}` }) + item('photo', 'Photo') + item('cal', 'Date')))

// Messages
const toastBox = (inner, style = '') => `<div class="a r" style="left:120px;right:120px;bottom:24px;height:50px;border-radius:25px;background:#18211f;color:#fff;font-size:18px;justify-content:center;gap:10px;box-shadow:0 8px 24px rgba(10,25,20,.35);${style}">${inner}</div>`
add('toast, toast message', 'toast', 'home', over(toastBox(icon('check', 24, '#7fd8c8', 3) + 'Trip saved')))
const snack = (t, a) => toastBox(`<span style="flex:1">${t}</span><b style="color:#7fd8c8">${a}</b>`, 'left:70px;right:70px;border-radius:10px;padding:0 20px')
add('snackbar', 'snackbar', 'home', over(snack('Trip saved', 'View')))
add('undo toast', 'undo-toast', 'list', list({ items: trips.slice(1, 5), extra: snack('Lisbon deleted', 'Undo') }))
const strip = (bg, fg, ic, t, right = '', y = 0) => `<div class="a r" style="left:0;right:0;top:${y}px;height:52px;background:${bg};color:${fg};padding:0 20px;gap:12px;font-size:18px;font-weight:600">${icon(ic, 24, fg)}<span style="flex:1">${t}</span>${right}</div>`
const pushed = (s, dy = 52) => app(`<div class="a" style="left:0;top:${dy}px;width:480px;height:320px">${home()}</div>${s}`)
add('banner', 'banner', 'home', pushed(strip('#f6c453', '#3b2a02', 'warn', 'Your passport ends soon', icon('x', 22, '#3b2a02'))))
add('offline banner', 'offline-banner', 'home', pushed(strip('#39423f', '#fff', 'wifi', 'You’re offline', '') + `<svg class="a" style="left:20px;top:14px" width="24" height="24" stroke="#fff" stroke-width="2.500" stroke-linecap="round"><path d="M3 3l18 18"/></svg>`))
const note = `<div class="a r" style="left:60px;right:60px;top:12px;height:76px;border-radius:20px;background:#fff;padding:0 16px;gap:14px;box-shadow:0 12px 34px rgba(10,25,20,.36)"><div class="m" style="width:46px;height:46px;border-radius:12px;background:${TEAL}">${icon('plane', 28, '#fff')}</div><div style="flex:1"><b style="font-size:18px">Boarding now</b><div style="font-size:16px;color:${MUTED}">Lisbon, gate 14</div></div><span class="s">now</span></div>`
add('in-app notification', 'in-app-notification', 'home', over(note))
const locked = extra => app(pic('oslo', 'position:absolute;inset:0') + `<div class="a" style="left:0;right:0;top:26px;text-align:center;color:#fff;font-size:76px;font-weight:600;letter-spacing:-2px;line-height:1">9:41</div>${extra}`)
shot('lock-screen', locked(''))
add('push notification', 'push-notification', 'lock-screen', locked(`<div class="a" style="left:0;right:0;top:122px">${note}</div>`))
shot('book', detail(btn('Book')))
add('inline alert', 'inline-alert', 'book', detail(btn('Book'), { body: 'Five days of tiles, trams and sea air.</div><div class="r" style="background:#fbe3df;color:#8c2216;border-radius:12px;padding:10px 12px;gap:10px;font-size:16px;font-weight:600">' + icon('warn', 24, '#8c2216') + 'Only 2 rooms left' }))
add('callout box', 'callout-box', 'book', detail(btn('Book'), { body: `Five days of tiles, trams and sea air.</div><div style="background:${TINT};border-left:5px solid ${TEAL};border-radius:4px 12px 12px 4px;padding:10px 14px;font-size:16px;line-height:1.35"><b>Tip</b><br>Ride tram 28 before 9 am.` }))
add('cookie banner', 'cookie-banner', 'website', site(`<div class="a r" style="left:14px;right:14px;bottom:14px;height:96px;background:#fff;border-radius:16px;box-shadow:0 8px 30px rgba(10,25,20,.35);padding:0 20px;gap:10px"><div style="flex:1;font-size:17px"><b>We use cookies</b><br><span style="color:${MUTED}">To count visits.</span></div>${btn('Reject', 'line')}${btn('Accept')}</div>`))
add('picture in picture', 'picture-in-picture', 'home', over(`<div class="a" style="right:18px;bottom:18px;width:186px;height:112px;border-radius:14px;overflow:hidden;box-shadow:0 10px 30px rgba(0,0,0,.45);border:3px solid #fff">${pic('bali', 'width:100%;height:100%')}<div class="a dot m" style="left:69px;top:32px;width:42px;height:42px;background:rgba(0,0,0,.55)"><svg width="20" height="20" viewBox="0 0 20 20" fill="#fff"><path d="M3 2h5v16H3zM12 2h5v16h-5z"/></svg></div></div>`))
add('z-index', 'z-index', 'z-index-wrong', over(scrim + save + toastBox('Trip saved', 'bottom:44px')))
shot('z-index-wrong', over(toastBox('Trip saved', 'bottom:44px') + scrim + save))
