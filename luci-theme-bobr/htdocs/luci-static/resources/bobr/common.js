'use strict';
'require baseclass';
'require uci';
'require rpc';
'require fs';
'require request';
'require ui';

/* Тема «Бобр»: общие кусочки для простых страниц (мастер, Интернет, Wi-Fi, устройства).
 * Один стиль, одни поля, одно «применить без перезагрузки страницы». */

const callIfaceStatus = rpc.declare({ object: 'network.interface', method: 'status', params: [ 'interface' ], expect: { '': {} } });
const callDevStatus   = rpc.declare({ object: 'network.device', method: 'status', params: [ 'name' ], expect: { '': {} } });
const callWifiStatus  = rpc.declare({ object: 'network.wireless', method: 'status', expect: { '': {} } });

const ZONES = [
	[ 'Europe/Kaliningrad', 'EET-2', 'Калининград', 2 ],
	[ 'Europe/Moscow', 'MSK-3', 'Москва, Санкт-Петербург', 3 ],
	[ 'Europe/Samara', '<+04>-4', 'Самара, Ижевск', 4 ],
	[ 'Asia/Yekaterinburg', '<+05>-5', 'Екатеринбург, Челябинск, Пермь', 5 ],
	[ 'Asia/Omsk', '<+06>-6', 'Омск', 6 ],
	[ 'Asia/Barnaul', '<+07>-7', 'Барнаул', 7 ],
	[ 'Asia/Novosibirsk', '<+07>-7', 'Новосибирск, Томск', 7 ],
	[ 'Asia/Krasnoyarsk', '<+07>-7', 'Красноярск, Кемерово', 7 ],
	[ 'Asia/Irkutsk', '<+08>-8', 'Иркутск, Улан-Удэ', 8 ],
	[ 'Asia/Yakutsk', '<+09>-9', 'Якутск, Чита', 9 ],
	[ 'Asia/Vladivostok', '<+10>-10', 'Владивосток, Хабаровск', 10 ],
	[ 'Asia/Magadan', '<+11>-11', 'Магадан, Сахалин', 11 ],
	[ 'Asia/Kamchatka', '<+12>-12', 'Камчатка, Чукотка', 12 ],
	[ 'UTC', 'UTC', 'Всемирное время', 0 ]
];

const CHANNELS = {
	'2,4 ГГц': [ 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13 ],
	'5 ГГц': [ 36, 40, 44, 48, 52, 56, 60, 64, 132, 136, 140, 144, 149, 153, 157, 161, 165 ]
};

/* Каналы 52–144 — DFS: роутер сначала минуту слушает радары и может сам сменить канал */
const DFS = c => c >= 52 && c <= 144;

const PATHS = {
	check: 'M5 12.5l4.5 4.5L19 7.5',
	cross: 'M6 6l12 12M18 6L6 18',
	cable: 'M7 4v4M17 4v4M5 8h14v4a7 7 0 0 1-14 0zM12 19v2',
	globe: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c2.5 2.5 3.8 5.5 3.8 9s-1.3 6.5-3.8 9c-2.5-2.5-3.8-5.5-3.8-9S9.5 5.5 12 3z',
	wifi: 'M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M2 9a15 15 0 0 1 20 0M12 20h.01',
	lock: 'M6 11h12v9H6zM8.5 11V8a3.5 3.5 0 0 1 7 0v3',
	clock: 'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM12 7v5l3 2',
	guest: 'M9 11a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7zM3 20a6 6 0 0 1 12 0M16 4.5a3.5 3.5 0 0 1 0 6.5M18 20a6 6 0 0 0-3-5.2',
	eye: 'M2 12s3.5-7 10-7 10 7 10 7-3.5 7-10 7S2 12 2 12zM12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6z',
	router: 'M4 14h16v5H4zM8 16.5h.01M12 16.5h.01M7 14l2-7M17 14l-2-7',
	device: 'M7 3h10v18H7zM11 18h2',
	laptop: 'M5 5h14v10H5zM3 19h18',
	spark: 'M12 3v4M12 17v4M3 12h4M17 12h4M6 6l2.5 2.5M15.5 15.5L18 18M18 6l-2.5 2.5M8.5 15.5L6 18'
};

