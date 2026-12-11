'use strict';
'require view';
'require uci';
'require ui';
'require rpc';
'require bobr.common as bk';

/* Мастер быстрой настройки темы «Бобр» — по мотивам NetFriend в Keenetic.
 * Шаги: приветствие → пароль → часовой пояс → интернет → проверка связи → Wi-Fi → итог.
 * Интернет применяется на шаге проверки, остальное — в конце; страница не перезагружается. */

const callSetPassword = rpc.declare({ object: 'luci', method: 'setPassword', params: [ 'username', 'password' ], expect: { result: false } });
const callBoard = rpc.declare({ object: 'system', method: 'board', expect: { '': {} } });

const STEPS = [ 'Пароль', 'Часовой пояс', 'Интернет', 'Проверка', 'Wi-Fi', 'Готово' ];

const CSS = `
.bw-wrap { max-width: 640px; }
.bw-steps { display: flex; gap: 6px; margin: 0 0 22px; }
.bw-steps i { flex: 1; height: 4px; border-radius: 4px; background: var(--l); transition: background .3s; }
.bw-steps i.on { background: var(--a); }
.bw-stepname { color: var(--m); font-size: 13px; margin: 0 0 4px; font-weight: 550; letter-spacing: .02em; }
.bw-hero { text-align: center; padding: 34px 24px 28px; }
.bw-hero .bw-logo { width: 72px; height: 72px; border-radius: 22px; margin: 0 auto 18px; background: linear-gradient(135deg, var(--a), #6aa1ff); color: #fff; display: flex; align-items: center; justify-content: center; box-shadow: 0 10px 30px color-mix(in srgb, var(--a) 35%, transparent); }
.bw-hero .bw-logo .bk-ico { width: 38px; height: 38px; stroke-width: 2; }
.bw-hero h2 { font-size: 26px; margin: 0 0 8px; border: 0; padding: 0; }
.bw-hero p { color: var(--m); margin: 0 auto 24px; max-width: 480px; line-height: 1.55; font-size: 15px; }
.bw-hero { display: block; }
.bw-hero .bk-btn { min-width: 260px; }
.bw-body { display: grid; gap: 16px; }
.bw-summary { background: var(--chip); border-radius: 14px; padding: 16px 18px; }
.bw-summary .bk-kv > div:nth-child(even) { font-weight: 600; font-family: var(--b-mono, ui-monospace, Menlo, monospace); }
`;

