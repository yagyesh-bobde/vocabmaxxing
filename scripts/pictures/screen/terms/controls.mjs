// Buttons, text fields, and things you tap, drag or pick.
import { INK, LINE, MUTED, RED, TEAL, TINT, add, app, cursor, detail, finger, home, icon, list, panel, pic, shot, star, term, trips } from '../app.mjs'

const btn = (t, k = 'fill', s = '') => `<div class="btn ${k}" style="${s}">${t}</div>`
const big = 'height:52px;font-size:19px;padding:0 26px;'
const two = (a, b = btn('Save', 'line', big)) => detail(a + b)
const cur = `<span style="width:2px;height:24px;background:${TEAL};margin-left:-8px"></span>`

// Buttons
shot('buttons-equal', two(btn('Book', 'line', big)))
add('primary button', 'primary-button', 'buttons-equal', two(btn('Book', 'fill', big)))
shot('button-one', detail(btn('Book', 'fill', big)))
term('secondary button', 'primary-button', 'button-one')
const kinds = [['filled button', 'fill', 'line'], ['ghost button', 'line', 'fill'], ['tonal button', 'tone', 'fill'], ['text button', '', 'fill']]
for (const [name, kind] of kinds) shot(name.replace(' ', '-'), detail(btn('Book this trip', kind, big + (kind ? '' : `color:${TEAL};padding:0 4px;`))))
term('filled button', 'filled-button', 'text-button')
term('ghost button', 'ghost-button', 'filled-button')
term('tonal button', 'tonal-button', 'filled-button')
term('text button, tertiary button', 'text-button', 'filled-button')
const one = (inner, s = '') => detail(btn(inner, 'fill', big + s))
add('pill button', 'pill-button', 'filled-button', one('Book this trip', 'border-radius:26px'))
add('disabled state', 'disabled-state', 'filled-button', one('Book this trip', 'background:#d5dad5;color:#8b9591'))
const spin = (size, c = '#fff', w = 3, track = 'rgba(255,255,255,.35)') => `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke-width="${w}" stroke-linecap="round"><circle cx="12" cy="12" r="9.500" stroke="${track}"/><path d="M12 2.500a9.500 9.500 0 019.500 9.500" stroke="${c}"/></svg>`
add('loading button', 'loading-button', 'filled-button', one(`<span style="opacity:0">Book this trip</span><span class="a" style="left:calc(50% - 15px)">${spin(30)}</span>`, 'position:relative'))
shot('button-save', detail(btn(icon('heart', 28, '#fff') + 'Save', 'fill', 'height:56px;font-size:19px;padding:0 24px 0 14px;border-radius:16px')))
add('icon button', 'icon-button', 'button-save', detail(`<div class="m" style="width:56px;height:56px;border-radius:16px;background:${TEAL}">${icon('heart', 30, '#fff')}</div>`))
add('hover state', 'hover-state', 'button-pointer', detail(btn('Book this trip', 'fill', big + 'background:#0f9484;box-shadow:0 6px 18px rgba(11,110,98,.45)'), { extra: cursor(340, 188) }))
shot('button-pointer', detail(btn('Book this trip', 'fill', big), { extra: cursor(340, 188) }))
add('press state', 'press-state', 'filled-button', detail(btn('Book this trip', 'fill', big + 'background:#074a42;transform:scale(.94);box-shadow:inset 0 3px 8px rgba(0,0,0,.4)'), { extra: finger(374, 206) }))
add('focus ring, outline, :focus-visible', 'focus-ring', 'filled-button', one('Book this trip', 'outline:4px solid #2b7de9;outline-offset:4px'))
shot('buttons-loose', detail(['Day', 'Week', 'Month'].map(t => btn(t, 'line', 'padding:0 12px;background:#fff')).join('')))
add('button group', 'button-group', 'buttons-loose', detail(`<div class="r" style="border:1.5px solid #aab5b0;border-radius:12px;overflow:hidden;background:#fff">${['Day', 'Week', 'Month'].map((t, i) => `<div class="m" style="height:46px;padding:0 14px;font-size:17px;font-weight:600;${i ? 'border-left:1.5px solid #aab5b0' : ''}">${t}</div>`).join('')}</div>`))
add('split button', 'split-button', 'button-one', detail(`<div class="r">${btn('Book', 'fill', big + 'border-radius:12px 0 0 12px')}<div class="m" style="width:52px;height:52px;background:${TEAL};border-radius:0 12px 12px 0;margin-left:2px">${icon('down', 24, '#fff', 2.500)}</div></div>`))
const saved = on => detail(`<div class="btn" style="${big}${on ? `background:${TINT};color:#084f47;border:2px solid ${TEAL}` : 'border:2px solid #aab5b0;background:#fff'}">${icon('heart', 26, on ? TEAL : INK, 2, on ? TEAL : 'none')}${on ? 'Saved' : 'Save'}</div>`)
shot('toggle-button-off', saved(false))
add('toggle button', 'toggle-button', 'toggle-button-off', saved(true))
shot('delete-plain', detail(btn('Delete trip', 'line', big)))
add('destructive button', 'destructive-button', 'delete-plain', detail(btn('Delete trip', 'red', big)))
shot('text-plain', detail('<span style="font-size:19px">See all the photos</span>'))
add('hyperlink', 'hyperlink', 'text-plain', detail('<span style="font-size:19px;color:#1463cc;text-decoration:underline;text-underline-offset:4px;text-decoration-thickness:2px">See all the photos</span>'))
shot('menu-command', detail(btn('Search', 'line', big + 'background:#fff')))
add('keyboard shortcut hint', 'keyboard-shortcut-hint', 'menu-command', detail(btn(`Search <span class="m" style="height:32px;padding:0 9px;border-radius:7px;background:#e6eae4;font-size:17px;color:${MUTED};border-bottom:3px solid #c3cbc5">⌘ K</span>`, 'line', big + 'background:#fff;padding:0 14px 0 22px')))
const fab = (inner, s) => home({ extra: `<div class="a m" style="right:22px;bottom:20px;height:64px;min-width:64px;border-radius:20px;background:${TEAL};color:#fff;font-size:19px;font-weight:600;gap:10px;box-shadow:0 8px 22px rgba(10,25,20,.42);${s ?? ''}">${inner}</div>` })
add('floating action button', 'floating-action-button', 'home', fab(icon('plus', 32, '#fff', 2.500)))
add('extended FAB', 'extended-fab', 'floating-action-button', fab(icon('plus', 30, '#fff', 2.500) + 'New trip', 'padding:0 24px 0 18px'))
add('speed dial', 'speed-dial', 'floating-action-button', fab(icon('x', 32, '#fff', 2.500)).replace(/<\/div>$/, [['photo', 'Photo'], ['edit', 'Note'], ['plane', 'Flight']].map(([ic, t], i) => `<div class="a r" style="right:29px;bottom:${98 + i * 60}px;gap:12px"><div class="m" style="background:#18211f;color:#fff;border-radius:8px;height:34px;padding:0 12px;font-size:16px">${t}</div><div class="dot m" style="width:50px;height:50px;background:#fff;box-shadow:0 5px 16px rgba(10,25,20,.4)">${icon(ic, 25, TEAL)}</div></div>`).join('') + '</div>'))
const foot = `<div class="a m" style="left:0;right:0;bottom:0;height:76px;background:#fff;border-top:1px solid ${LINE};padding:0 20px">${btn('Book all', 'fill', 'width:100%;height:52px;font-size:19px')}</div>`
add('sticky footer button, footer actions', 'sticky-footer-button', 'list', list({ extra: foot }))
add('back to top button', 'back-to-top-button', 'list', list({ extra: `<div class="a m dot" style="right:30px;bottom:18px;width:58px;height:58px;background:#18211f;box-shadow:0 8px 22px rgba(10,25,20,.4)">${icon('up', 30, '#fff', 2.600)}</div>` }))
shot('list-three', list({ items: trips.slice(0, 3) }))
add('load more button', 'load-more-button', 'list-three', list({ items: trips.slice(0, 3), extra: `<div class="a m" style="left:0;right:0;top:256px">${btn('Load more', 'line', 'background:#fff;height:48px;padding:0 30px')}</div>` }))

// Text fields
const label = (t, s = '') => `<div style="font-size:18px;font-weight:600;${s}">${t}</div>`
const field = (inner, s = '') => `<div class="field" style="height:58px;font-size:20px;${s}">${inner}</div>`
const on = `border:2.500px solid ${TEAL};`
const grey = t => `<span style="color:#7b8783">${t}</span>`
const form = (inner, title = 'Your details') => panel(title, inner)
shot('field-none', form(label('Name') + '<div style="font-size:20px">Ana Reis</div>'))
shot('field-empty', form(label('Name') + field('')))
add('text field, input type', 'text-field', 'field-none', form(label('Name') + field('Ana Reis')))
add('placeholder text', 'placeholder-text', 'field-empty', form(label('Name') + field(grey('Like Ana Reis'))))
shot('field-no-label', form('<div style="height:24px"></div>' + field('Ana Reis')))
term('form label, label element', 'text-field', 'field-no-label')
shot('field-inside', form('<div style="height:24px"></div>' + field(grey('Name'))))
add('floating label', 'floating-label', 'field-inside', form('<div style="height:24px"></div>' + `<div style="position:relative">${field('Ana Reis', on)}<span style="position:absolute;left:12px;top:-13px;background:#fff;padding:0 6px;font-size:17px;font-weight:600;color:${TEAL}">Name</span></div>`))
add('helper text', 'helper-text', 'text-field', form(label('Name') + field('Ana Reis') + `<div style="color:${MUTED};font-size:17px;margin-top:-6px">As it is in your passport</div>`))
add('required field marker', 'required-field-marker', 'text-field', form(label(`Name <span style="color:${RED};font-size:26px;line-height:0;vertical-align:-3px">*</span>`) + field('Ana Reis')))
add('character counter', 'character-counter', 'text-field', form(label('Name') + field('Ana Reis') + `<div style="color:${MUTED};font-size:19px;text-align:right;margin-top:-8px">8 / 20</div>`))
add('clear button', 'clear-button', 'text-field', form(label('Name') + field(`<span style="flex:1">Ana Reis</span><div class="dot m" style="width:30px;height:30px;background:#7b8783">${icon('x', 20, '#fff', 3)}</div>`)))
shot('email-wrong', form(label('Email') + field('ana.reis')))
add('form validation', 'form-validation', 'email-wrong', form(label('Email') + field(`<span style="flex:1">ana.reis</span>${icon('warn', 26, RED)}`, `border:2.500px solid ${RED};background:#fdf2f0`) + `<div style="color:${RED};font-size:17px;font-weight:600;margin-top:-6px">Add the part after @</div>`))
shot('phone-raw', form(label('Card number') + field('4242424242424242')))
add('input mask', 'input-mask', 'phone-raw', form(label('Card number') + field('4242 4242 4242 4242')))
shot('price-raw', form(label('Budget per day') + field('90')))
add('input prefix and suffix', 'input-prefix-and-suffix', 'price-raw', form(label('Budget per day') + field(`<span class="m" style="align-self:stretch;width:50px;background:#e6eae4;border-right:1.500px solid #aab5b0;font-weight:600">$</span><span style="flex:1;padding-left:4px">90</span><span class="m" style="align-self:stretch;padding:0 14px;background:#e6eae4;border-left:1.500px solid #aab5b0">a day</span>`, 'padding:0;overflow:hidden')))
const secret = (v, eye) => form(label('Password') + field(`<span style="flex:1">${v}</span>${eye}`))
const hidden = '<span style="font-size:30px;letter-spacing:3px">••••••••</span>'
const eyeOff = `<div style="position:relative">${icon('eye', 30, MUTED)}<svg style="position:absolute;inset:0" width="30" height="30" viewBox="0 0 24 24" stroke="${MUTED}" stroke-width="2" stroke-linecap="round"><path d="M4 4l16 16"/></svg></div>`
shot('password-hidden', secret(hidden, eyeOff))
add('password reveal toggle', 'password-reveal-toggle', 'password-hidden', secret('sea-salt', icon('eye', 30, TEAL, 2.300)))
shot('code-plain', form(label('Type the code we sent') + field('4 8 1', 'letter-spacing:1px'), 'Check your phone'))
add('OTP input, segmented code entry', 'otp-input', 'code-plain', form(label('Type the code we sent') + `<div class="r" style="gap:12px">${['4', '8', '1', '', '', ''].map((d, i) => `<div class="m" style="width:43px;height:58px;border-radius:12px;font-size:28px;font-weight:600;border:${i === 3 ? `2.500px solid ${TEAL}` : '1.500px solid #aab5b0'}">${d}</div>`).join('')}</div>`, 'Check your phone'))
const search = (text, extra = '') => panel('Where to?', field(icon('search', 26, MUTED) + text, on), { extra })
shot('field-typing', search(`<span>Lis</span>${cur}`))
const drop = (rows, top = 180) => `<div class="pop" style="left:80px;right:80px;top:${top}px;padding:6px;border-radius:14px">${rows.map((t, i) => `<div class="r" style="height:44px;padding:0 14px;border-radius:9px;font-size:19px;${i ? '' : `background:${TINT}`}">${t}</div>`).join('')}</div>`
add('autocomplete, search suggestions, typeahead', 'autocomplete', 'field-typing', search(`<span>Lis</span>${cur}`, drop(['<b>Lis</b>bon', '<b>Lis</b>burn', '<b>Lis</b>se'])))
add('inline suggestion', 'inline-suggestion', 'field-typing', search(`<span>Lis</span><span style="width:2px;height:24px;background:${TEAL};margin:0 -9px 0 -8px"></span><span style="color:#a2aca8">bon, Portugal</span>`))
shot('tags-text', form(label('Things you like') + field('beach, food, art'), 'Your trip'))
const chip = (t, x = true, s = '') => `<span class="r" style="height:40px;border-radius:20px;background:${TINT};color:#084f47;font-size:18px;font-weight:600;padding:0 ${x ? 10 : 16}px 0 16px;gap:6px;${s}">${t}${x ? icon('x', 18, '#084f47', 2.500) : ''}</span>`
add('tag input', 'tag-input', 'tags-text', form(label('Things you like') + field(['Beach', 'Food', 'Art'].map(t => chip(t)).join(''), 'padding:0 8px'), 'Your trip'))
shot('text-area-one-line', form(label('Notes for the host') + field('We land late, so')))
add('text area', 'text-area', 'text-area-one-line', form(label('Notes for the host') + `<div class="field" style="height:104px;align-items:flex-start;padding:12px 14px;font-size:19px;line-height:1.4;position:relative">We land late, so please leave the key with the cafe.<svg style="position:absolute;right:5px;bottom:5px" width="16" height="16" stroke="#7b8783" stroke-width="2" stroke-linecap="round"><path d="M14 3L3 14M14 9l-5 5"/></svg></div>`))
shot('upload-button', panel('Add your photos', btn('Choose a file', 'line', 'align-self:flex-start;height:52px')))
add('file upload dropzone', 'file-upload-dropzone', 'upload-button', panel('Add your photos', `<div class="c m" style="height:126px;border:3px dashed ${TEAL};border-radius:16px;background:${TINT};gap:6px;font-size:19px;font-weight:600;color:#084f47">${icon('upload', 36, '#084f47')}Drop photos here</div>`))
shot('sign-empty', panel('Sign here', `<div style="height:126px;border:1.500px solid #aab5b0;border-radius:14px"></div>`))
add('signature pad', 'signature-pad', 'sign-empty', panel('Sign here', `<div style="height:126px;border:1.500px solid #aab5b0;border-radius:14px;position:relative"><svg width="316" height="122" viewBox="0 0 316 122" fill="none" stroke="#1b3a8a" stroke-width="4" stroke-linecap="round" stroke-linejoin="round"><path d="M40 92C62 60 76 22 84 24s2 50 4 66c-6-14-20-20-36-16M108 88c0-18 12-26 16-12s2 18 8 6 10-20 18-10-2 22 8 20 14-26 24-20-12 22 2 24 20-44 30-56-10 48-2 54 20-22 32-18 24 6 36-4"/></svg><div style="position:absolute;left:24px;right:24px;bottom:18px;border-top:1.500px solid ${LINE}"></div></div>`))
const pad = `<div class="a" style="left:0;right:0;bottom:0;height:184px;background:#cfd5d1;display:grid;grid-template-columns:repeat(3,1fr);gap:6px;padding:8px 60px">${['1', '2', '3', '4', '5', '6', '7', '8', '9', '', '0', '⌫'].map(n => `<div class="m" style="${n && n !== '⌫' ? 'background:#fff;box-shadow:0 1px 0 #8c9691;' : ''}border-radius:8px;font-size:24px">${n}</div>`).join('')}</div>`
const qty = x => app(`<div class="a c" style="left:60px;right:60px;top:20px;gap:10px">${label('Phone number', 'font-size:22px')}${field('555 01' + cur, on)}</div>${x}`)
shot('phone-field', qty(''))
add('numeric keyboard, inputmode', 'numeric-keyboard', 'phone-field', qty(pad))

// Choices
const opts = (names, mark) => panel('Seat', '').replace('Seat', '§').replace('gap:18px', 'gap:6px').replace('</div></div>', `</div>${names.map((t, i) => `<div class="r" style="height:52px;gap:16px;font-size:21px">${mark(i)}<span style="flex:1">${t}</span></div>`).join('')}</div>`)
const extras = m => opts(['Window seat', 'Extra bag', 'Hot meal'], m).replace('§', 'Add to your flight')
const seats = m => opts(['Economy', 'Premium', 'Business'], m).replace('§', 'Pick one seat type')
const check = s => `<div class="m" style="width:32px;height:32px;border-radius:9px;${s ? `background:${TEAL}` : 'border:2.500px solid #8b9793'}">${s ? icon(s === 2 ? 'minus' : 'check', 25, '#fff', 3.200) : ''}</div>`
const radio = s => `<div class="m dot" style="width:32px;height:32px;border:${s ? `3px solid ${TEAL}` : '2.500px solid #8b9793'}">${s ? `<div class="dot" style="width:16px;height:16px;background:${TEAL}"></div>` : ''}</div>`
shot('extras-text', extras(() => ''))
shot('seats-text', seats(() => ''))
add('checkbox', 'checkbox', 'extras-text', extras(i => check(i < 2 ? 1 : 0)))
add('radio button', 'radio-button', 'seats-text', seats(i => radio(i === 1)))
const nest = first => opts(['All extras', 'Extra bag', 'Hot meal'], i => `<div style="width:${i ? 28 : 0}px;margin-right:-16px"></div>` + check(i === 0 ? first : i === 1 ? 1 : 0)).replace('§', 'Add to your flight')
shot('checkbox-parent-off', nest(0))
add('indeterminate checkbox', 'indeterminate-checkbox', 'checkbox-parent-off', nest(2))
const allNone = v => opts(['Select all', 'Extra bag', 'Hot meal'], () => check(v)).replace('§', 'Add to your flight')
shot('select-none', allNone(0)); add('select all', 'select-all', 'select-none', allNone(1))
const sw = s => `<div style="width:62px;height:36px;border-radius:18px;background:${s ? TEAL : '#b5beb9'};position:relative;order:2"><div class="dot" style="position:absolute;top:3px;${s ? 'right' : 'left'}:3px;width:30px;height:30px;background:#fff;box-shadow:0 1px 4px rgba(0,0,0,.35)"></div></div>`
add('toggle switch', 'toggle-switch', 'extras-text', extras(i => sw(i < 2)))
const choice = sel => panel('Pick a room', `<div class="r" style="gap:14px">${[['Sea view', '$140', 'bali'], ['City view', '$90', 'lisbon']].map(([t, p, im], i) => `<div style="flex:1;border-radius:14px;overflow:hidden;position:relative;${sel && !i ? `box-shadow:0 0 0 4px ${TEAL};background:${TINT}` : `box-shadow:0 0 0 1.500px #aab5b0`}">${pic(im, 'height:74px')}<div style="padding:8px 12px;font-size:18px;font-weight:600">${t}<div style="font-weight:400;color:${MUTED}">${p}</div></div>${sel ? `<div class="a" style="right:8px;top:8px;background:#fff;border-radius:50%">${radio(!i)}</div>` : ''}</div>`).join('')}</div>`)
shot('choice-plain', choice(false))
add('choice card, selected state', 'choice-card', 'choice-plain', choice(true))

const money = body => panel('Budget', body)
const track = (a, b, knobs, ex = '') => `<div style="height:60px;position:relative;margin:0 14px"><div style="position:absolute;left:0;right:0;top:26px;height:8px;border-radius:4px;background:#ccd4cf"></div><div style="position:absolute;left:${a}%;width:${b - a}%;top:26px;height:8px;border-radius:4px;background:${TEAL}"></div>${ex}${knobs.map(k => `<div class="dot" style="position:absolute;left:calc(${k}% - 17px);top:13px;width:34px;height:34px;background:#fff;border:3px solid ${TEAL};box-shadow:0 3px 9px rgba(10,25,20,.3)"></div>`).join('')}</div>`
const price = t => `<div style="font-size:34px;font-weight:700">${t}</div>`
shot('budget-text', money(price('$600')))
add('slider, range input', 'slider', 'budget-text', money(price('$600') + track(0, 60, [60])))
add('range slider', 'range-slider', 'slider', money(price('$250 to $600') + track(25, 60, [25, 60])))
const guests = b => panel('Guests', b)
shot('guests-text', guests('<div style="font-size:44px;font-weight:700;line-height:60px">2</div>'))
const step = ic => `<div class="m" style="width:60px;height:60px;border-radius:16px;background:${TINT}">${icon(ic, 32, '#084f47', 2.800)}</div>`
add('stepper control, quantity selector', 'stepper-control', 'guests-text', guests(`<div class="r" style="gap:30px"><div style="font-size:44px;font-weight:700;order:0;min-width:26px">2</div>${step('minus')}<div style="margin-left:-16px">${step('plus')}</div></div>`))
const seg = (sel, items = ['Beach', 'City', 'Snow']) => `<div class="r" style="height:58px;border-radius:15px;background:#e0e5de;padding:5px">${items.map((t, i) => `<div class="m" style="flex:1;height:48px;border-radius:11px;font-size:19px;font-weight:600;${i === sel ? 'background:#fff;box-shadow:0 2px 7px rgba(10,25,20,.22)' : `color:${MUTED}`}">${t}</div>`).join('')}</div>`
shot('kind-text', panel('Kind of trip', `<div class="r" style="height:58px;font-size:20px;gap:44px;font-weight:600"><span>Beach</span><span>City</span><span>Snow</span></div>`))
add('segmented control, segmented button', 'segmented-control', 'kind-text', panel('Kind of trip', seg(1)))
add('filter chips', 'filter-chips', 'kind-text', panel('Kind of trip', `<div class="r" style="height:58px;gap:12px">${chip('Beach', false, 'height:46px;border-radius:23px;font-size:19px;background:' + TEAL + ';color:#fff')}${['City', 'Snow'].map(t => chip(t, false, 'height:46px;border-radius:23px;font-size:19px;background:#fff;color:' + INK + ';border:1.500px solid #aab5b0')).join('')}</div>`))
const sel = (open, multi) => panel('Kind of trip', field(`<span style="flex:1">${multi ? 'Beach, City' : 'City'}</span>${icon('down', 26)}`, open ? on : ''), { extra: open ? `<div class="pop" style="left:80px;right:80px;top:180px;padding:6px;border-radius:14px">${['Beach', 'City', 'Snow'].map((t, i) => `<div class="r" style="height:44px;padding:0 14px;border-radius:9px;font-size:19px;gap:14px;${!multi && i === 1 ? `background:${TINT}` : ''}">${multi ? check(i < 2 ? 1 : 0).replaceAll('32px', '26px') : ''}<span style="flex:1">${t}</span>${!multi && i === 1 ? icon('check', 24, TEAL, 3) : ''}</div>`).join('')}</div>` : '' })
shot('kind-field', panel('Kind of trip', field('City')))
add('select box', 'select-box', 'kind-field', sel(true, false))
add('multi-select', 'multi-select', 'select-box', sel(true, true))
const stars = n => panel('How was Lisbon?', n === null ? '<div style="font-size:22px">Four out of five</div>' : `<div class="r" style="gap:10px">${[0, 1, 2, 3, 4].map(i => star(54, i < n ? '#f0a51c' : '#fff', i < n ? '#f0a51c' : '#8b9793')).join('')}</div>`)
shot('rating-text', stars(null)); add('star rating', 'star-rating', 'rating-text', stars(4))
const like = on => home({ cards: trips.slice(0, 3).map(([p, n, d]) => `<div class="card" style="width:138px;height:172px;position:relative">${pic(p, 'height:114px')}<div style="padding:8px 12px"><div class="t">${n}</div><div class="s">${d}</div></div>${on ? `<div class="a dot m" style="right:8px;top:8px;width:40px;height:40px;background:#fff">${icon('heart', 26, p === 'kyoto' ? RED : INK, 2, p === 'kyoto' ? RED : 'none')}</div>` : ''}</div>`).join('') })
add('like button', 'like-button', 'home', like(true))

// Pickers
const dates = body => app(`<div class="a c" style="left:30px;top:34px;gap:12px;width:150px">${label('Leave on', 'font-size:22px')}${field('12 May', body ? on : '')}</div>${body}`)
shot('date-field', dates(''))
const cal = (from, to) => `<div class="pop" style="left:200px;top:20px;width:262px;height:282px;padding:14px 12px"><div class="r" style="justify-content:space-between;padding:0 6px 8px">${icon('back', 20)}<b style="font-size:19px">May</b>${icon('next', 20)}</div><div style="display:grid;grid-template-columns:repeat(7,1fr);font-size:16px;text-align:center">${Array.from({ length: 35 }, (_, i) => { const d = i - 3; const end = d === from || d === to; const mid = d > from && d < to; return `<div class="m" style="height:44px;position:relative">${to && (mid || end) ? `<div style="position:absolute;top:5px;bottom:5px;left:${d === from ? '50%' : 0};right:${d === to ? '50%' : 0};background:${TINT}"></div>` : ''}<div class="m dot" style="width:34px;height:34px;position:relative;${end ? `background:${TEAL};color:#fff;font-weight:700` : ''}">${d > 0 && d < 32 ? d : ''}</div></div>` }).join('')}</div></div>`
add('date picker', 'date-picker', 'date-field', dates(cal(12)))
add('date range picker', 'date-range-picker', 'date-picker', dates(cal(12, 21)))
const timeUi = body => app(`<div class="a c" style="left:30px;top:34px;gap:12px;width:150px">${label('Wake me at', 'font-size:22px')}${field('7:00', body ? on : '')}</div>${body}`)
shot('time-field', timeUi(''))
const clock = `<div class="pop m" style="left:206px;top:26px;width:250px;height:268px"><svg width="222" height="222" viewBox="-111 -111 222 222" font-size="20" text-anchor="middle" font-family="system-ui"><circle r="108" fill="#e6eae4"/><path d="M0 0L${(82 * Math.sin(7.5 * Math.PI / 6)).toFixed(1)} ${(-82 * Math.cos(7.5 * Math.PI / 6)).toFixed(1)}" stroke="none"/><path d="M0 0L-41 71" stroke="${TEAL}" stroke-width="4"/><circle r="6" fill="${TEAL}"/><circle cx="-42" cy="73" r="21" fill="${TEAL}"/>${Array.from({ length: 12 }, (_, i) => { const a = (i + 1) * Math.PI / 6; return `<text x="${(84 * Math.sin(a)).toFixed(1)}" y="${(7 - 84 * Math.cos(a)).toFixed(1)}" fill="${i === 6 ? '#fff' : INK}" font-weight="${i === 6 ? 700 : 400}">${i + 1}</text>` }).join('')}</svg></div>`
add('time picker', 'time-picker', 'time-field', timeUi(clock))
const wheel = (vals, w) => `<div class="c" style="width:${w}px;align-items:center">${vals.map((v, i) => `<div class="m" style="height:46px;font-size:${[20, 24, 30, 24, 20][i]}px;opacity:${[.25, .5, 1, .5, .25][i]};font-weight:${i === 2 ? 600 : 400};transform:scaleY(${[.7, .88, 1, .88, .7][i]})">${v}</div>`).join('')}</div>`
add('wheel picker', 'wheel-picker', 'time-field', timeUi(`<div class="pop r" style="left:206px;top:34px;width:250px;height:252px;justify-content:center;gap:16px"><div style="position:absolute;left:12px;right:12px;top:103px;height:46px;border-radius:12px;background:#e6eae4"></div><div class="r" style="position:relative;gap:10px">${wheel(['5', '6', '7', '8', '9'], 60)}${wheel(['40', '50', '00', '10', '20'], 60)}</div></div>`))
const colours = ['#cf3f2e', '#e08a2c', '#f0c230', '#3f9a5b', '#0b6e62', '#2b76c9', '#7a55c7', '#d45c94']
shot('colour-text', panel('Trip colour', '<div style="font-size:22px">Blue</div>'))
add('swatch picker', 'swatch-picker', 'colour-text', panel('Trip colour', `<div style="display:grid;grid-template-columns:repeat(4,56px);gap:14px 24px">${colours.map((c, i) => `<div class="m" style="width:56px;height:56px;border-radius:14px;background:${c};${i === 5 ? 'box-shadow:0 0 0 4px #fff,0 0 0 8px #2b76c9' : ''}">${i === 5 ? icon('check', 32, '#fff', 3.500) : ''}</div>`).join('')}</div>`))
add('colour picker', 'colour-picker', 'colour-text', panel('Trip colour', `<div class="r" style="gap:18px;height:140px"><div style="width:250px;height:140px;border-radius:12px;position:relative;background:linear-gradient(0deg,#000,transparent),linear-gradient(90deg,#fff,#0a6cff)"><div class="dot" style="position:absolute;left:180px;top:28px;width:30px;height:30px;border:4px solid #fff;box-shadow:0 1px 6px rgba(0,0,0,.5)"></div></div><div style="width:34px;height:140px;border-radius:12px;position:relative;background:linear-gradient(#f00,#ff0,#0f0,#0ff,#00f,#f0f,#f00)"><div style="position:absolute;left:-5px;right:-5px;top:80px;height:14px;border-radius:7px;border:4px solid #fff;box-shadow:0 1px 6px rgba(0,0,0,.6)"></div></div></div>`))
shot('volume-text', panel('Volume', '<div style="font-size:34px;font-weight:700;margin-top:6px">75</div>'))
add('dial control', 'dial-control', 'volume-text', panel('Volume', `<div class="r" style="gap:46px;align-items:flex-start"><div style="font-size:34px;font-weight:700;margin-top:6px">75</div><svg width="160" height="150" viewBox="-80 -80 160 150"><g fill="none" stroke-width="9" stroke-linecap="round"><path d="M-48 48A68 68 0 1148 48" stroke="#ccd4cf"/><path d="M-48 48A68 68 0 1163 -26" stroke="${TEAL}"/></g><circle r="50" fill="#fff" stroke="#c3cbc5" stroke-width="2"/><circle r="50" fill="none"/><path d="M20 -8L41 -17" stroke="${TEAL}" stroke-width="8" stroke-linecap="round"/></svg></div>`))