const CSS = `
.bk { --c: var(--b-card, #fff); --l: var(--b-line, #e3e7ee); --ls: var(--b-line-soft, #eef1f5); --t: var(--b-text, #1b2333);
	--m: var(--b-muted, #6b7486); --a: var(--b-accent, #2a6df4); --as: var(--b-accent-soft, rgba(42,109,244,.1));
	--ok: var(--b-ok, #12a150); --err: var(--b-err, #e5484d); --warn: var(--b-warn, #e5a50a); --chip: var(--b-chip, #e9edf3);
	color: var(--t); max-width: 860px; margin: 0 auto 40px; }
.bk-h1 { font-size: 26px; font-weight: 700; letter-spacing: -.01em; margin: 6px 0 6px; border: 0; padding: 0; }
.bk-lead { color: var(--m); margin: 0 0 22px; line-height: 1.5; font-size: 14.5px; }
.bk-card { background: var(--c); border: 1px solid var(--l); border-radius: var(--b-radius, 16px); box-shadow: var(--b-shadow, 0 1px 3px rgba(0,0,0,.06)); padding: 22px 24px; margin-bottom: 16px; display: flex; flex-direction: column; gap: 16px; }
.bk-card > * { margin-top: 0; margin-bottom: 0; }
.bk-card-head { display: flex; align-items: center; gap: 14px; }
.bk-card-head h3 { margin: 0; font-size: 17px; font-weight: 650; border: 0; padding: 0; flex: 1; }
.bk-card-head p { margin: 2px 0 0; color: var(--m); font-size: 13px; font-weight: 400; }
.bk-badge { width: 40px; height: 40px; flex: 0 0 40px; border-radius: 12px; background: var(--as); color: var(--a); display: inline-flex; align-items: center; justify-content: center; }
.bk-ico { width: 22px; height: 22px; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; }
.bk-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 14px 18px; }
.bk-field label { display: block; font-size: 13px; color: var(--m); margin-bottom: 6px; font-weight: 500; }
.bk-field input[type=text], .bk-field input[type=password], .bk-field select { width: 100% !important; box-sizing: border-box; min-height: 42px; border-radius: 10px !important; font-size: 15px; }
.bk > p.bk-note { color: var(--m); font-size: 13px; line-height: 1.45; margin: 2px 2px 14px; max-width: 62ch; }
.bk-field .bk-note { color: var(--m); font-size: 12.5px; margin-top: 6px; line-height: 1.4; }
.bk-pass { position: relative; }
.bk-pass input { padding-right: 44px !important; }
.bk-pass button { position: absolute; right: 4px; top: 4px; width: 36px; height: 34px; min-height: 0 !important; padding: 0 !important; border: 0 !important; background: none !important; box-shadow: none !important; color: var(--m) !important; cursor: pointer; }
.bk-meter { height: 4px; border-radius: 4px; background: var(--ls); margin-top: 8px; overflow: hidden; }
.bk-meter i { display: block; height: 100%; width: 0; background: var(--err); transition: width .25s, background .25s; }
.bk-seg { display: grid; grid-auto-flow: column; grid-auto-columns: 1fr; gap: 10px; }
.bk-opt { text-align: left !important; padding: 14px 16px !important; min-height: 0 !important; border-radius: 12px !important; border: 1.5px solid var(--l) !important; background: var(--c) !important; color: var(--t) !important; box-shadow: none !important; cursor: pointer; line-height: 1.35 !important; white-space: normal !important; word-break: normal !important; overflow-wrap: normal !important; height: auto !important; display: flex !important; flex-direction: column; justify-content: flex-start; align-items: flex-start; transition: border-color .15s, background .15s; }
.bk-opt:hover { border-color: color-mix(in srgb, var(--a) 50%, var(--l)) !important; }
.bk-opt b { display: block; font-size: 14.5px; font-weight: 650; margin-bottom: 4px; line-height: 1.3; }
.bk-opt span { display: block; font-size: 12.5px; color: var(--m); font-weight: 400; line-height: 1.4; }
.bk-opt.on { border-color: var(--a) !important; background: var(--as) !important; }
.bk-row { display: flex; align-items: center; gap: 14px; padding: 12px 0; border-top: 1px solid var(--ls); }
.bk-row:first-child { border-top: 0; padding-top: 0; }
.bk-row-main { flex: 1; min-width: 0; }
.bk-row-main b { display: block; font-weight: 600; font-size: 14.5px; }
.bk-row-main span { color: var(--m); font-size: 12.5px; }
.bk-switch { appearance: none; -webkit-appearance: none; width: 44px !important; height: 26px !important; min-height: 0 !important; margin: 0; padding: 0 !important; border: 0 !important; border-radius: 999px !important;
	background: var(--l) !important; position: relative; cursor: pointer; transition: background .2s; flex: 0 0 auto; box-shadow: none !important; }
.bk-switch::before { display: none !important; }
input.bk-switch::after, input.bk-switch:checked::after { content: "" !important; position: absolute !important; top: 3px !important; left: 3px !important; right: auto !important; bottom: auto !important; width: 20px !important; height: 20px !important; margin: 0 !important; border: 0 !important; border-radius: 50% !important; background: #fff !important; box-shadow: 0 1px 3px rgba(0,0,0,.3) !important; transition: transform .2s; -webkit-mask: none !important; mask: none !important; transform: none; }
input.bk-switch:checked { background: var(--ok) !important; }
input.bk-switch:checked::after { transform: translateX(18px) !important; }
.bk-check { display: flex; align-items: center; gap: 10px; cursor: pointer; font-size: 14.5px; margin: 4px 0; }
.bk-check input { margin: 0; }
.bk-actions { display: flex; align-items: center; justify-content: space-between; gap: 12px; margin-top: 8px; flex-wrap: wrap; }
.bk-actions .bk-right { display: flex; gap: 10px; margin-left: auto; }
.bk-btn { min-height: 44px !important; padding: 0 22px !important; border-radius: 12px !important; font-size: 15px !important; font-weight: 600 !important; cursor: pointer; border: 1px solid var(--l) !important; background: var(--c) !important; color: var(--t) !important; box-shadow: none !important; line-height: 42px !important; }
.bk-btn.primary { background: var(--a) !important; border-color: var(--a) !important; color: #fff !important; }
.bk-btn.link { border-color: transparent !important; color: var(--m) !important; padding: 0 8px !important; }
.bk-btn[disabled] { opacity: .55; cursor: default; }
.bk-qr { display: flex; align-items: center; gap: 16px; padding: 14px; margin: 0 0 14px; border-radius: 14px; background: var(--chip); }
.bk-qr-img { flex: 0 0 132px; width: 132px; padding: 8px; background: #fff; border-radius: 12px; }
.bk-qr b { display: block; margin-bottom: 4px; } .bk-qr span { color: var(--m); font-size: 13px; line-height: 1.4; }
@media (max-width: 480px) { .bk-qr { flex-direction: column; text-align: center; } .bk-qr-img { width: 200px; flex-basis: auto; } }
.bk-err { color: var(--err); font-size: 13.5px; margin: 6px 0 0; min-height: 1em; line-height: 1.4; }
.bk-err:empty { display: none; }
.bk-status { display: flex; align-items: center; gap: 12px; padding: 14px 16px; border-radius: 12px; background: var(--chip); font-size: 14.5px; }
.bk-status.ok { background: color-mix(in srgb, var(--ok) 12%, transparent); color: var(--ok); }
.bk-status.err { background: color-mix(in srgb, var(--err) 12%, transparent); color: var(--err); }
.bk-status.wait, .bk-status.info { color: var(--a); }
.bk-status.info { background: var(--as); }
.bk-status b { color: var(--t); font-weight: 600; }
.bk-status .bk-sub { display: block; color: var(--m); font-size: 12.5px; margin-top: 2px; }
.bk-spin { width: 20px; height: 20px; border-radius: 50%; border: 2.5px solid var(--l); border-top-color: var(--a); animation: bkspin .8s linear infinite; flex: 0 0 20px; }
@keyframes bkspin { to { transform: rotate(360deg); } }
.bk-kv { display: grid; grid-template-columns: minmax(130px, 40%) 1fr; font-size: 14px; }
.bk-kv > div { padding: 9px 0; border-top: 1px solid var(--ls); word-break: break-word; }
.bk-kv > div:nth-child(odd) { color: var(--m); }
.bk-kv > div:nth-child(1), .bk-kv > div:nth-child(2) { border-top: 0; }
.bk-more { color: var(--a) !important; cursor: pointer; font-size: 13.5px !important; font-weight: 550 !important; background: none !important; border: 0 !important; padding: 0 !important; min-height: 0 !important; height: auto !important; line-height: 1.4 !important; box-shadow: none !important; text-decoration: none !important; margin-top: 4px; }
@media (max-width: 640px) { .bk-grid, .bk-seg { grid-template-columns: 1fr; grid-auto-flow: row; } .bk-card { padding: 18px 16px; } .bk-h1 { font-size: 22px; }
	.bk-actions .bk-right { width: 100%; flex-direction: column-reverse; } .bk-actions .bk-right .bk-btn { width: 100%; } }
.bk-btn { white-space: nowrap !important; text-align: center; }
.bk-status .bk-ico { flex: 0 0 22px; }
`;

