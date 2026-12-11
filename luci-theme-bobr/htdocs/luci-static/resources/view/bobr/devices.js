'use strict';
'require view';
'require uci';
'require ui';
'require rpc';
'require poll';
'require fs';
'require bobr.common as bk';
'require bobr.oui as oui';

/* «Список устройств» в духе Keenetic: кто подключён, как и с каким адресом.
 * Устройству можно дать понятное имя и закрепить за ним постоянный IP. */

const callHints    = rpc.declare({ object: 'luci-rpc', method: 'getHostHints', expect: { '': {} } });
const callLeases   = rpc.declare({ object: 'luci-rpc', method: 'getDHCPLeases', expect: { '': {} } });
const callWireless = rpc.declare({ object: 'luci-rpc', method: 'getWirelessDevices', expect: { '': {} } });
const callAssoc    = rpc.declare({ object: 'iwinfo', method: 'assoclist', params: [ 'device' ], expect: { results: [] } });

const CSS = `
.bd2 { display: grid; gap: 10px; }
.bd2-item { display: flex; align-items: center; gap: 14px; padding: 14px 16px; border: 1px solid var(--l); border-radius: 14px; background: var(--c); }
.bd2-ico { width: 42px; height: 42px; flex: 0 0 42px; border-radius: 12px; background: var(--chip); color: var(--m); display: flex; align-items: center; justify-content: center; }
.bd2-item.on .bd2-ico { background: var(--as); color: var(--a); }
.bd2-main { flex: 1; min-width: 0; }
.bd2-name { font-weight: 600; font-size: 15px; display: flex; align-items: center; gap: 8px; }
.bd2-meta { color: var(--m); font-size: 12.5px; margin-top: 2px; word-break: break-all; }
.bd2-pin { font-size: 11px; font-weight: 650; color: var(--ok); background: color-mix(in srgb, var(--ok) 12%, transparent); padding: 2px 8px; border-radius: 999px; white-space: nowrap; }
.bd2-pin.warn { color: var(--warn); background: color-mix(in srgb, var(--warn) 14%, transparent); }
.bd2-item.blocked .bd2-ico { color: var(--warn); background: color-mix(in srgb, var(--warn) 14%, transparent); }
.dc-head { display: flex; align-items: center; gap: 14px; margin: 0 0 14px; }
.dc-head .bd2-ico { background: var(--as); color: var(--a); }
.dc-head b { display: block; font-size: 18px; } .dc-head span { color: var(--m); font-size: 13px; }
.dc-sec { border-top: 1px solid var(--ls); padding: 14px 0; }
.dc-sec h4 { margin: 0 0 8px; font-size: 15px; font-weight: 650; display: flex; align-items: center; justify-content: space-between; gap: 12px; }
.dc-sec p { margin: 0 0 10px; color: var(--m); font-size: 13px; }
.dc-btns { display: flex; flex-wrap: wrap; gap: 8px; }
.dc-days { display: grid; grid-template-columns: repeat(7, 1fr); gap: 6px; margin: 4px 0 12px; }
.dc-days button { min-height: 34px !important; padding: 0 !important; border-radius: 9px !important; border: 1px solid var(--l) !important; background: var(--c) !important; color: var(--m) !important; box-shadow: none !important; font-weight: 550; cursor: pointer; }
.dc-days button.on { background: var(--as) !important; border-color: var(--a) !important; color: var(--a) !important; }
.dc-times { display: grid; grid-template-columns: 1fr 1fr; gap: 10px; }
.dc-times input { width: 100%; }
.dc-bars { display: flex; align-items: flex-end; gap: 6px; height: 72px; margin-top: 8px; }
.dc-bars div { flex: 1; display: flex; flex-direction: column; align-items: center; justify-content: flex-end; height: 100%; gap: 4px; font-size: 11.5px; color: var(--m); }
.dc-bars i { width: 100%; min-height: 2px; border-radius: 4px 4px 0 0; background: var(--a); }
.bd2-tabs { display: flex; gap: 8px; margin: 0 0 14px; }
.bd2-tabs button { min-height: 34px !important; padding: 0 14px !important; border-radius: 999px !important; border: 1px solid var(--l) !important; background: var(--c) !important; color: var(--t) !important; box-shadow: none !important; cursor: pointer; font-weight: 550; }
.bd2-tabs button.on { background: var(--a) !important; border-color: var(--a) !important; color: #fff !important; }
`;

