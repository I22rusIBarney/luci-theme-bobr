'use strict';
'require view';
'require uci';
'require ui';
'require poll';
'require bobr.common as bk';

/* «Интернет» в духе Keenetic: состояние подключения сверху, способ подключения ниже. */

return view.extend({
	load() {
		return uci.load('network').then(() => Promise.all([ null, bk.wanCable() ]));
	},

	render(data) {
		const wan = bk.wanSection();
		if (!wan)
			return bk.page('Интернет', '', [ bk.card('globe', 'Порт «Интернет» не найден', 'Настройте подключение в расширенном режиме.', []) ]);

		this.stateBox = E('div');
		this.paint(data[1]);
		poll.add(() => bk.wanCable().then(c => this.paint(c)), 5);

		const proto = uci.get('network', wan, 'proto');
		const known = [ 'dhcp', 'pppoe', 'static' ].includes(proto);
		const f = this.f = {
			user: bk.input(uci.get('network', wan, 'username'), 'логин из договора'),
			pass: bk.password(uci.get('network', wan, 'password'), 'пароль из договора'),
			ip: bk.input(uci.get('network', wan, 'ipaddr'), '10.0.0.10'),
			mask: bk.input(uci.get('network', wan, 'netmask') || '255.255.255.0'),
			gw: bk.input(uci.get('network', wan, 'gateway'), '10.0.0.1'),
			dns: bk.input([].concat(uci.get('network', wan, 'dns') || []).join(' '), '77.88.8.8 8.8.8.8')
		};
		const ppp = E('div', { 'class': 'bk-grid' }, [ bk.field('Логин', f.user), bk.field('Пароль', f.pass) ]);
		const stat = E('div', { 'class': 'bk-grid' }, [ bk.field('IP-адрес', f.ip), bk.field('Маска', f.mask), bk.field('Шлюз', f.gw), bk.field('DNS-серверы', f.dns, 'Через пробел, можно пусто') ]);
		f.proto = bk.options([
			[ 'dhcp', 'Автоматически', 'Просто кабель, без логина' ],
			[ 'pppoe', 'Логин и пароль', 'PPPoE, данные из договора' ],
			[ 'static', 'Вручную', 'IP-адрес, маска и шлюз от провайдера' ]
		], known ? proto : 'dhcp', v => {
			ppp.style.display = v == 'pppoe' ? '' : 'none';
			stat.style.display = v == 'static' ? '' : 'none';
		});

		this.err = E('p', { 'class': 'bk-err' });
		const save = E('button', { 'class': 'bk-btn primary', 'type': 'button', 'click': ui.createHandlerFn(this, 'save', wan) }, [ 'Сохранить' ]);

		return bk.page('Интернет', '', [
			bk.card('globe', 'Состояние', '', [ this.stateBox ]),
			bk.card('cable', 'Способ подключения', known ? 'Как вас подключает провайдер.' : 'Сейчас настроено особое подключение (' + proto + ') — его лучше менять в расширенном режиме.', [ f.proto, ppp, stat ]),
			this.err,
			E('div', { 'class': 'bk-actions' }, [ E('a', { 'class': 'bk-more', 'href': L.url('admin/network/network') }, [ 'Расширенные настройки подключений' ]), E('div', { 'class': 'bk-right' }, [ save ]) ])
		]);
	},

	paint(c) {
		const st = c.st || {};
		const ip = (st['ipv4-address'] || [])[0];
		const gw = (st.route || []).find(r => r.target == '0.0.0.0')?.nexthop;
		const dns = (st['dns-server'] || []).join(', ');
		this.stateBox.innerHTML = '';
		this.stateBox.appendChild(c.carrier === false
			? bk.status('err', 'Кабель провайдера не подключён', 'Вставьте кабель в порт «Интернет» (WAN).')
			: st.up && ip ? bk.status('ok', 'Подключено к интернету', 'Без перерыва ' + bk.uptime(st.uptime))
			: bk.status('wait', 'Подключаемся…', 'Если это долго не меняется — проверьте способ подключения ниже.'));
		if (st.up && ip)
			this.stateBox.appendChild(E('div', { 'style': 'margin-top:14px' }, [ bk.kv([
				[ 'IP-адрес', ip.address + '/' + ip.mask ], [ 'Шлюз провайдера', gw ], [ 'DNS-серверы', dns ],
				[ 'Порт', c.speed ? c.speed.replace(/F$/, '').replace(/H$/, ' полудуплекс') + ' Мбит/с' : null ]
			]) ]));
	},

	save(wan) {
		const f = this.f, ip4 = /^(\d{1,3}\.){3}\d{1,3}$/, p = f.proto.value;
		if (p == 'pppoe' && !f.user.value.trim()) return void (this.err.textContent = 'Укажите логин из договора.');
		if (p == 'static' && !(ip4.test(f.ip.value.trim()) && ip4.test(f.mask.value.trim()) && ip4.test(f.gw.value.trim())))
			return void (this.err.textContent = 'Проверьте IP-адрес, маску и шлюз.');
		this.err.textContent = '';

		uci.set('network', wan, 'proto', p);
		[ 'username', 'password', 'ipaddr', 'netmask', 'gateway', 'dns' ].forEach(o => uci.unset('network', wan, o));
		if (p == 'pppoe') {
			uci.set('network', wan, 'username', f.user.value.trim());
			uci.set('network', wan, 'password', f.pass.input.value);
		}
		else if (p == 'static') {
			uci.set('network', wan, 'ipaddr', f.ip.value.trim());
			uci.set('network', wan, 'netmask', f.mask.value.trim());
			uci.set('network', wan, 'gateway', f.gw.value.trim());
			const dns = f.dns.value.trim().split(/[\s,;]+/).filter(x => x);
			if (dns.length) uci.set('network', wan, 'dns', dns);
		}
		return bk.applyWithDialog(null, 'Применяем настройки интернета').then(() => {
			ui.addNotification(null, E('p', {}, [ 'Сохранено. Подключение перезапускается — состояние обновится через несколько секунд.' ]), 'info');
			return uci.load('network');
		}).catch(e => { this.err.textContent = e.message; });
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
