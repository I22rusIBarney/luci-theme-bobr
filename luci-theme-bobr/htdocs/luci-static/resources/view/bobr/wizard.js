'use strict';
'require view';
'require uci';
'require ui';
'require rpc';

/* Мастер настройки темы «Бобр»: пароль, интернет, Wi-Fi и часовой пояс на одной странице, без технических терминов.
 * Открывается сам при первом входе (пока в /etc/config/luci нет bobr.wizard=1), потом — из меню «Система». */

const callSetPassword = rpc.declare({ object: 'luci', method: 'setPassword', params: [ 'username', 'password' ], expect: { result: false } });

const ZONES = [
	[ 'Europe/Kaliningrad', 'EET-2', 'Калининград (UTC+2)', 2 ],
	[ 'Europe/Moscow', 'MSK-3', 'Москва, Санкт-Петербург (UTC+3)', 3 ],
	[ 'Europe/Samara', '<+04>-4', 'Самара, Ижевск (UTC+4)', 4 ],
	[ 'Asia/Yekaterinburg', '<+05>-5', 'Екатеринбург, Челябинск, Пермь (UTC+5)', 5 ],
	[ 'Asia/Omsk', '<+06>-6', 'Омск (UTC+6)', 6 ],
	[ 'Asia/Barnaul', '<+07>-7', 'Барнаул (UTC+7)', 7 ],
	[ 'Asia/Novosibirsk', '<+07>-7', 'Новосибирск, Томск (UTC+7)', 7 ],
	[ 'Asia/Krasnoyarsk', '<+07>-7', 'Красноярск, Кемерово (UTC+7)', 7 ],
	[ 'Asia/Irkutsk', '<+08>-8', 'Иркутск, Улан-Удэ (UTC+8)', 8 ],
	[ 'Asia/Yakutsk', '<+09>-9', 'Якутск, Чита (UTC+9)', 9 ],
	[ 'Asia/Vladivostok', '<+10>-10', 'Владивосток, Хабаровск (UTC+10)', 10 ],
	[ 'Asia/Magadan', '<+11>-11', 'Магадан, Сахалин (UTC+11)', 11 ],
	[ 'Asia/Kamchatka', '<+12>-12', 'Камчатка, Чукотка (UTC+12)', 12 ],
	[ 'UTC', 'UTC', 'Всемирное время (UTC)', 0 ]
];

const CSS = `
.bw { --c: var(--b-card, #fff); --l: var(--b-line, #e3e7ee); --ls: var(--b-line-soft, #eef1f5); --t: var(--b-text, #1b2333);
	--m: var(--b-muted, #6b7486); --a: var(--b-accent, #2a6df4); --as: var(--b-accent-soft, rgba(42,109,244,.1)); --err: var(--b-err, #e5484d);
	max-width: 720px; margin: 0 auto; color: var(--t); }
.bw-head { margin: 4px 0 18px; }
.bw-head h2 { margin: 0 0 6px; font-size: 24px; border: 0; padding: 0; }
.bw-head p { margin: 0; color: var(--m); line-height: 1.5; }
.bw-card { background: var(--c); border: 1px solid var(--l); border-radius: var(--b-radius, 14px); box-shadow: var(--b-shadow, 0 1px 3px rgba(0,0,0,.06)); padding: 18px 20px 20px; margin-bottom: 16px; }
.bw-title { display: flex; align-items: center; gap: 12px; margin: 0 0 4px; font-size: 16px; font-weight: 650; }
.bw-num { width: 28px; height: 28px; flex: 0 0 28px; border-radius: 50%; background: var(--as); color: var(--a); display: inline-flex; align-items: center; justify-content: center; font-size: 14px; }
.bw-hint { margin: 0 0 14px 40px; color: var(--m); font-size: 13px; line-height: 1.45; }
.bw-body { margin-left: 40px; display: grid; gap: 12px; }
.bw-row label { display: block; font-size: 13px; color: var(--m); margin-bottom: 5px; }
.bw-row input[type=text], .bw-row input[type=password], .bw-row select { width: 100% !important; max-width: 420px; box-sizing: border-box; }
.bw-pair { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; max-width: 420px; }
.bw-pair .bw-row input { max-width: none; }
.bw-seg { display: inline-flex; flex-wrap: wrap; gap: 6px; }
.bw-seg button { min-height: 34px !important; padding: 0 14px !important; border-radius: 9px !important; border: 1px solid var(--l) !important; background: var(--c) !important; color: var(--t) !important; box-shadow: none !important; font-weight: 550; cursor: pointer; }
.bw-seg button.on { border-color: var(--a) !important; background: var(--as) !important; color: var(--a) !important; }
.bw-check { display: flex; align-items: center; gap: 8px; font-size: 14px; cursor: pointer; }
.bw-check input { margin: 0; }
.bw-err { color: var(--err); font-size: 13px; min-height: 1em; }
.bw-band { color: var(--m); font-size: 12.5px; }
.bw-actions { display: flex; justify-content: space-between; align-items: center; gap: 12px; flex-wrap: wrap; margin: 6px 0 30px; }
.bw-actions .cbi-button { min-height: 40px; padding: 0 22px; border-radius: 10px; }
@media (max-width: 600px) { .bw-hint, .bw-body { margin-left: 0; } .bw-pair { grid-template-columns: 1fr; } }
`;