return view.extend({
	load() {
		return Promise.all([ uci.load('network'), uci.load('wireless'), uci.load('system'), uci.load('luci'), L.resolveDefault(callBoard(), {}) ]);
	},

	render(data) {
		this.board = data[4] || {};
		this.st = this.initialState();
		this.root = E('div', { 'class': 'bk bw-wrap' }, [ bk.style(), E('style', {}, [ CSS ]) ]);
		this.stage = E('div');
		this.root.appendChild(this.stage);
		this.go(-1);
		return this.root;
	},

	initialState() {
		const wan = bk.wanSection();
		const r = bk.radios();
		const first = r.find(x => x.iface)?.iface || {};
		const ssids = r.map(x => x.iface?.ssid).filter(s => s);
		const sys = uci.sections('system', 'system')[0] || {};
		let zone = bk.ZONES.find(z => z[0] == sys.zonename && z[0] != 'UTC');
		if (!zone) {
			let br = null;
			try { br = Intl.DateTimeFormat().resolvedOptions().timeZone; } catch (e) {}
			const off = -new Date().getTimezoneOffset() / 60;
			zone = bk.ZONES.find(z => z[0] == br) || bk.ZONES.find(z => z[3] == off) || bk.ZONES[1];
		}
		const enc = first.encryption || 'psk2';
		return {
			pass: '', noPass: !!window.bobrNoPass,
			zone: zone[0],
			wan: wan,
			proto: [ 'dhcp', 'pppoe', 'static' ].includes(uci.get('network', wan, 'proto')) ? uci.get('network', wan, 'proto') : 'dhcp',
			pppUser: uci.get('network', wan, 'username') || '', pppPass: uci.get('network', wan, 'password') || '',
			ip: uci.get('network', wan, 'ipaddr') || '', mask: uci.get('network', wan, 'netmask') || '255.255.255.0',
			gw: uci.get('network', wan, 'gateway') || '', dns: [].concat(uci.get('network', wan, 'dns') || []).join(' '),
			ssid: first.ssid || ('Bobr-' + Math.random().toString(16).slice(2, 6).toUpperCase()),
			key: first.key || '',
			split: new Set(ssids).size > 1,
			ssid5: r.find(x => x.band == '5 ГГц')?.iface?.ssid || '',
			enc: bk.SECURITY.some(s => s[0] == enc) ? enc : 'psk2',
			radios: r,
			online: null
		};
	},

	/* ---------- Каркас шага ---------- */
	go(n) {
		this.step = n;
		this.stage.innerHTML = '';
		if (this.poller) { clearInterval(this.poller); this.poller = null; }
		const build = [ this.sPassword, this.sZone, this.sInternet, this.sCheck, this.sWifi, this.sDone ][n];
		if (n < 0) return this.stage.appendChild(this.sWelcome());

		this.err = E('p', { 'class': 'bk-err' });
		const frame = E('div', {}, [
			E('div', { 'class': 'bw-steps' }, STEPS.map((s, i) => E('i', { 'class': i <= n ? 'on' : '' }))),
			E('p', { 'class': 'bw-stepname' }, [ 'Шаг ' + (n + 1) + ' из ' + STEPS.length + ' · ' + STEPS[n] ])
		]);
		frame.appendChild(build.call(this));
		this.stage.appendChild(frame);
		window.scrollTo(0, 0);
	},

	nav(onNext, nextLabel, opts) {
		opts = opts || {};
		const next = E('button', { 'class': 'bk-btn primary', 'type': 'button' }, [ nextLabel || 'Далее' ]);
		next.addEventListener('click', ui.createHandlerFn(this, () => {
			this.err.textContent = '';
			return Promise.resolve(onNext()).catch(e => { this.err.textContent = e.message || String(e); });
		}));
		const back = opts.noBack ? '' : E('button', { 'class': 'bk-btn link', 'type': 'button', 'click': () => this.go(this.step - 1) }, [ '← Назад' ]);
		this.nextBtn = next;
		return E('div', {}, [ this.err, E('div', { 'class': 'bk-actions' }, [ back, E('div', { 'class': 'bk-right' }, [ opts.extra || '', next ]) ]) ]);
	},

	/* ---------- 0. Приветствие ---------- */
	sWelcome() {
		const model = this.board.model || 'роутер';
		const start = E('button', { 'class': 'bk-btn primary', 'type': 'button', 'click': () => this.go(0) }, [ 'Начать быструю настройку' ]);
		const skip = E('button', { 'class': 'bk-btn link', 'type': 'button', 'click': ui.createHandlerFn(this, 'skip') }, [ 'Настрою сам, в обычном интерфейсе' ]);
		return E('div', { 'class': 'bk-card bw-hero' }, [
			E('div', { 'class': 'bw-logo' }, [ bk.ico('wifi') ]),
			E('h2', {}, [ 'Добро пожаловать' ]),
			E('p', {}, [ 'Настроим ' + model + ' за пару минут: пароль, интернет и Wi-Fi. Ничего технического — только то, что нужно для работы.' ]),
			start, E('div', { 'style': 'margin-top:10px' }, [ skip ])
		]);
	},

	skip() {
		this.markDone();
		return bk.applyNow().then(() => { location.href = L.url('admin/status/dashboard'); });
	},

	markDone() {
		if (!uci.get('luci', 'bobr')) uci.add('luci', 'bobr', 'bobr');
		uci.set('luci', 'bobr', 'wizard', '1');
	},

	/* ---------- 1. Пароль ---------- */
	sPassword() {
		const st = this.st;
		const p1 = bk.password(st.pass, 'не меньше 8 символов', true), p2 = bk.password(st.pass, 'ещё раз');
		const keep = st.noPass ? null : bk.check('Оставить текущий пароль', !st.pass);
		const box = E('div', { 'class': 'bk-grid' }, [ bk.field('Пароль', p1), bk.field('Повторите пароль', p2) ]);
		if (keep) {
			const sync = () => { box.style.display = keep.box.checked ? 'none' : ''; };
			keep.box.addEventListener('change', sync); sync();
		}
		return bk.card('lock', 'Пароль администратора', 'Им вы будете входить в настройки роутера. Это не пароль от Wi-Fi.', [
			st.noPass ? bk.status('err', 'Сейчас пароля нет', 'Любой, кто подключится к вашей сети, может открыть настройки.') : '',
			keep || '', box,
			this.nav(() => {
				if (keep && keep.box.checked) { st.pass = ''; return this.go(1); }
				const v = p1.input.value;
				if (v.length < 8) throw new Error('Пароль должен быть не короче 8 символов.');
				if (v != p2.input.value) throw new Error('Пароли не совпадают.');
				st.pass = v;
				this.go(1);
			}, 'Далее', { noBack: false })
		]);
	},

	/* ---------- 2. Часовой пояс ---------- */
	sZone() {
		const sel = bk.select(bk.ZONES.map(z => [ z[0], z[2] + (z[0] == 'UTC' ? ' (UTC)' : ' (UTC+' + z[3] + ')') ]), this.st.zone);
		return bk.card('clock', 'Часовой пояс', 'Чтобы время в журнале и расписаниях совпадало с вашим. Определили по вашему устройству.', [
			bk.field('Город', sel),
			this.nav(() => { this.st.zone = sel.value; this.go(2); })
		]);
	},

	/* ---------- 3. Интернет ---------- */
	sInternet() {
		const st = this.st;
		if (!st.wan)
			return bk.card('globe', 'Подключение к интернету', '', [ bk.status('err', 'Порт «Интернет» не найден', 'Этот шаг пропускаем.'), this.nav(() => this.go(4)) ]);

		const cable = E('div', {}, [ bk.status('wait', 'Проверяем кабель провайдера…') ]);
		const paintCable = () => bk.wanCable().then(c => {
			cable.innerHTML = '';
			cable.appendChild(c.carrier === false
				? bk.status('err', 'Кабель провайдера не подключён', 'Вставьте кабель из подъезда или от оптического терминала в порт «Интернет» (WAN).')
				: bk.status('ok', 'Кабель провайдера подключён', c.speed ? 'Скорость порта: ' + c.speed.replace(/F$/, '').replace(/H$/, ' (полудуплекс)') + ' Мбит/с' : ''));
		});
		paintCable();
		this.poller = setInterval(paintCable, 3000);

		const f = {
			user: bk.input(st.pppUser, 'логин из договора'), pass: bk.password(st.pppPass, 'пароль из договора'),
			ip: bk.input(st.ip, '10.0.0.10'), mask: bk.input(st.mask), gw: bk.input(st.gw, '10.0.0.1'), dns: bk.input(st.dns, '77.88.8.8 8.8.8.8')
		};
		const ppp = E('div', { 'class': 'bk-grid' }, [ bk.field('Логин', f.user), bk.field('Пароль', f.pass) ]);
		const stat = E('div', { 'class': 'bk-grid' }, [ bk.field('IP-адрес', f.ip), bk.field('Маска', f.mask), bk.field('Шлюз', f.gw), bk.field('DNS-серверы', f.dns, 'Через пробел, можно пусто') ]);
		const opts = bk.options([
			[ 'dhcp', 'Автоматически', 'Просто кабель, без логина. Подходит большинству' ],
			[ 'pppoe', 'Логин и пароль', 'PPPoE: логин и пароль указаны в договоре' ],
			[ 'static', 'Вручную', 'Провайдер выдал IP-адрес, маску и шлюз' ]
		], st.proto, v => {
			ppp.style.display = v == 'pppoe' ? '' : 'none';
			stat.style.display = v == 'static' ? '' : 'none';
		});

		return bk.card('globe', 'Подключение к интернету', 'Как вас подключает провайдер? Если не знаете — выбирайте «Автоматически».', [
			cable, opts, ppp, stat,
			this.nav(() => {
				const ip4 = /^(\d{1,3}\.){3}\d{1,3}$/;
				st.proto = opts.value;
				st.pppUser = f.user.value.trim(); st.pppPass = f.pass.input.value;
				st.ip = f.ip.value.trim(); st.mask = f.mask.value.trim(); st.gw = f.gw.value.trim(); st.dns = f.dns.value.trim();
				if (st.proto == 'pppoe' && !st.pppUser) throw new Error('Укажите логин из договора.');
				if (st.proto == 'static' && !(ip4.test(st.ip) && ip4.test(st.mask) && ip4.test(st.gw))) throw new Error('Проверьте IP-адрес, маску и шлюз — нужны четыре числа через точку.');
				this.go(3);
			}, 'Подключиться')
		]);
	},

	writeInternet() {
		const st = this.st, w = st.wan;
		uci.set('network', w, 'proto', st.proto);
		[ 'username', 'password', 'ipaddr', 'netmask', 'gateway', 'dns' ].forEach(o => uci.unset('network', w, o));
		if (st.proto == 'pppoe') {
			uci.set('network', w, 'username', st.pppUser);
			uci.set('network', w, 'password', st.pppPass);
		}
		else if (st.proto == 'static') {
			uci.set('network', w, 'ipaddr', st.ip);
			uci.set('network', w, 'netmask', st.mask);
			uci.set('network', w, 'gateway', st.gw);
			const dns = st.dns.split(/[\s,;]+/).filter(x => x);
			if (dns.length) uci.set('network', w, 'dns', dns);
		}
		const z = bk.ZONES.find(x => x[0] == st.zone), sys = uci.sections('system', 'system')[0];
		if (z && sys) {
			uci.set('system', sys['.name'], 'zonename', z[0]);
			uci.set('system', sys['.name'], 'timezone', z[1]);
		}
	},

	/* ---------- 4. Проверка связи ---------- */
	sCheck() {
		const st = this.st;
		const box = E('div', { 'class': 'bw-body' });
		const line = (kind, t, s) => { box.appendChild(bk.status(kind, t, s)); return box.lastChild; };
		const card = bk.card('spark', 'Проверяем подключение', 'Применяем настройки и пробуем выйти в интернет. Обычно это занимает до минуты.', [ box, this.nav(() => this.go(4)) ]);
		this.nextBtn.disabled = true;

		const run = () => {
			box.innerHTML = '';
			const a = line('wait', 'Применяем настройки интернета…');
			return Promise.resolve(st.wan ? (this.writeInternet(), bk.applySafe(null)) : null).then(() => {
				a.replaceWith(bk.status('ok', 'Настройки применены'));
				const b = line('wait', 'Ждём ответа от провайдера…');
				return bk.waitFor(() => bk.wanStatus().then(s => s.up && (s['ipv4-address'] || []).length), 45).then(up => {
					return bk.wanStatus().then(s => {
						const ip = (s['ipv4-address'] || [])[0]?.address;
						b.replaceWith(up ? bk.status('ok', 'Провайдер выдал адрес', ip) : bk.status('err', 'Провайдер не отвечает',
							st.proto == 'pppoe' ? 'Проверьте логин и пароль из договора и кабель.' : 'Проверьте кабель или выберите другой способ подключения. Иногда провайдеру нужен звонок, чтобы привязать новый роутер.'));
						if (!up) return false;
						const c = line('wait', 'Проверяем доступ в интернет…');
						return bk.waitFor(() => bk.ping('ya.ru'), 20).then(ok => {
							c.replaceWith(ok ? bk.status('ok', 'Интернет работает') : bk.status('err', 'Адрес получен, но сайты не открываются', 'Возможно, провайдер ещё не открыл доступ. Можно продолжить и проверить позже.'));
							return ok;
						});
					});
				});
			}).then(ok => {
				st.online = ok;
				this.nextBtn.disabled = false;
				this.nextBtn.textContent = ok ? 'Далее' : 'Продолжить без интернета';
				if (!ok) {
					const again = E('button', { 'class': 'bk-btn', 'type': 'button' }, [ 'Проверить ещё раз' ]);
					again.addEventListener('click', ui.createHandlerFn(this, () => { again.remove(); return run(); }));
					box.appendChild(E('div', {}, [ again ]));
				}
			}).catch(e => { this.nextBtn.disabled = false; line('err', 'Не получилось применить настройки', e.message); });
		};
		setTimeout(run, 50);
		return card;
	},

	/* ---------- 5. Wi-Fi ---------- */
	sWifi() {
		const st = this.st, r = st.radios;
		if (!r.length)
			return bk.card('wifi', 'Wi-Fi', '', [ bk.status('err', 'Wi-Fi на этом роутере не найден'), this.nav(() => this.go(5)) ]);

		const ssid = bk.input(st.ssid), key = bk.password(st.key, 'не меньше 8 символов', true);
		const has5 = r.some(x => x.band == '5 ГГц') && r.length > 1;
		const split = bk.check('Сделать отдельную сеть для 5 ГГц', st.split);
		const ssid5 = bk.input(st.ssid5 || (st.ssid + '-5G'));
		const box5 = bk.field('Имя сети 5 ГГц', ssid5, 'Быстрая сеть рядом с роутером. Сеть 2,4 ГГц бьёт дальше и подходит умным устройствам.');
		const sync = () => { box5.style.display = split.box.checked ? '' : 'none'; };
		split.box.addEventListener('change', sync); sync();
		const sec = bk.options(bk.SECURITY.slice(0, 2), st.enc == 'sae' ? 'sae-mixed' : st.enc);

		return bk.card('wifi', 'Домашняя сеть Wi-Fi', 'Одно имя и пароль для ' + r.map(x => x.band).join(' и ') + ' — телефоны сами выберут лучший диапазон.', [
			E('div', { 'class': 'bk-grid' }, [ bk.field('Имя сети', ssid), bk.field('Пароль Wi-Fi', key) ]),
			has5 ? split : '', has5 ? box5 : '',
			bk.field('Защита', sec),
			this.nav(() => {
				const n = ssid.value.trim(), k = key.input.value;
				if (!n || bk.ssidLen(n) > 32) throw new Error('Имя сети: от 1 до 32 байт (русская буква — 2 байта).');
				if (k.length < 8 || k.length > 63) throw new Error('Пароль Wi-Fi: от 8 до 63 символов.');
				if (has5 && split.box.checked && (!ssid5.value.trim() || bk.ssidLen(ssid5.value.trim()) > 32)) throw new Error('Имя сети 5 ГГц: от 1 до 32 байт.');
				Object.assign(st, { ssid: n, key: k, split: has5 && split.box.checked, ssid5: ssid5.value.trim(), enc: sec.value });
				this.go(5);
			})
		]);
	},

	writeWifi() {
		const st = this.st;
		st.radios.forEach(r => {
			let sid = r.iface?.['.name'];
			if (!sid) {
				sid = uci.add('wireless', 'wifi-iface');
				uci.set('wireless', sid, 'device', r.name);
				uci.set('wireless', sid, 'network', 'lan');
				uci.set('wireless', sid, 'mode', 'ap');
			}
			uci.set('wireless', r.name, 'disabled', null);
			uci.set('wireless', r.name, 'country', 'RU');
			uci.set('wireless', sid, 'disabled', null);
			uci.set('wireless', sid, 'ssid', st.split && r.band == '5 ГГц' ? st.ssid5 : st.ssid);
			uci.set('wireless', sid, 'encryption', st.enc);
			uci.set('wireless', sid, 'key', st.key);
		});
	},

	/* ---------- 6. Итог ---------- */
	sDone() {
		const st = this.st;
		const rows = [
			[ 'Адрес настроек', location.host ],
			[ 'Логин', 'root' ],
			[ 'Пароль настроек', st.pass ? st.pass : 'без изменений' ],
			[ st.split ? 'Wi-Fi 2,4 ГГц' : 'Имя сети Wi-Fi', st.ssid ],
			st.split ? [ 'Wi-Fi 5 ГГц', st.ssid5 ] : null,
			[ 'Пароль Wi-Fi', st.key ],
			[ 'Интернет', st.online ? 'работает' : st.online === false ? 'не подключён' : '—' ]
		];
		const text = rows.filter(x => x).map(x => x[0] + ': ' + x[1]).join('\n');
		const copy = E('button', { 'class': 'bk-btn', 'type': 'button' }, [ 'Скопировать' ]);
		copy.addEventListener('click', () => {
			(navigator.clipboard ? navigator.clipboard.writeText(text) : Promise.reject()).then(() => { copy.textContent = 'Скопировано ✓'; }, () => { window.prompt('Скопируйте:', text); });
		});

		return bk.card('check', 'Почти готово', 'Сохраните эти данные — они понадобятся, чтобы подключать устройства и входить в настройки.', [
			E('div', { 'class': 'bw-summary' }, [ bk.kv(rows) ]),
			bk.status('info', 'Если вы подключены по Wi-Fi и имя сети или пароль поменялись,', 'связь на минуту пропадёт. Подключитесь к сети «' + st.ssid + '» заново и откройте ' + location.host + '.'),
			this.nav(() => this.finish(), 'Применить и завершить', { extra: copy })
		]);
	},

	finish() {
		const st = this.st;
		this.nextBtn.disabled = true;
		return (st.pass ? callSetPassword('root', st.pass).then(ok => { if (!ok) throw new Error('Пароль настроек не сохранился, попробуйте ещё раз.'); }) : Promise.resolve()).then(() => {
			return Promise.all([ uci.load('wireless'), uci.load('luci') ]);
		}).then(() => {
			st.radios = bk.radios();
			this.writeWifi();
			this.markDone();
			return bk.applyWithDialog(() => bk.wifiHealthy(true), 'Применяем настройки').catch(() => ({ ok: false }));
		}).then(res => {
			if (res && res.ok === false) {
				this.nextBtn.disabled = false;
				throw new Error('Wi-Fi не запустился с этими настройками, роутер вернул прежние. Вернитесь на шаг Wi-Fi и попробуйте другую защиту.');
			}
			this.stage.innerHTML = '';
			this.stage.appendChild(E('div', { 'class': 'bk-card bw-hero' }, [
				E('div', { 'class': 'bw-logo' }, [ bk.ico('check') ]),
				E('h2', {}, [ 'Роутер настроен' ]),
				E('p', {}, [ 'Всё работает. Изменить любые настройки можно в меню слева, а запустить мастер снова — в разделе «Управление».' ]),
				E('a', { 'class': 'bk-btn primary', 'href': L.url('admin/status/dashboard'), 'style': 'display:inline-block;text-decoration:none' }, [ 'Перейти к панели' ])
			]));
		}).catch(e => { this.nextBtn.disabled = false; throw e; });
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