return view.extend({
	load() {
		bk.addIcons(oui.ICON);
		return Promise.all([ uci.load('dhcp'), uci.load('wireless'), uci.load('bobr_guard').catch(() => null), this.fetch() ]);
	},

	fetch() {
		return Promise.all([ L.resolveDefault(callHints(), {}), L.resolveDefault(callLeases(), {}), L.resolveDefault(callWireless(), {}) ]).then(([ hints, leases, wl ]) => {
			const jobs = [];
			Object.keys(wl).forEach(radio => {
				const band = bk.bandOf(uci.get('wireless', radio) || {}) || '';
				(wl[radio].interfaces || []).forEach(i => {
					if (i.ifname) jobs.push(L.resolveDefault(callAssoc(i.ifname), []).then(a => a.map(x => Object.assign(x, { band: band, guest: i.config?.network?.includes?.('guest') || i.config?.network == 'guest' }))));
				});
			});
			return Promise.all(jobs).then(a => ({ hints: hints, leases: (leases.dhcp_leases || []), assoc: a.flat() }));
		});
	},

	list(d) {
		const by = {};
		const add = (mac, o) => { mac = (mac || '').toUpperCase(); if (!mac) return; by[mac] = Object.assign(by[mac] || { mac: mac }, o); };
		Object.keys(d.hints).forEach(mac => add(mac, { name: d.hints[mac].name, ip: (d.hints[mac].ipaddrs || d.hints[mac].ipv4 || [])[0] }));
		d.leases.forEach(l => add(l.macaddr, { name: l.hostname || undefined, ip: l.ipaddr, lease: l.expires }));
		d.assoc.forEach(a => add(a.mac, { wifi: a.band || 'Wi-Fi', signal: a.signal, guest: a.guest, online: true }));
		uci.sections('dhcp', 'host').forEach(h => [].concat(h.mac || []).forEach(m => add(m, { host: h['.name'], pinned: h.ip, label: h.name })));
		uci.sections('bobr_guard', 'device').forEach(g => g.mac && add(g.mac, Object.assign({ guard: true }, g.label ? { label: g.label } : {})));
		return Object.values(by).filter(x => x.ip || x.wifi || x.host || x.guard).map(x => {
			x.online = x.online || x.lease != null;
			return x;
		}).sort((a, b) => (b.online - a.online) || String(a.label || a.name || a.ip).localeCompare(String(b.label || b.name || b.ip)));
	},

	render(data) {
		this.data = data[3];
		this.box = E('div', { 'class': 'bd2' });
		this.filter = 'online';
		const tabs = E('div', { 'class': 'bd2-tabs' }, [ [ 'online', 'В сети' ], [ 'all', 'Все известные' ] ].map(([ k, t ]) => {
			const b = E('button', { 'type': 'button', 'class': k == this.filter ? 'on' : '' }, [ t ]);
			b.addEventListener('click', () => { this.filter = k; tabs.querySelectorAll('button').forEach(x => x.classList.toggle('on', x == b)); this.paint(); });
			return b;
		}));
		this.paint();
		const want = new URLSearchParams(location.search).get('mac');
		if (want) {
			const x = this.list(this.data).find(i => i.mac == want.toUpperCase());
			if (x) setTimeout(() => this.edit(x), 0);
		}
		poll.add(() => this.fetch().then(d => { this.data = d; this.paint(); }), 10);
		return bk.page('Список устройств', 'Все, кто подключён к вашей сети. Нажмите на устройство: имя, пауза, расписание и трафик.', [ E('style', {}, [ CSS ]), tabs, this.box ]);
	},

	paint() {
		const items = this.list(this.data).filter(x => this.filter == 'all' || x.online);
		this.box.innerHTML = '';
		if (!items.length)
			return this.box.appendChild(E('div', { 'class': 'bk-card', 'style': 'text-align:center;color:var(--m)' }, [ 'Пока никого нет' ]));
		items.forEach(x => {
			const how = x.wifi ? (x.guest ? 'Гостевой Wi-Fi ' : 'Wi-Fi ') + (x.wifi == 'Wi-Fi' ? '' : x.wifi) : 'Кабель';
			const block = bk.guardBlock(x.mac);
			const meta = block ? (block.why == 'pause' ? 'Интернет на паузе до ' + bk.hhmm(block.until) : 'По расписанию интернет включится в ' + block.on)
				: [ x.online ? how.trim() + (x.signal ? ', ' + bk.signalWord(x.signal) : '') : 'не в сети', x.ip ].filter(v => v).join(', ');
			const row = E('div', { 'class': 'bd2-item' + (x.online ? ' on' : '') + (block ? ' blocked' : ''), 'style': 'cursor:pointer', 'title': x.mac + (x.signal ? ', ' + x.signal + ' дБм' : '') }, [
				E('span', { 'class': 'bd2-ico' }, [ bk.ico(oui.kind(x.mac, x.label || x.name, !x.wifi)) ]),
				E('div', { 'class': 'bd2-main' }, [
					E('div', { 'class': 'bd2-name' }, [ this.title(x), x.pinned ? E('span', { 'class': 'bd2-pin' }, [ 'постоянный IP' ]) : '', block ? E('span', { 'class': 'bd2-pin warn' }, [ block.why == 'pause' ? 'пауза' : 'ночь' ]) : '' ]),
					E('div', { 'class': 'bd2-meta' }, [ meta ])
				])
			]);
			row.addEventListener('click', () => this.edit(x));
			this.box.appendChild(row);
		});
	},

	title(x) {
		return x.label || (x.name && x.name != '*' ? x.name : oui.guess(x.mac));
	},

	/* Применить bobr_guard сразу и попросить службу пересчитать паузы */
	guardNow() {
		return bk.applyNow().then(() => L.resolveDefault(fs.exec('/usr/libexec/bobr-guard', [ 'apply', 'quick' ]), null));
	},

	edit(x) {
		const id = bk.guardId(x.mac), g = bk.guardDev(x.mac) || {}, block = bk.guardBlock(x.mac);
		const err = E('p', { 'class': 'bk-err' });
		const close = () => { ui.hideModal(); if (location.search) history.replaceState(null, '', location.pathname); };

		/* Пауза — действует сразу, без кнопки «Сохранить» */
		const pause = until => () => {
			bk.guardEnsure(x.mac);
			uci.set('bobr_guard', id, 'pause_until', until ? String(Math.floor(until / 1000)) : null);
			return this.guardNow().then(() => this.commit());
		};
		const morning = () => { const d = new Date(); d.setHours(7, 0, 0, 0); if (d <= new Date()) d.setDate(d.getDate() + 1); return d.getTime(); };
		const pauseBox = block?.why == 'pause'
			? [ E('p', {}, [ 'Интернет на этом устройстве выключен до ' + bk.hhmm(block.until) + '.' ]),
			    E('div', { 'class': 'dc-btns' }, [ E('button', { 'class': 'bk-btn primary', 'type': 'button', 'click': ui.createHandlerFn(this, pause(0)) }, [ 'Снять паузу' ]) ]) ]
			: [ E('p', {}, [ 'Выключить интернет на этом устройстве. Сеть дома и Wi-Fi останутся.' ]),
			    E('div', { 'class': 'dc-btns' }, [
					E('button', { 'class': 'bk-btn', 'type': 'button', 'click': ui.createHandlerFn(this, () => pause(Date.now() + 3600e3)()) }, [ 'На час' ]),
					E('button', { 'class': 'bk-btn', 'type': 'button', 'click': ui.createHandlerFn(this, () => pause(morning())()) }, [ 'До 7 утра' ])
			    ]) ];

		/* Расписание */
		const sched = bk.switchEl(g.sched == '1');
		const days = new Set(String([].concat(g.days || '1 2 3 4 5').join(' ')).split(/\s+/).filter(v => v));
		const dayBox = E('div', { 'class': 'dc-days' }, [ 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс' ].map((t, i) => {
			const b = E('button', { 'type': 'button', 'class': days.has(String(i + 1)) ? 'on' : '' }, [ t ]);
			b.addEventListener('click', () => { const k = String(i + 1); days.has(k) ? days.delete(k) : days.add(k); b.classList.toggle('on'); });
			return b;
		}));
		const off = E('input', { 'type': 'time', 'class': 'cbi-input-text', 'value': g.off || '21:30' });
		const on = E('input', { 'type': 'time', 'class': 'cbi-input-text', 'value': g.on || '08:00' });
		const schedBody = E('div', {}, [ dayBox, E('div', { 'class': 'dc-times' }, [ bk.field('Выключать в', off), bk.field('Включать в', on) ]) ]);
		const syncSched = () => { schedBody.style.display = sched.checked ? '' : 'none'; };
		sched.addEventListener('change', syncSched); syncSched();

		/* Трафик за неделю */
		const traffic = E('div', {}, [ E('p', {}, [ 'Загружаю…' ]) ]);
		this.loadTraffic(x.mac, traffic);

		/* Имя и адрес */
		const name = bk.input(x.label || (x.name != '*' && x.name) || '', 'Например, Телевизор в зале');
		const pin = bk.check('Всегда выдавать этот IP-адрес', !!x.pinned);
		const ip = bk.input(x.pinned || x.ip || '');
		const ipBox = bk.field('IP-адрес', ip, 'Пригодится для проброса портов. Должен быть из вашей сети, например ' + (x.ip || '192.168.1.50') + '.');
		const syncPin = () => { ipBox.style.display = pin.box.checked ? '' : 'none'; };
		pin.box.addEventListener('change', syncPin); syncPin();

		const save = () => {
			const n = name.value.trim().slice(0, 64);
			if (pin.box.checked && !/^(\d{1,3}\.){3}\d{1,3}$/.test(ip.value.trim())) return void (err.textContent = 'Укажите IP-адрес.');
			if (sched.checked && !days.size) return void (err.textContent = 'Выберите хотя бы один день для расписания.');
			bk.guardEnsure(x.mac);
			uci.set('bobr_guard', id, 'label', n || null);
			uci.set('bobr_guard', id, 'sched', sched.checked ? '1' : null);
			uci.set('bobr_guard', id, 'days', sched.checked ? [ ...days ].sort().join(' ') : null);
			uci.set('bobr_guard', id, 'off', sched.checked ? off.value : null);
			uci.set('bobr_guard', id, 'on', sched.checked ? on.value : null);

			const wantIp = pin.box.checked ? ip.value.trim() : null;
			let dhcpChanged = (x.pinned || null) != wantIp;
			if (dhcpChanged) {
				let sid = x.host;
				if (!sid && wantIp) { sid = uci.add('dhcp', 'host'); uci.set('dhcp', sid, 'mac', x.mac); }
				if (sid) {
					uci.set('dhcp', sid, 'ip', wantIp);
					if (!wantIp && !uci.get('dhcp', sid, 'name')) uci.remove('dhcp', sid);
				}
			}
			return (dhcpChanged ? bk.applySafe(null) : bk.applyNow())
				.then(() => L.resolveDefault(fs.exec('/usr/libexec/bobr-guard', [ 'apply', 'quick' ]), null))
				.then(() => this.commit());
		};

		const forget = () => {
			if (x.host) uci.remove('dhcp', x.host);
			if (uci.get('bobr_guard', id)) uci.remove('bobr_guard', id);
			return (x.host ? bk.applySafe(null) : bk.applyNow()).then(() => L.resolveDefault(fs.exec('/usr/libexec/bobr-guard', [ 'apply', 'quick' ]), null)).then(() => this.commit());
		};

		const how = x.online ? (x.wifi ? 'Wi-Fi ' + (x.wifi == 'Wi-Fi' ? '' : x.wifi) + (x.signal ? ', ' + bk.signalWord(x.signal) : '') : 'Кабель') : 'Не в сети';
		ui.showModal(null, [
			bk.style(), E('style', {}, [ CSS ]),
			E('div', { 'class': 'bk', 'style': 'margin:0' }, [
				E('div', { 'class': 'dc-head' }, [
					E('span', { 'class': 'bd2-ico' }, [ bk.ico(oui.kind(x.mac, x.label || x.name, !x.wifi)) ]),
					E('div', {}, [ E('b', {}, [ this.title(x) ]), E('span', {}, [ [ how, x.ip, 'MAC ' + x.mac ].filter(v => v).join(', ') ]) ])
				]),
				E('div', { 'class': 'dc-sec' }, [ E('h4', {}, [ 'Пауза' ]) ].concat(pauseBox)),
				E('div', { 'class': 'dc-sec' }, [ E('h4', {}, [ 'Расписание интернета', sched ]), E('p', {}, [ 'В выбранные дни интернет на этом устройстве выключается на ночь.' ]), schedBody ]),
				E('div', { 'class': 'dc-sec' }, [ E('h4', {}, [ 'Трафик за неделю' ]), traffic ]),
				E('div', { 'class': 'dc-sec', 'style': 'display:grid;gap:12px' }, [ bk.field('Имя', name, 'Видно только в настройках роутера. Можно по-русски.'), pin, ipBox ]),
				err,
				E('div', { 'class': 'bk-actions' }, [
					(x.host || x.guard) ? E('button', { 'class': 'bk-btn link', 'type': 'button', 'click': ui.createHandlerFn(this, forget) }, [ 'Забыть устройство' ]) : E('span'),
					E('div', { 'class': 'bk-right' }, [
						E('button', { 'class': 'bk-btn', 'type': 'button', 'click': close }, [ 'Отмена' ]),
						E('button', { 'class': 'bk-btn primary', 'type': 'button', 'click': ui.createHandlerFn(this, save) }, [ 'Сохранить' ])
					])
				])
			])
		]);
	},

	loadTraffic(mac, box) {
		const fill = kids => { box.innerHTML = ''; kids.forEach(k => box.appendChild(k)); };
		return bk.guardExec([ 'traffic' ]).then(t => {
			if (!t) {
				const btn = E('button', { 'class': 'bk-btn', 'type': 'button' }, [ 'Включить учёт трафика' ]);
				btn.addEventListener('click', () => {
					btn.disabled = true; btn.textContent = 'Ставлю, до минуты…';
					bk.guardExec([ 'traffic-setup' ]).then(r => {
						if (r && r.ok) fill([ E('p', {}, [ 'Учёт включён. Первые цифры появятся через час.' ]) ]);
						else { btn.disabled = false; btn.textContent = 'Не получилось, повторить'; }
					});
				});
				return fill([ E('p', {}, [ 'Роутер пока не считает трафик. Учёт займёт около 1 МБ памяти; данные хранятся до перезагрузки.' ]), btn ]);
			}
			const days = Object.keys(t).sort();
			const vals = days.map(d => {
				const j = t[d]; if (!j || !j.columns) return 0;
				const cm = j.columns.indexOf('mac'), cr = j.columns.indexOf('rx_bytes'), ct = j.columns.indexOf('tx_bytes');
				const row = (j.data || []).find(r => String(r[cm]).toUpperCase() == mac);
				return row ? (+row[cr] || 0) + (+row[ct] || 0) : 0;
			});
			const max = Math.max(1, ...vals), total = vals.reduce((a, b) => a + b, 0);
			const gb = v => v >= 1073741824 ? (v / 1073741824).toFixed(1).replace('.', ',') + ' ГБ' : Math.round(v / 1048576) + ' МБ';
			fill([
				E('p', {}, [ total ? 'Всего ' + gb(total) + ' за 7 дней.' : 'За неделю трафика не было или учёт включён недавно.' ]),
				E('div', { 'class': 'dc-bars' }, days.map((d, i) => E('div', { 'title': gb(vals[i]) }, [
					E('i', { 'style': 'height:' + Math.round(vals[i] / max * 52) + 'px' }),
					[ 'Вс', 'Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб' ][new Date(d + 'T12:00').getDay()]
				])))
			]);
		});
	},

	commit() {
		[ 'dhcp', 'bobr_guard', 'wireless' ].forEach(c => uci.unload(c));
		return Promise.all([ uci.load('dhcp'), uci.load('wireless'), uci.load('bobr_guard').catch(() => null) ]).then(() => this.fetch()).then(d => {
			this.data = d;
			ui.hideModal();
			if (location.search) history.replaceState(null, '', location.pathname);
			this.paint();
		});
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