function bandOf(radio) {
	const b = radio.band, ch = +(radio.channel || 0);
	if (b == '6g') return '6 ГГц';
	if (b == '5g' || ch > 14) return '5 ГГц';
	if (b == '2g' || (ch > 0 && ch <= 14)) return '2,4 ГГц';
	return null;
}

function field(label, input, hint) {
	return E('div', { 'class': 'bw-row' }, [ E('label', {}, [ label ]), input, hint ? E('div', { 'class': 'bw-band' }, [ hint ]) : '' ]);
}

function step(num, title, hint, body) {
	return E('section', { 'class': 'bw-card' }, [
		E('div', { 'class': 'bw-title' }, [ E('span', { 'class': 'bw-num' }, [ String(num) ]), title ]),
		E('p', { 'class': 'bw-hint' }, [ hint ]),
		E('div', { 'class': 'bw-body' }, body)
	]);
}

function segmented(options, value, onChange) {
	const box = E('div', { 'class': 'bw-seg' });
	options.forEach(([ v, text ]) => {
		const b = E('button', { 'type': 'button', 'class': v == value ? 'on' : '' }, [ text ]);
		b.addEventListener('click', () => {
			box.querySelectorAll('button').forEach(x => x.classList.remove('on'));
			b.classList.add('on');
			onChange(v);
		});
		box.appendChild(b);
	});
	onChange(value);
	return box;
}

function input(type, value, placeholder) {
	return E('input', { 'type': type, 'class': 'cbi-input-' + (type == 'password' ? 'password' : 'text'), 'value': value || '', 'placeholder': placeholder || '', 'autocomplete': 'off' });
}

