'use strict';
'require view';
'require uci';
'require ui';
'require rpc';
'require bobr.common as bk';
'require fs';

/* «Мои сети и Wi-Fi» в духе Keenetic: одна домашняя сеть на все диапазоны, диапазоны отдельно, гостевая сеть.
 * Никаких radio0, wlan0 и названий чипов. Полная страница LuCI — в режиме эксперта. */

const callWireless = rpc.declare({ object: 'luci-rpc', method: 'getWirelessDevices', expect: { '': {} } });
const callAssoc = rpc.declare({ object: 'iwinfo', method: 'assoclist', params: [ 'device' ], expect: { results: [] } });

const GUEST_NET = '192.168.3.1';

return view.extend({
	load() {
		return Promise.all([ uci.load('wireless'), uci.load('network'), uci.load('dhcp'), uci.load('firewall'), L.resolveDefault(callWireless(), {}), uci.load('bobr_guard').catch(() => null), L.resolveDefault(L.require('uqr'), null).then(q => { this.uqr = q; }) ])
			.then(d => {
				const live = d[4] || {}, jobs = [];
				Object.keys(live).forEach(radio => (live[radio].interfaces || []).forEach(i => {
					if (i.ifname) jobs.push(L.resolveDefault(callAssoc(i.ifname), []).then(a => { i.clients = a.length; }));
				}));
				return Promise.all(jobs).then(() => live);
			});
	},

	guestIfaces() {
		return uci.sections('wireless', 'wifi-iface').filter(i => i.network == 'guest');
	},

	render(live) {
		const radios = bk.radios();
		this.radios = radios;
		this.live = live;
		if (!radios.length)
			return bk.page('Мои сети и Wi-Fi', '', [ bk.card('wifi', 'Wi-Fi не найден', 'На этом роутере нет беспроводных модулей.', []) ]);

		const ifs = radios.map(r => r.iface).filter(x => x);
		const first = ifs[0] || {};
		const ssids = ifs.map(i => i.ssid);
		const split0 = new Set(ssids).size > 1;
		const r5 = radios.find(r => r.band == '5 ГГц');
		const f = this.f = {};
		const has5 = !!r5 && radios.length > 1;

		/* Домашняя сеть. Выключателя «весь Wi-Fi» здесь нет: диапазоны включаются ниже, по одному */
		f.ssid = bk.input(first.ssid);
		f.key = bk.password(first.key, 'не меньше 8 символов', true);
		f.ssid5 = bk.input(split0 ? r5?.iface?.ssid : (first.ssid || '') + '-5G');
		const box5 = bk.field('Имя сети 5 ГГц', f.ssid5);
		const nameLabel = E('label', {}, [ 'Имя сети' ]);
		f.split = bk.options([
			[ 'one', 'Одна сеть', 'Одно имя на 2,4 и 5 ГГц — устройства сами выберут диапазон' ],
			[ 'two', 'Две сети', 'Отдельные имена для 2,4 и 5 ГГц — выбираете сами' ]
		], split0 ? 'two' : 'one', v => {
			box5.style.display = v == 'two' ? '' : 'none';
			nameLabel.textContent = v == 'two' ? 'Имя сети 2,4 ГГц' : 'Имя сети';
			if (v == 'two' && !f.ssid5.value) f.ssid5.value = (f.ssid.value || 'MyWiFi') + '-5G';
		});
		f.split.box = { get checked() { return f.split.value == 'two'; } };
		const enc = first.encryption || 'psk2';
		f.enc = bk.options(bk.SECURITY, bk.SECURITY.some(s => s[0] == enc) ? enc : 'psk2');
		f.hidden = bk.check('Скрыть имя сети (подключаться вручную)', first.hidden == '1');
		const home = bk.card('wifi', 'Домашняя сеть', 'Имя и пароль вашего Wi-Fi. Пароль общий для всех диапазонов.', [
			has5 ? bk.field('Как назвать сети', f.split) : '',
			E('div', { 'class': 'bk-grid' }, [ E('div', { 'class': 'bk-field' }, [ nameLabel, f.ssid ]), bk.field('Пароль', f.key) ]),
			has5 ? box5 : '',
			bk.field('Защита', f.enc),
			f.hidden
		]);

		/* Диапазоны */
		f.bands = {};
		const rows = radios.map(r => {
			const lv = live[r.name] || {}, li = (lv.interfaces || []).find(i => i.section == r.iface?.['.name']) || {};
			const ch = li.iwinfo?.channel || lv.iwinfo?.channel;
			const sw = bk.switchEl(r.dev.disabled != '1');
			const chans = [ [ 'auto', 'Автоматически' ] ].concat((bk.CHANNELS[r.band] || []).map(c => [ String(c), 'Канал ' + c + (bk.isDFS(c) ? ' — DFS, включается дольше' : [ 1, 6, 11, 36, 40, 44, 48 ].includes(c) ? ' — рекомендуется' : '') ]));
			const chSel = bk.select(chans, r.dev.channel || 'auto');
			const pre = (r.dev.htmode || 'HE20').replace(/\d+$/, '') || 'HE';
			const widths = r.band == '2,4 ГГц'
				? [ [ pre + '20', '20 МГц — стабильнее (рекомендуется)' ], [ pre + '40', '40 МГц — быстрее, если рядом мало сетей' ] ]
				: [ [ pre + '80', '80 МГц — быстрее (рекомендуется)' ], [ pre + '40', '40 МГц' ], [ pre + '20', '20 МГц — дальше и стабильнее' ] ];
			const wSel = bk.select(widths, widths.some(w => w[0] == r.dev.htmode) ? r.dev.htmode : widths[0][0]);
			f.bands[r.name] = { sw: sw, ch: chSel, w: wSel, w0: wSel.value };
			const more = E('div', { 'class': 'bk-grid', 'style': 'display:none;margin-top:12px' }, [ bk.field('Канал', chSel, r.band == '2,4 ГГц' ? 'Лучше 1, 6 или 11 — они не мешают друг другу.' : 'Лучше 36–48: их видят все устройства. DFS-каналы сначала минуту проверяют радары.'), bk.field('Ширина канала', wSel) ]);
			const link = E('button', { 'type': 'button', 'class': 'bk-more' }, [ 'Канал и ширина' ]);
			link.addEventListener('click', () => { more.style.display = more.style.display ? '' : 'none'; });
			const sub = r.dev.disabled == '1' ? 'выключен' : [ ch ? 'канал ' + ch : null, li.clients != null ? bk.plural(li.clients, 'устройство', 'устройства', 'устройств') : null ].filter(x => x).join(', ') || 'включён';
			return E('div', { 'class': 'bk-row', 'style': 'flex-wrap:wrap;row-gap:0' }, [
				E('div', { 'class': 'bk-row-main' }, [ E('b', {}, [ 'Wi-Fi ' + r.band ]), E('span', {}, [ (r.band == '2,4 ГГц' ? 'Дальше бьёт, подходит умным устройствам. ' : 'Быстрее рядом с роутером. ') + sub[0].toUpperCase() + sub.slice(1) + '.' ]), E('div', {}, [ link ]) ]),
				sw, E('div', { 'style': 'flex-basis:100%' }, [ more ])
			]);
		});
		const bands = bk.card('router', 'Диапазоны', 'Можно выключить диапазон, которым не пользуетесь.', rows);

		/* Гостевая сеть */
		const g = this.guestIfaces();
		const gOn = g.length && g.some(i => i.disabled != '1');
		f.gOn = bk.switchEl(gOn);
		f.gSsid = bk.input(g[0]?.ssid || (first.ssid || 'Home') + '-Guest');
		f.gKey = bk.password(g[0]?.key || '', 'пусто — без пароля');
		const offAt = +uci.get('bobr_guard', 'guest', 'off_at') || 0;
		f.gTimer = bk.select([ [ '', 'Не выключать' ], [ '3', 'Через 3 часа' ], [ '12', 'Через 12 часов' ], [ 'night', 'В полночь' ], [ '24', 'Через сутки' ] ].concat(offAt > Date.now() / 1000 ? [ [ 'keep', 'В ' + bk.hhmm(offAt) + ', как задано' ] ] : []),
			offAt > Date.now() / 1000 ? 'keep' : '');
		const newPass = E('button', { 'class': 'bk-btn', 'type': 'button' }, [ 'Новый пароль' ]);
		newPass.addEventListener('click', () => { f.gKey.input.value = bk.easyPassword(); f.gKey.input.type = 'text'; f.gKey.input.dispatchEvent(new Event('input')); });
		const qr = gOn && g[0]?.ssid ? this.guestQr(g[0].ssid, g[0].key) : '';
		const gBody = E('div', {}, [
			qr,
			E('div', { 'class': 'bk-grid' }, [ bk.field('Имя гостевой сети', f.gSsid), bk.field('Пароль', f.gKey, 'Пустое поле — сеть без пароля.') ]),
			E('div', { 'class': 'dc-btns', 'style': 'display:flex;gap:8px;margin:10px 0 14px' }, [ newPass ]),
			bk.field('Выключить гостевую сеть', f.gTimer, 'Удобно, когда гости ушли: сеть выключится сама.')
		]);
		const syncG = () => { gBody.style.display = f.gOn.checked ? '' : 'none'; };
		f.gOn.addEventListener('change', syncG); syncG();
		const guest = bk.card('guest', 'Гостевая сеть', 'Интернет для гостей. Ваши компьютеры, телефоны и сам роутер им не видны.', [ gBody ], f.gOn);

		/* Ночной режим */
		const night = uci.get('bobr_guard', 'night') || {};
		f.nOn = bk.switchEl(night.leds == '1');
		f.nFrom = E('input', { 'type': 'time', 'class': 'cbi-input-text', 'value': night.from || '23:00' });
		f.nTo = E('input', { 'type': 'time', 'class': 'cbi-input-text', 'value': night.to || '07:00' });
		const nBody = E('div', { 'class': 'bk-grid' }, [ bk.field('С', f.nFrom), bk.field('До', f.nTo) ]);
		const syncN = () => { nBody.style.display = f.nOn.checked ? '' : 'none'; };
		f.nOn.addEventListener('change', syncN); syncN();
		const nightCard = bk.card('clock', 'Ночной режим', 'Индикаторы на роутере гаснут ночью, Wi-Fi и интернет работают как обычно.', [ nBody ], f.nOn);
		nightCard.id = 'night';
		const toNight = () => { if (location.hash == '#night') setTimeout(() => nightCard.scrollIntoView({ behavior: 'smooth', block: 'center' }), 300); };
		toNight(); window.addEventListener('hashchange', toNight);

		this.err = E('p', { 'class': 'bk-err' });
		const save = E('button', { 'class': 'bk-btn primary', 'type': 'button', 'click': ui.createHandlerFn(this, 'save') }, [ 'Сохранить' ]);

		return bk.page('Мои сети и Wi-Fi', 'Имя и пароль сети, диапазоны и гостевой доступ.', [
			home, bands, guest, nightCard, this.err,
			E('p', { 'class': 'bk-note' }, [ 'Если после сохранения Wi-Fi не заработает, роутер сам вернёт прежние настройки через полторы минуты. Поменяли имя или пароль, сидя на Wi-Fi, — подключитесь к сети заново за это время.' ]),
			E('div', { 'class': 'bk-actions' }, [ E('a', { 'class': 'bk-more', 'href': L.url('admin/network/wireless') }, [ 'Расширенные настройки Wi-Fi' ]), E('div', { 'class': 'bk-right' }, [ save ]) ])
		]);
	},

	save() {
		const f = this.f, radios = this.radios;
		const n = f.ssid.value.trim(), k = f.key.input.value, split = f.split.box.checked && radios.length > 1, n5 = f.ssid5.value.trim();
		const bad = [];
		if (!n || bk.ssidLen(n) > 32) bad.push('Имя сети: от 1 до 32 байт (русская буква — 2 байта).');
		if (split && (!n5 || bk.ssidLen(n5) > 32)) bad.push('Имя сети 5 ГГц: от 1 до 32 байт.');
		if (k.length < 8 || k.length > 63) bad.push('Пароль Wi-Fi: от 8 до 63 символов.');
		const gn = f.gSsid.value.trim(), gk = f.gKey.input.value;
		if (f.gOn.checked) {
			if (!gn || bk.ssidLen(gn) > 32) bad.push('Имя гостевой сети: от 1 до 32 байт.');
			if (gk && (gk.length < 8 || gk.length > 63)) bad.push('Пароль гостевой сети: от 8 до 63 символов или пусто.');
		}
		this.err.textContent = bad.join(' ');
		if (bad.length) return;

		/* Выключить оба диапазона — только осознанно */
		const wifiOff = radios.every(r => !f.bands[r.name].sw.checked);
		if (wifiOff && radios.some(r => r.dev.disabled != '1') && !confirm('Выключить Wi-Fi полностью? Все устройства на Wi-Fi отключатся, вернуть его можно будет только по кабелю.'))
			return;

		radios.forEach(r => {
			const b = f.bands[r.name];
			let sid = r.iface?.['.name'];
			if (!sid) {
				sid = uci.add('wireless', 'wifi-iface');
				uci.set('wireless', sid, 'device', r.name);
				uci.set('wireless', sid, 'network', 'lan');
				uci.set('wireless', sid, 'mode', 'ap');
			}
			uci.set('wireless', r.name, 'disabled', b.sw.checked ? null : '1');
			uci.set('wireless', r.name, 'channel', b.ch.value);
			/* ширину трогаем, только если она уже была задана или её поменяли — иначе оставляем драйверу */
			if (r.dev.htmode || b.w.value != b.w0) uci.set('wireless', r.name, 'htmode', b.w.value);
			if (!uci.get('wireless', r.name, 'country')) uci.set('wireless', r.name, 'country', 'RU');
			/* сеть включена всегда; диапазон включает/выключает переключатель в «Диапазонах» */
			uci.set('wireless', sid, 'disabled', null);
			uci.set('wireless', sid, 'ssid', split && r.band == '5 ГГц' ? n5 : n);
			uci.set('wireless', sid, 'encryption', f.enc.value);
			uci.set('wireless', sid, 'key', k);
			uci.set('wireless', sid, 'hidden', f.hidden.box.checked ? '1' : null);
		});

		this.saveGuest(gn, gk);
		this.saveGuard();

		return bk.applyWithDialog(() => bk.wifiHealthy(!wifiOff), 'Применяем настройки Wi-Fi').then(res => {
			L.resolveDefault(fs.exec('/usr/libexec/bobr-guard', [ 'apply', 'quick' ]), null);
			if (res.ok) {
				ui.addNotification(null, E('p', {}, [ 'Готово, Wi-Fi работает с новыми настройками.' ]), 'info');
				setTimeout(() => location.reload(), 1200);
			}
			else {
				this.err.textContent = 'Wi-Fi не запустился с этими настройками, поэтому роутер вернул прежние. Попробуйте другой канал или ширину — или оставьте «Автоматически».';
				setTimeout(() => location.reload(), 6000);
			}
		}).catch(e => { this.err.textContent = e.message; });
	},

	/* Таймер гостевой сети и ночной режим — в /etc/config/bobr_guard, их исполняет служба bobr-guard */
	saveGuard() {
		const f = this.f, t = f.gTimer.value;
		if (!uci.get('bobr_guard', 'guest')) uci.add('bobr_guard', 'guest', 'guest');
		if (!uci.get('bobr_guard', 'night')) uci.add('bobr_guard', 'night', 'night');
		if (t != 'keep') {
			let at = null;
			if (t == 'night') { const d = new Date(); d.setHours(24, 0, 0, 0); at = d.getTime(); }
			else if (t) at = Date.now() + t * 3600e3;
			uci.set('bobr_guard', 'guest', 'off_at', f.gOn.checked && at ? String(Math.floor(at / 1000)) : null);
		}
		if (!f.gOn.checked) uci.set('bobr_guard', 'guest', 'off_at', null);
		uci.set('bobr_guard', 'night', 'leds', f.nOn.checked ? '1' : null);
		uci.set('bobr_guard', 'night', 'from', f.nOn.checked ? f.nFrom.value : null);
		uci.set('bobr_guard', 'night', 'to', f.nOn.checked ? f.nTo.value : null);
	},

	fitSvg(el) {
		const w = parseFloat(el.getAttribute('width')), h = parseFloat(el.getAttribute('height'));
		if (!el.getAttribute('viewBox') && w && h) el.setAttribute('viewBox', '0 0 ' + w + ' ' + h);
		el.removeAttribute('width'); el.removeAttribute('height');
		el.setAttribute('style', 'width:100%;height:auto;display:block');
		return el;
	},

	/* QR-код для подключения гостей камерой телефона */
	guestQr(ssid, key) {
		if (!this.uqr) return '';
		const esc = v => String(v || '').replace(/([\\;,:"])/g, '\\$1');
		const data = 'WIFI:T:' + (key ? 'WPA' : 'nopass') + ';S:' + esc(ssid) + ';' + (key ? 'P:' + esc(key) + ';' : '') + ';';
		let svg;
		try { svg = this.uqr.renderSVG(data, { pixelSize: 4, whiteColor: '#fff', blackColor: '#0e131b', ecc: 'M' }); } catch (e) { return ''; }
		return E('div', { 'class': 'bk-qr' }, [
			E('div', { 'class': 'bk-qr-img' }, [ this.fitSvg(E(svg)) ]),
			E('div', {}, [ E('b', {}, [ 'Наведите камеру телефона на код' ]), E('span', {}, [ 'Телефон подключится к сети «' + ssid + '» сам, пароль вводить не нужно.' ]) ])
		]);
	},

	/* Гостевая сеть: свой мост, адреса 192.168.3.x, своя зона файрвола только в интернет */
	saveGuest(ssid, key) {
		const on = this.f.gOn.checked;
		const g = this.guestIfaces();
		if (!on) {
			g.forEach(i => uci.set('wireless', i['.name'], 'disabled', '1'));
			return;
		}

		if (!uci.get('network', 'guest')) {
			if (!uci.sections('network', 'device').some(d => d.name == 'br-guest')) {
				const d = uci.add('network', 'device');
				uci.set('network', d, 'name', 'br-guest');
				uci.set('network', d, 'type', 'bridge');
				uci.set('network', d, 'bridge_empty', '1');
			}
			uci.add('network', 'interface', 'guest');
			uci.set('network', 'guest', 'proto', 'static');
			uci.set('network', 'guest', 'device', 'br-guest');
			uci.set('network', 'guest', 'ipaddr', GUEST_NET);
			uci.set('network', 'guest', 'netmask', '255.255.255.0');
		}
		if (!uci.get('dhcp', 'guest')) {
			uci.add('dhcp', 'dhcp', 'guest');
			uci.set('dhcp', 'guest', 'interface', 'guest');
			uci.set('dhcp', 'guest', 'start', '100');
			uci.set('dhcp', 'guest', 'limit', '150');
			uci.set('dhcp', 'guest', 'leasetime', '2h');
		}
		if (!uci.sections('firewall', 'zone').some(z => z.name == 'guest')) {
			const z = uci.add('firewall', 'zone');
			uci.set('firewall', z, 'name', 'guest');
			uci.set('firewall', z, 'network', [ 'guest' ]);
			uci.set('firewall', z, 'input', 'REJECT');
			uci.set('firewall', z, 'output', 'ACCEPT');
			uci.set('firewall', z, 'forward', 'REJECT');
			const fw = uci.add('firewall', 'forwarding');
			uci.set('firewall', fw, 'src', 'guest');
			uci.set('firewall', fw, 'dest', 'wan');
			[ [ 'Guest-DHCP', 'udp', '67-68' ], [ 'Guest-DNS', 'tcp udp', '53' ] ].forEach(([ name, proto, port ]) => {
				const r = uci.add('firewall', 'rule');
				uci.set('firewall', r, 'name', name);
				uci.set('firewall', r, 'src', 'guest');
				uci.set('firewall', r, 'proto', proto.split(' '));
				uci.set('firewall', r, 'dest_port', port);
				uci.set('firewall', r, 'target', 'ACCEPT');
			});
		}

		this.radios.forEach(r => {
			const name = 'guest_' + r.name;
			if (!uci.get('wireless', name)) {
				uci.add('wireless', 'wifi-iface', name);
				uci.set('wireless', name, 'device', r.name);
				uci.set('wireless', name, 'mode', 'ap');
				uci.set('wireless', name, 'network', 'guest');
				uci.set('wireless', name, 'isolate', '1');
			}
			uci.set('wireless', name, 'disabled', null);
			uci.set('wireless', name, 'ssid', ssid);
			uci.set('wireless', name, 'encryption', key ? 'psk2' : 'none');
			uci.set('wireless', name, 'key', key || null);
		});
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