function svgIco(name) {
	const s = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
	s.setAttribute('viewBox', '0 0 24 24');
	s.setAttribute('class', 'bk-ico');
	const p = document.createElementNS('http://www.w3.org/2000/svg', 'path');
	p.setAttribute('d', PATHS[name] || PATHS.spark);
	s.appendChild(p);
	return s;
}

return baseclass.extend({
	ZONES: ZONES,
	CHANNELS: CHANNELS,
	isDFS: DFS,

	ico: svgIco,

	style() {
		return E('style', {}, [ CSS ]);
	},

	page(title, lead, body) {
		return E('div', { 'class': 'bk' }, [ this.style(), E('h2', { 'class': 'bk-h1' }, [ title ]), lead ? E('p', { 'class': 'bk-lead' }, [ lead ]) : '' ].concat(body));
	},

	card(icon, title, sub, body, extra) {
		return E('section', { 'class': 'bk-card' }, [
			E('div', { 'class': 'bk-card-head' }, [
				icon ? E('span', { 'class': 'bk-badge' }, [ svgIco(icon) ]) : '',
				E('h3', {}, [ title, sub ? E('p', {}, [ sub ]) : '' ]),
				extra || ''
			])
		].concat(body));
	},

	field(label, input, note) {
		return E('div', { 'class': 'bk-field' }, [ E('label', {}, [ label ]), input, note ? E('div', { 'class': 'bk-note' }, [ note ]) : '' ]);
	},

	input(value, placeholder) {
		return E('input', { 'type': 'text', 'class': 'cbi-input-text', 'value': value || '', 'placeholder': placeholder || '', 'autocomplete': 'off', 'autocapitalize': 'off', 'spellcheck': 'false' });
	},

	/* Пароль с глазком и, по желанию, полоской надёжности */
	password(value, placeholder, meter) {
		const inp = E('input', { 'type': 'password', 'class': 'cbi-input-password', 'value': value || '', 'placeholder': placeholder || '', 'autocomplete': 'new-password' });
		const eye = E('button', { 'type': 'button', 'title': 'Показать' }, [ svgIco('eye') ]);
		eye.addEventListener('click', () => { inp.type = inp.type == 'password' ? 'text' : 'password'; });
		const wrap = E('div', { 'class': 'bk-pass' }, [ inp, eye ]);
		if (meter) {
			const bar = E('i');
			const paint = () => {
				const v = inp.value;
				let s = (v.length >= 8) + (v.length >= 12) + (/[a-zа-я]/.test(v) && /[A-ZА-Я]/.test(v)) + /\d/.test(v) + /[^\wА-Яа-я]/.test(v);
				if (v.length < 8) s = Math.min(s, 1);
				bar.style.width = (v ? Math.max(15, s * 20) : 0) + '%';
				bar.style.background = s <= 1 ? 'var(--err)' : s <= 3 ? 'var(--warn)' : 'var(--ok)';
			};
			inp.addEventListener('input', paint);
			paint();
			wrap.appendChild(E('div', { 'class': 'bk-meter' }, [ bar ]));
		}
		wrap.input = inp;
		return wrap;
	},

	select(options, value) {
		return E('select', { 'class': 'cbi-input-select' }, options.map(o => E('option', { 'value': o[0], 'selected': String(o[0]) == String(value) ? '' : null }, [ o[1] ])));
	},

	switchEl(on) {
		return E('input', { 'type': 'checkbox', 'class': 'bk-switch', 'checked': on ? '' : null });
	},

	check(label, on) {
		const box = E('input', { 'type': 'checkbox', 'checked': on ? '' : null });
		const lab = E('label', { 'class': 'bk-check' }, [ box, label ]);
		lab.box = box;
		return lab;
	},

	/* Крупные варианты выбора с пояснением (как плитки в Keenetic) */
	options(list, value, onChange) {
		const box = E('div', { 'class': 'bk-seg' });
		list.forEach(([ v, title, hint ]) => {
			const b = E('button', { 'type': 'button', 'class': 'bk-opt' + (v == value ? ' on' : '') }, [ E('b', {}, [ title ]), hint ? E('span', {}, [ hint ]) : '' ]);
			b.addEventListener('click', () => {
				box.querySelectorAll('.bk-opt').forEach(x => x.classList.remove('on'));
				b.classList.add('on');
				box.value = v;
				onChange && onChange(v);
			});
			box.appendChild(b);
		});
		box.value = value;
		onChange && onChange(value);
		return box;
	},

	status(kind, text, sub) {
		const icon = kind == 'wait' ? E('span', { 'class': 'bk-spin' }) : svgIco(kind == 'ok' ? 'check' : kind == 'err' ? 'cross' : kind == 'info' ? 'wifi' : 'spark');
		return E('div', { 'class': 'bk-status ' + kind }, [ icon, E('div', {}, [ E('b', {}, [ text ]), sub ? E('span', { 'class': 'bk-sub' }, [ sub ]) : '' ]) ]);
	},

	kv(rows) {
		return E('div', { 'class': 'bk-kv' }, rows.filter(r => r && r[1] != null && r[1] !== '').map(r => [ E('div', {}, [ r[0] ]), E('div', {}, [ r[1] ]) ]).flat());
	},

	/* ---------- Wi-Fi ---------- */
	bandOf(dev) {
		const b = dev.band, ch = +(dev.channel || 0);
		if (b == '6g') return '6 ГГц';
		if (b == '5g' || ch > 14) return '5 ГГц';
		if (b == '2g' || (ch > 0 && ch <= 14)) return '2,4 ГГц';
		return null;
	},

	/* Радиомодули с основной (не гостевой) точкой доступа; 2,4 ГГц первым */
	radios() {
		const order = { '2,4 ГГц': 0, '5 ГГц': 1, '6 ГГц': 2 };
		return uci.sections('wireless', 'wifi-device').map(dev => ({
			name: dev['.name'],
			dev: dev,
			band: this.bandOf(dev) || dev['.name'],
			iface: uci.sections('wireless', 'wifi-iface').find(i => i.device == dev['.name'] && (!i.mode || i.mode == 'ap') && i.network != 'guest' && !/^guest/.test(i['.name']))
		})).sort((a, b) => (order[a.band] ?? 9) - (order[b.band] ?? 9));
	},

	SECURITY: [
		[ 'psk2', 'Совместимая', 'WPA2 — подключится любое устройство' ],
		[ 'sae-mixed', 'Современная', 'WPA2 + WPA3 — надёжнее, старые устройства тоже работают' ],
		[ 'sae', 'Только WPA3', 'Самая надёжная, но старые устройства не подключатся' ]
	],

	ssidLen(s) {
		return new TextEncoder().encode(s).length;
	},

	/* ---------- Интернет ---------- */
	wanSection() {
		return uci.get('network', 'wan') ? 'wan' : null;
	},

	wanStatus() {
		return L.resolveDefault(callIfaceStatus('wan'), {});
	},

	/* Вставлен ли кабель провайдера: смотрим carrier у устройства wan */
	wanCable() {
		return this.wanStatus().then(st => {
			const dev = st.device || uci.get('network', 'wan', 'device') || 'wan';
			return L.resolveDefault(callDevStatus(dev.replace(/^pppoe-/, '')), {}).then(d => ({ carrier: d.carrier, speed: d.speed, dev: dev, st: st }));
		});
	},

	/* Есть ли интернет: ping по имени — заодно проверяет DNS */
	ping(host) {
		return L.resolveDefault(fs.exec('/bin/ping', [ '-c', '1', '-W', '3', host || 'ya.ru' ]), { code: 1 }).then(r => r.code === 0);
	},

	/* Применить сохранённые изменения без отката и без перезагрузки страницы */
	applyNow() {
		return uci.save().then(() => request.request(L.url('admin/uci/apply_unchecked'), {
			method: 'post',
			query: { sid: L.env.sessionid, token: L.env.token }
		})).then(r => {
			if (r.status != 204 && r.status != 200)
				throw new Error('Роутер не принял настройки (код ' + r.status + ').');
			return new Promise(res => setTimeout(res, 3000));
		}).then(() => uci.unload([ 'network', 'wireless', 'system', 'dhcp', 'firewall', 'luci' ]));
	},

	/* Wi-Fi в порядке: каждый включённый радиомодуль поднялся, у каждой включённой сети есть интерфейс */
	/* needOne: хотя бы одна сеть должна реально работать — иначе «всё выключено» сочтётся за порядок */
	wifiHealthy(needOne) {
		return callWifiStatus().then(st => {
			const radios = Object.keys(st || {});
			if (!radios.length) return true;
			let live = 0;
			const ok = radios.every(r => {
				const x = st[r];
				if (x.disabled || x.config?.disabled) return true;
				if (!x.up || x.pending) return false;
				return (x.interfaces || []).every(i => {
					if (i.config?.disabled) return true;
					if (i.ifname) live++;
					return !!i.ifname;
				});
			});
			return ok && (!needOne || live > 0);
		});
	},

	/* Применить с защитой, как «Применить с проверкой» в LuCI, только умнее:
	 * роутер сам вернёт прежние настройки через ~90 с, если страница не подтвердит, что всё работает.
	 * Подтверждаем, только когда check() вернул true (например, Wi-Fi поднялся).
	 * Если связь пропала (вы были на Wi-Fi, а он не поднялся) — подтвердить некому, и откат случится сам. */
	applySafe(check, say) {
		const rb = (+L.env.apply_rollback || 90) * 1000, hold = (+L.env.apply_holdoff || 4) * 1000;
		const sleep = ms => new Promise(r => setTimeout(r, ms));
		say = say || (() => {});
		let tok = null, deadline = 0;

		return uci.save().then(() => request.request(L.url('admin/uci/apply_rollback'), {
			method: 'post', query: { sid: L.env.sessionid, token: L.env.token }
		})).then(r => {
			if (r.status == 204) return { ok: true, nothing: true };
			if (r.status != 200) throw new Error('Роутер не принял настройки (код ' + r.status + ').');
			try { tok = r.json(); } catch (e) {}
			deadline = Date.now() + rb;
			say('Применяем и проверяем, что всё работает…');

			const loop = () => {
				const left = Math.max(0, Math.round((deadline - Date.now()) / 1000));
				if (Date.now() > deadline - 4000) return { ok: false };
				return Promise.resolve(check ? check() : true).catch(() => false).then(good => {
					if (!good) { say('Ждём, пока всё запустится… (осталось ' + left + ' с, потом роутер вернёт прежние настройки)'); return sleep(3000).then(loop); }
					return request.request(L.url('admin/uci/confirm'), { method: 'post', timeout: 5000, query: tok || {} })
						.then(c => (c.status == 200 || c.status == 204) ? { ok: true } : sleep(2000).then(loop), () => sleep(2000).then(loop));
				});
			};
			return sleep(hold).then(loop);
		}).then(res => {
			if (res.ok) return res;
			say('Не заработало — роутер возвращает прежние настройки…');
			return sleep(Math.max(0, deadline - Date.now()) + 8000).then(() => res);
		}).finally(() => uci.unload([ 'network', 'wireless', 'system', 'dhcp', 'firewall', 'luci' ]));
	},

	/* Окно с ходом применения; вернёт результат applySafe */
	applyWithDialog(check, title) {
		const text = E('span', {}, [ 'Сохраняем…' ]);
		ui.showModal(title || 'Применяем настройки', [
			E('div', { 'style': 'display:flex;gap:12px;align-items:center;padding:6px 0' }, [ E('span', { 'class': 'spinning', 'style': 'min-width:20px;min-height:20px' }), text ])
		]);
		return this.applySafe(check, t => { text.textContent = t; }).then(res => {
			ui.hideModal();
			return res;
		}, e => { ui.hideModal(); throw e; });
	},

	/* Подождать, пока условие станет истинным (опрос раз в 2 с) */
	waitFor(fn, seconds) {
		const until = Date.now() + seconds * 1000;
		const step = () => Promise.resolve(fn()).then(ok => {
			if (ok) return true;
			if (Date.now() > until) return false;
			return new Promise(r => setTimeout(r, 2000)).then(step);
		}, () => Date.now() > until ? false : new Promise(r => setTimeout(r, 2000)).then(step));
		return step();
	},

	addIcons(o) { Object.assign(PATHS, o); },

	/* ---------- Устройства: подписи, пауза, расписание (конфиг bobr_guard) ---------- */
	guardId(mac) { return 'd_' + String(mac).replace(/[^0-9a-f]/gi, '').toLowerCase(); },

	guardDev(mac) { return uci.get('bobr_guard', this.guardId(mac)) || null; },

	guardEnsure(mac) {
		const id = this.guardId(mac);
		if (!uci.get('bobr_guard', id)) { uci.add('bobr_guard', 'device', id); uci.set('bobr_guard', id, 'mac', String(mac).toUpperCase()); }
		return id;
	},

	/* Как в /usr/libexec/bobr-guard: окно может переходить через полночь, days — дни недели 1..7 */
	inWindow(from, to, days, at) {
		const d = at || new Date(), num = v => +String(v || '').replace(/\D/g, '') || 0;
		const hm = d.getHours() * 100 + d.getMinutes(), f = num(from), t = num(to);
		let dow = d.getDay() || 7;
		if (f == t) return false;
		if (f < t) { if (hm < f || hm >= t) return false; }
		else if (hm < f) { if (hm >= t) return false; dow = dow == 1 ? 7 : dow - 1; }
		const list = [].concat(days || []).join(' ').split(/\s+/).filter(x => x);
		return !list.length || list.includes(String(dow));
	},

	/* null — ограничений нет; { why: 'pause', until } или { why: 'sched', on } */
	guardBlock(mac) {
		const g = this.guardDev(mac);
		if (!g) return null;
		if (+g.pause_until > Date.now() / 1000) return { why: 'pause', until: +g.pause_until };
		if (g.sched == '1' && this.inWindow(g.off, g.on, g.days)) return { why: 'sched', on: g.on };
		return null;
	},

	/* «Новое» устройство: впервые замечено этим браузером за последние сутки */
	isNew(mac) {
		let seen = null;
		const now = Date.now();
		try { seen = JSON.parse(localStorage.getItem('bobr-seen') || 'null'); } catch (e) {}
		seen = seen || { _init: now };
		if (!seen[mac]) {
			seen[mac] = now - seen._init < 120000 ? 1 : now;   /* всё, что было в сети при первом открытии, — не новое */
			try { localStorage.setItem('bobr-seen', JSON.stringify(seen)); } catch (e) {}
		}
		return seen[mac] > 1 && now - seen[mac] < 86400000;
	},

	/* Пароль, который легко продиктовать: «sosna-7342» */
	easyPassword() {
		const w = [ 'sosna', 'luna', 'bobr', 'reka', 'klen', 'zima', 'leto', 'more', 'gora', 'lisa', 'kedr', 'vega', 'oblako', 'tigr', 'sova', 'mayak' ];
		const r = n => { const a = new Uint32Array(1); crypto.getRandomValues(a); return a[0] % n; };
		return w[r(w.length)] + '-' + w[r(w.length)] + '-' + (1000 + r(9000));
	},

	/* Запустить /usr/libexec/bobr-guard и разобрать JSON-ответ (null — не вышло) */
	guardExec(args) {
		return L.resolveDefault(fs.exec('/usr/libexec/bobr-guard', args), null).then(r => {
			try { return r && r.code === 0 ? JSON.parse(r.stdout) : null; } catch (e) { return null; }
		});
	},

	hhmm(epoch) { const d = new Date(epoch * 1000); return d.getHours() + ':' + ('0' + d.getMinutes()).slice(-2); },

	plural(n, one, few, many) {
		const m10 = n % 10, m100 = n % 100;
		return n + ' ' + (m10 == 1 && m100 != 11 ? one : m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14) ? few : many);
	},

	/* Уровень сигнала словами: -55 дБм и сильнее — отличный и т. д. */
	signalWord(dbm) {
		return dbm >= -55 ? 'отличный сигнал' : dbm >= -67 ? 'хороший сигнал' : dbm >= -75 ? 'средний сигнал' : 'слабый сигнал';
	},

	uptime(sec) {
		sec = +sec || 0;
		const d = Math.floor(sec / 86400), h = Math.floor(sec / 3600) % 24, m = Math.floor(sec / 60) % 60;
		return (d ? d + ' д ' : '') + (d || h ? h + ' ч ' : '') + m + ' мин';
	}
});
