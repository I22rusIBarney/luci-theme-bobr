'use strict';
'require view';
'require uci';
'require ui';
'require rpc';
'require poll';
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
.bd2-tabs { display: flex; gap: 8px; margin: 0 0 14px; }
.bd2-tabs button { min-height: 34px !important; padding: 0 14px !important; border-radius: 999px !important; border: 1px solid var(--l) !important; background: var(--c) !important; color: var(--t) !important; box-shadow: none !important; cursor: pointer; font-weight: 550; }
.bd2-tabs button.on { background: var(--a) !important; border-color: var(--a) !important; color: #fff !important; }
`;

return view.extend({
	load() {
		return Promise.all([ uci.load('dhcp'), uci.load('wireless'), this.fetch() ]);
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
		return Object.values(by).filter(x => x.ip || x.wifi || x.host).map(x => {
			x.online = x.online || x.lease != null;
			return x;
		}).sort((a, b) => (b.online - a.online) || String(a.label || a.name || a.ip).localeCompare(String(b.label || b.name || b.ip)));
	},

	render(data) {
		this.data = data[2];
		this.box = E('div', { 'class': 'bd2' });
		this.filter = 'online';
		const tabs = E('div', { 'class': 'bd2-tabs' }, [ [ 'online', 'В сети' ], [ 'all', 'Все известные' ] ].map(([ k, t ]) => {
			const b = E('button', { 'type': 'button', 'class': k == this.filter ? 'on' : '' }, [ t ]);
			b.addEventListener('click', () => { this.filter = k; tabs.querySelectorAll('button').forEach(x => x.classList.toggle('on', x == b)); this.paint(); });
			return b;
		}));
		this.paint();
		poll.add(() => this.fetch().then(d => { this.data = d; this.paint(); }), 10);
		return bk.page('Список устройств', 'Все, кто подключён к вашей сети. Нажмите на устройство, чтобы дать ему имя или закрепить адрес.', [ E('style', {}, [ CSS ]), tabs, this.box ]);
	},

	paint() {
		const items = this.list(this.data).filter(x => this.filter == 'all' || x.online);
		this.box.innerHTML = '';
		if (!items.length)
			return this.box.appendChild(E('div', { 'class': 'bk-card', 'style': 'text-align:center;color:var(--m)' }, [ 'Пока никого нет' ]));
		items.forEach(x => {
			const how = x.wifi ? (x.guest ? 'Гостевой Wi-Fi ' : 'Wi-Fi ') + (x.wifi == 'Wi-Fi' ? '' : x.wifi) : 'Кабель';
			const row = E('div', { 'class': 'bd2-item' + (x.online ? ' on' : ''), 'style': 'cursor:pointer', 'title': x.mac + (x.signal ? ', ' + x.signal + ' дБм' : '') }, [
				E('span', { 'class': 'bd2-ico' }, [ bk.ico(x.wifi ? 'device' : 'laptop') ]),
				E('div', { 'class': 'bd2-main' }, [
					E('div', { 'class': 'bd2-name' }, [ x.label || (x.name && x.name != '*' ? x.name : oui.guess(x.mac)), x.pinned ? E('span', { 'class': 'bd2-pin' }, [ 'постоянный IP' ]) : '' ]),
					E('div', { 'class': 'bd2-meta' }, [ [ x.online ? how.trim() + (x.signal ? ', ' + bk.signalWord(x.signal) : '') : 'не в сети', x.ip ].filter(v => v).join(', ') ])
				])
			]);
			row.addEventListener('click', () => this.edit(x));
			this.box.appendChild(row);
		});
	},

	edit(x) {
		const name = bk.input(x.label || (x.name != '*' && x.name) || '', 'например, Телевизор');
		const pin = bk.check('Всегда выдавать этот IP-адрес', !!x.pinned);
		const ip = bk.input(x.pinned || x.ip || '');
		const ipBox = bk.field('IP-адрес', ip, 'Пригодится для проброса портов и правил. Должен быть из вашей сети, например ' + (x.ip || '192.168.1.50') + '.');
		const sync = () => { ipBox.style.display = pin.box.checked ? '' : 'none'; };
		pin.box.addEventListener('change', sync); sync();
		const err = E('p', { 'class': 'bk-err' });

		ui.showModal('Устройство', [
			bk.style(),
			E('div', { 'class': 'bk', 'style': 'margin:0' }, [
				E('p', { 'style': 'color:var(--b-muted);margin:0 0 14px' }, [ 'MAC ' + x.mac + (x.signal ? ', сигнал ' + x.signal + ' дБм' : '') ]),
				E('div', { 'style': 'display:grid;gap:14px' }, [ bk.field('Имя', name, 'Латиница, цифры и дефис — так его увидят другие устройства в сети.'), pin, ipBox ]),
				err,
				E('div', { 'class': 'bk-actions' }, [
					x.host ? E('button', { 'class': 'bk-btn link', 'type': 'button', 'click': ui.createHandlerFn(this, () => { uci.remove('dhcp', x.host); return this.commit(); }) }, [ 'Забыть настройки' ]) : '',
					E('div', { 'class': 'bk-right' }, [
						E('button', { 'class': 'bk-btn', 'type': 'button', 'click': ui.hideModal }, [ 'Отмена' ]),
						E('button', { 'class': 'bk-btn primary', 'type': 'button', 'click': ui.createHandlerFn(this, () => {
							const n = name.value.trim().replace(/\s+/g, '-');
							if (n && !/^[A-Za-z0-9][A-Za-z0-9-]{0,62}$/.test(n)) return void (err.textContent = 'Имя: латинские буквы, цифры и дефис.');
							if (pin.box.checked && !/^(\d{1,3}\.){3}\d{1,3}$/.test(ip.value.trim())) return void (err.textContent = 'Укажите IP-адрес.');
							let sid = x.host;
							if (!sid) { sid = uci.add('dhcp', 'host'); uci.set('dhcp', sid, 'mac', x.mac); }
							uci.set('dhcp', sid, 'name', n || null);
							uci.set('dhcp', sid, 'ip', pin.box.checked ? ip.value.trim() : null);
							if (!n && !pin.box.checked) uci.remove('dhcp', sid);
							return this.commit();
						}) }, [ 'Сохранить' ])
					])
				])
			])
		]);
	},

	commit() {
		return bk.applySafe(null).then(() => uci.load('dhcp')).then(() => this.fetch()).then(d => {
			this.data = d;
			ui.hideModal();
			this.paint();
		});
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