return view.extend({
	load() {
		return Promise.all([ uci.load('network'), uci.load('wireless'), uci.load('system'), uci.load('luci') ]);
	},

	/* Первая точка доступа на каждом радиомодуле; 2,4 ГГц первым */
	radios() {
		const order = { '2,4 ГГц': 0, '5 ГГц': 1, '6 ГГц': 2 };
		return uci.sections('wireless', 'wifi-device').map(dev => ({
			name: dev['.name'],
			band: bandOf(dev) || dev['.name'],
			iface: uci.sections('wireless', 'wifi-iface').find(i => i.device == dev['.name'] && (!i.mode || i.mode == 'ap'))
		})).sort((a, b) => (order[a.band] ?? 9) - (order[b.band] ?? 9));
	},

	render() {
		const f = this.f = {};
		const radios = this.radios();
		const wan = uci.get('network', 'wan') ? 'wan' : null;
		const sys = uci.sections('system', 'system')[0] || {};

		/* 1. Пароль */
		f.pass = input('password', '', 'не меньше 6 символов');
		f.pass2 = input('password', '', 'ещё раз');

		/* 2. Интернет */
		const proto = wan ? (uci.get('network', wan, 'proto') || 'dhcp') : 'dhcp';
		f.pppUser = input('text', uci.get('network', wan, 'username'), 'логин из договора');
		f.pppPass = input('password', uci.get('network', wan, 'password'), 'пароль из договора');
		f.ip = input('text', uci.get('network', wan, 'ipaddr'), '192.168.0.10');
		f.mask = input('text', uci.get('network', wan, 'netmask') || '255.255.255.0');
		f.gw = input('text', uci.get('network', wan, 'gateway'), '192.168.0.1');
		f.dns = input('text', [].concat(uci.get('network', wan, 'dns') || []).join(' '), '77.88.8.8 8.8.8.8');
		const pppBox = E('div', { 'class': 'bw-pair' }, [ field('Логин', f.pppUser), field('Пароль', f.pppPass) ]);
		const staticBox = E('div', { 'style': 'display:grid;gap:12px' }, [
			E('div', { 'class': 'bw-pair' }, [ field('IP-адрес', f.ip), field('Маска', f.mask) ]),
			E('div', { 'class': 'bw-pair' }, [ field('Шлюз', f.gw), field('DNS-серверы', f.dns) ])
		]);
		const protoSeg = segmented([ [ 'dhcp', 'Автоматически' ], [ 'pppoe', 'Логин и пароль (PPPoE)' ], [ 'static', 'Вручную' ] ],
			[ 'dhcp', 'pppoe', 'static' ].includes(proto) ? proto : 'dhcp', v => {
				f.proto = v;
				pppBox.style.display = v == 'pppoe' ? '' : 'none';
				staticBox.style.display = v == 'static' ? '' : 'none';
			});

		/* 3. Wi-Fi */
		const first = radios.find(r => r.iface) || {};
		const ssids = radios.map(r => r.iface?.ssid).filter(s => s);
		const differ = new Set(ssids).size > 1;
		f.ssid = input('text', first.iface?.ssid || 'MyWiFi', 'например, Дом');
		f.key = input('text', first.iface?.key || '', 'не меньше 8 символов');
		const r5 = radios.find(r => r.band == '5 ГГц');
		f.ssid5 = input('text', r5?.iface?.ssid && differ ? r5.iface.ssid : '', 'например, Дом-5G');
		f.split = E('input', { 'type': 'checkbox', 'checked': differ ? '' : null });
		const box5 = field('Имя сети 5 ГГц', f.ssid5, 'Быстрая сеть рядом с роутером. Сеть 2,4 ГГц будет называться как указано выше.');
		const syncSplit = () => {
			box5.style.display = f.split.checked ? '' : 'none';
			if (f.split.checked && !f.ssid5.value) f.ssid5.value = (f.ssid.value || 'MyWiFi') + '-5G';
		};
		f.split.addEventListener('change', syncSplit);

		const wifiBody = radios.length ? [
			E('div', { 'class': 'bw-pair' }, [ field('Имя сети', f.ssid), field('Пароль Wi-Fi', f.key) ]),
			E('div', { 'class': 'bw-band' }, [ 'Будут работать: ' + radios.map(r => 'Wi-Fi ' + r.band).join(' и ') + '. Телефоны сами выберут лучший диапазон.' ]),
			r5 && radios.length > 1 ? E('label', { 'class': 'bw-check' }, [ f.split, 'Сделать отдельную сеть для 5 ГГц' ]) : '',
			r5 && radios.length > 1 ? box5 : ''
		] : [ E('div', { 'class': 'bw-band' }, [ 'Wi-Fi на этом роутере не найден.' ]) ];

		/* 4. Часовой пояс */
		const curZone = sys.zonename;
		let tz = ZONES.find(z => z[0] == curZone);
		if (!tz || curZone == 'UTC') {
			let browser = null;
			try { browser = Intl.DateTimeFormat().resolvedOptions().timeZone; } catch (e) {}
			const off = -new Date().getTimezoneOffset() / 60;
			tz = ZONES.find(z => z[0] == browser) || ZONES.find(z => z[3] == off) || ZONES[1];
		}
		f.zone = E('select', { 'class': 'cbi-input-select' }, ZONES.map(z => E('option', { 'value': z[0], 'selected': z == tz ? '' : null }, [ z[2] ])));

		this.err = E('div', { 'class': 'bw-err' });

		const node = E('div', { 'class': 'bw' }, [
			E('style', {}, [ CSS ]),
			E('div', { 'class': 'bw-head' }, [
				E('h2', {}, [ 'Мастер настройки' ]),
				E('p', {}, [ 'Четыре шага, и роутер готов. Всё можно поменять позже здесь же: Система → Мастер настройки.' ])
			]),
			step(1, 'Пароль для входа в роутер', 'Им вы будете входить на эту страницу. Оставьте поля пустыми, чтобы не менять текущий пароль.',
				[ E('div', { 'class': 'bw-pair' }, [ field('Новый пароль', f.pass), field('Повторите пароль', f.pass2) ]) ]),
			step(2, 'Подключение к интернету', 'Как подключает ваш провайдер. Если в договоре нет логина и пароля, выбирайте «Автоматически».',
				wan ? [ protoSeg, pppBox, staticBox ] : [ E('div', { 'class': 'bw-band' }, [ 'Порт интернета (wan) не найден — этот шаг пропущен.' ]) ]),
			step(3, 'Wi-Fi', 'Одно имя и пароль для всей домашней сети.', wifiBody),
			step(4, 'Часовой пояс', 'Чтобы время в журнале и расписаниях совпадало с вашим.', [ field('Город', f.zone) ]),
			this.err,
			E('div', { 'class': 'bw-actions' }, [
				E('button', { 'class': 'cbi-button', 'click': ui.createHandlerFn(this, 'skip') }, [ 'Пропустить' ]),
				E('button', { 'class': 'cbi-button cbi-button-apply', 'click': ui.createHandlerFn(this, 'finish', radios, wan) }, [ 'Сохранить и применить' ])
			])
		]);
		syncSplit();
		return node;
	},

	check(radios, wan) {
		const f = this.f, bad = [];
		if (f.pass.value || f.pass2.value) {
			if (f.pass.value.length < 6) bad.push('Пароль роутера: не меньше 6 символов.');
			else if (f.pass.value != f.pass2.value) bad.push('Пароли роутера не совпадают.');
		}
		if (wan && f.proto == 'pppoe' && !f.pppUser.value.trim()) bad.push('Укажите логин провайдера.');
		if (wan && f.proto == 'static') {
			const ip4 = /^(\d{1,3}\.){3}\d{1,3}$/;
			if (!ip4.test(f.ip.value.trim())) bad.push('IP-адрес указан неверно.');
			if (!ip4.test(f.mask.value.trim())) bad.push('Маска указана неверно.');
			if (!ip4.test(f.gw.value.trim())) bad.push('Шлюз указан неверно.');
		}
		if (radios.length) {
			const len = s => new TextEncoder().encode(s).length;
			if (!f.ssid.value.trim() || len(f.ssid.value.trim()) > 32) bad.push('Имя сети: от 1 до 32 байт (русская буква — 2 байта).');
			if (f.split.checked && (!f.ssid5.value.trim() || len(f.ssid5.value.trim()) > 32)) bad.push('Имя сети 5 ГГц: от 1 до 32 байт.');
			if (f.key.value.length < 8 || f.key.value.length > 63) bad.push('Пароль Wi-Fi: от 8 до 63 символов.');
		}
		return bad;
	},

	markDone() {
		if (!uci.get('luci', 'bobr')) uci.add('luci', 'bobr', 'bobr');
		uci.set('luci', 'bobr', 'wizard', '1');
	},

	/* После применения LuCI перезагружает текущий адрес — подменяем его на Панель */
	applyAndGo() {
		return uci.save().then(() => {
			history.replaceState(null, '', L.url('admin/status/dashboard'));
			return ui.changes.apply(false);
		});
	},

	skip() {
		this.markDone();
		return this.applyAndGo();
	},

	finish(radios, wan) {
		const f = this.f;
		const bad = this.check(radios, wan);
		this.err.textContent = bad.join(' ');
		if (bad.length) return;

		/* Интернет */
		if (wan) {
			uci.set('network', wan, 'proto', f.proto);
			[ 'username', 'password', 'ipaddr', 'netmask', 'gateway', 'dns' ].forEach(o => uci.unset('network', wan, o));
			if (f.proto == 'pppoe') {
				uci.set('network', wan, 'username', f.pppUser.value.trim());
				uci.set('network', wan, 'password', f.pppPass.value);
			}
			else if (f.proto == 'static') {
				uci.set('network', wan, 'ipaddr', f.ip.value.trim());
				uci.set('network', wan, 'netmask', f.mask.value.trim());
				uci.set('network', wan, 'gateway', f.gw.value.trim());
				const dns = f.dns.value.trim().split(/[\s,;]+/).filter(x => x);
				if (dns.length) uci.set('network', wan, 'dns', dns);
			}
		}

		/* Wi-Fi: включаем все радиомодули, одна точка доступа на каждом */
		radios.forEach(r => {
			let sid = r.iface?.['.name'];
			if (!sid) {
				sid = uci.add('wireless', 'wifi-iface');
				uci.set('wireless', sid, 'device', r.name);
				uci.set('wireless', sid, 'network', 'lan');
				uci.set('wireless', sid, 'mode', 'ap');
			}
			const name = (f.split.checked && r.band == '5 ГГц') ? f.ssid5.value.trim() : f.ssid.value.trim();
			uci.set('wireless', r.name, 'disabled', null);
			uci.set('wireless', r.name, 'country', 'RU');
			uci.set('wireless', sid, 'disabled', null);
			uci.set('wireless', sid, 'ssid', name);
			uci.set('wireless', sid, 'encryption', 'psk2');
			uci.set('wireless', sid, 'key', f.key.value);
		});

		/* Часовой пояс */
		const z = ZONES.find(x => x[0] == f.zone.value);
		const sys = uci.sections('system', 'system')[0];
		if (z && sys) {
			uci.set('system', sys['.name'], 'zonename', z[0]);
			uci.set('system', sys['.name'], 'timezone', z[1]);
		}

		this.markDone();

		const pw = f.pass.value ? callSetPassword('root', f.pass.value).then(ok => {
			if (!ok) throw new Error('Пароль роутера не сохранился.');
		}) : Promise.resolve();

		return pw.then(() => {
			ui.addNotification(null, E('p', {}, [ 'Настройки применяются. Если вы подключены по Wi-Fi и поменяли имя сети или пароль — подключитесь к сети «' + f.ssid.value.trim() + '» заново и обновите страницу.' ]), 'info');
			return this.applyAndGo();
		}).catch(e => { this.err.textContent = e.message; });
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
