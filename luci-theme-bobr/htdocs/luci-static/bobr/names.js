/* Тема «Бобр»: понятные названия вместо технических терминов.
 * Ключ — исходная английская фраза LuCI, значение — как показывать по-русски.
 * Работает поверх обычного перевода: всё, чего здесь нет, переводится как раньше. */
(function() {
	var NAMES = {
		/* Wi-Fi */
		'SSID': 'Имя сети',
		'Network SSID': 'Имя сети',
		'<abbr title="Extended Service Set Identifier">ESSID</abbr>': 'Имя сети',
		'Hide <abbr title="Extended Service Set Identifier">ESSID</abbr>': 'Скрыть сеть',
		'BSSID': 'MAC точки доступа',
		'<abbr title="Basic Service Set Identifier">BSSID</abbr>': 'MAC точки доступа',
		'Encryption': 'Защита',
		'No Encryption': 'Без пароля',
		'open network': 'открытая сеть',
		'Key': 'Пароль',
		'Cipher': 'Алгоритм шифрования',
		'Master': 'Точка доступа',
		'Associations': 'Клиентов',
		'Associated Stations': 'Подключённые устройства',
		'Bitrate': 'Скорость',
		'Signal / Noise': 'Сигнал / шум',
		'RX Rate / TX Rate': 'Скорость приёма / отправки',
		'RX Rate': 'Приём',
		'TX Rate': 'Отправка',
		'Host': 'Устройство',
		'Disconnect': 'Отключить',
		'Width': 'Ширина канала',
		'Operating frequency': 'Частота и канал',
		'Tx-Power': 'Мощность сигнала',
		'Maximum transmit power': 'Мощность сигнала',
		'Country Code': 'Страна',
		'Wireless': 'Wi-Fi',
		'Wireless Overview': 'Сети Wi-Fi',
		'Wireless is disabled': 'Wi-Fi выключен',
		'Wireless network is disabled': 'Сеть выключена',
		'Wireless network is enabled': 'Сеть включена',
		'Edit wireless network': 'Настройки сети Wi-Fi',
		'Join Network': 'Подключиться к сети',
		'Find and join network': 'Найти сеть и подключиться',
		'WMM Mode': 'Режим WMM (приоритет мультимедиа)',

		/* DHCP и устройства */
		'Active DHCP Leases': 'Устройства, получившие адрес',
		'Active DHCPv6 Leases': 'Устройства, получившие адрес IPv6',
		'Hostname': 'Имя устройства',
		'Lease time remaining': 'Адрес выдан ещё на',
		'Static Lease': 'Закрепить адрес',
		'Set Static': 'Закрепить IP',
		'There are no active leases': 'Пока никто не получил адрес',
		'unlimited': 'бессрочно',
		'Static Leases': 'Закреплённые адреса',

		/* Интерфейсы и сеть */
		'Devices': 'Порты и адаптеры',
		'Global network options': 'Общие настройки сети',
		'DHCP and DNS': 'Раздача адресов и DNS',
		'DHCP client': 'Автоматически (DHCP)',
		'Static address': 'Вручную (статический адрес)',
		'Protocol': 'Тип подключения',
		'Routing': 'Маршруты',
		'Diagnostics': 'Проверка связи',

		/* Сведения об интерфейсе */
		'Carrier': 'Кабель',
		'Present': 'подключён',
		'Absent': 'не подключён',
		'RX': 'Получено',
		'TX': 'Отправлено',
		'Pkts.': 'пакетов',

		/* Система и статус */
		'Realtime Graphs': 'Графики',
		'Software': 'Пакеты',
		'Startup': 'Автозапуск',
		'Scheduled Tasks': 'Расписание задач',
		'Backup / Flash Firmware': 'Резервная копия и прошивка',
		'Router Password': 'Пароль роутера',
		'Uptime': 'Работает без перезагрузки',
		'Firmware Version': 'Версия прошивки',
		'Kernel Version': 'Версия ядра',
		'Local Time': 'Время на роутере',
		'Load Average': 'Нагрузка',
		'Target Platform': 'Платформа',

		/* Индикаторы на корпусе */
		'LED Configuration': 'Индикаторы',
		'<abbr title="Light Emitting Diode">LED</abbr> Configuration': 'Индикаторы на корпусе',
		'<abbr title="Light Emitting Diode">LED</abbr> Name': 'Индикатор',
		'Customizes the behaviour of the device <abbr title="Light Emitting Diode">LED</abbr>s if possible.': 'Что показывают лампочки на корпусе роутера. Можно выключить их на ночь или настроить мигание.',
		'Trigger': 'Когда горит',
		'Add LED action': 'Добавить правило',
		'Always off (kernel: none)': 'Не горит',
		'Always on (kernel: default-on)': 'Горит всегда',
		'Heartbeat interval (kernel: heartbeat)': 'Мигает в такт нагрузке',
		'Network device activity (kernel: netdev)': 'Мигает при работе сети',
		'Custom flash interval (kernel: timer)': 'Мигает с заданной частотой',
		'Default state': 'Включён по умолчанию',
		'Invert blinking': 'Обратное мигание',
		'Trigger Mode': 'Реагировать на',
		'Link On': 'Подключение кабеля',
		'Transmit': 'Отправку данных',
		'Receive': 'Приём данных',
		'On-State Delay': 'Горит, мс',
		'Off-State Delay': 'Не горит, мс'
	};

	/* ---------- Доводка текста прямо на странице ----------
	 * radio0/radio1 → «Wi-Fi 5 ГГц / 2,4 ГГц», скорости без технических MCS/NSS,
	 * адрес устройства без длинного IPv6, понятные названия индикаторов. */
	var BANDS = {};
	try { BANDS = JSON.parse(sessionStorage.getItem('bobr-bands') || '{}'); } catch (e) {}

	function bandOf(text) {
		var m = /(\d+[.,]\d+)\s*(?:ГГц|GHz)/.exec(text || '');
		if (m) {
			var f = parseFloat(m[1].replace(',', '.'));
			return f >= 5.9 ? '6 ГГц' : f >= 4.9 ? '5 ГГц' : '2,4 ГГц';
		}
		/* Радио выключено и частоты нет: смотрим стандарт «802.11ac/ax/n» → 5 ГГц, «802.11ax/b/g/n» → 2,4 ГГц */
		var s = /802\.11([a-z]+(?:\/[a-z]+)*)/i.exec(text || '');
		if (s) {
			var p = s[1].toLowerCase().split('/');
			if (p.indexOf('b') >= 0 || p.indexOf('g') >= 0) return '2,4 ГГц';
			if (p.indexOf('ac') >= 0 || p.indexOf('a') >= 0) return '5 ГГц';
		}
		return null;
	}

	/* Точный диапазон из настроек Wi-Fi (option band: 2g/5g/6g) — на страницах Wi-Fi и Панели */
	function loadBands() {
		if (!window.L || !L.require || !/wireless|status/.test(document.body.getAttribute('data-page') || ''))
			return;
		L.require('uci').then(function(uci) {
			return uci.load('wireless').then(function() {
				uci.sections('wireless', 'wifi-device').forEach(function(d) {
					var ch = +(d.channel || 0);
					var b = d.band == '6g' ? '6 ГГц' : (d.band == '5g' || ch > 14) ? '5 ГГц' : (d.band == '2g' || (ch > 0 && ch <= 14)) ? '2,4 ГГц' : null;
					if (b) BANDS[d['.name']] = b;
				});
				try { sessionStorage.setItem('bobr-bands', JSON.stringify(BANDS)); } catch (e) {}
				schedule();
			});
		}).catch(function() {});
	}

	var LED_COLORS = { blue: 'Синий', red: 'Красный', green: 'Зелёный', white: 'Белый', yellow: 'Жёлтый', amber: 'Жёлтый', orange: 'Оранжевый', purple: 'Фиолетовый' };
	var LED_FUNCS = { system: 'система', internet: 'интернет', wan: 'интернет', lan: 'локальная сеть', net: 'сеть', wlan: 'Wi-Fi', wifi: 'Wi-Fi', power: 'питание', status: 'состояние', usb: 'USB' };
	var LED_TRIG = { 'none': 'Не горит', 'default-on': 'Горит всегда', 'heartbeat': 'Мигает в такт нагрузке', 'timer': 'Мигает с заданной частотой', 'netdev': 'Мигает при работе сети' };

	function fixText(node) {
		var t = node.nodeValue, n = t, el = node.parentNode;
		if (!el || /^(SCRIPT|STYLE|TEXTAREA|OPTION)$/.test(el.nodeName)) return;

		var rm = /^\s*(radio\d+)\s*$/.exec(t);
		if (rm) {
			var box = el.closest('.ifacebox, .tr, .cbi-section-table-row');
			var b = BANDS[rm[1]] || (box ? bandOf(box.textContent) : null);
			if (b && BANDS[rm[1]] != b) {
				BANDS[rm[1]] = b;
				try { sessionStorage.setItem('bobr-bands', JSON.stringify(BANDS)); } catch (e) {}
			}
			b = b || BANDS[rm[1]];
			if (b) n = t.replace(rm[1], 'Wi-Fi ' + b);
		}
		else if (/MCS|NSS|GI/.test(t) && /(Мбит\/с|Mbit\/s|GI)/.test(t)) {
			/* LuCI 25.12 склеивает слова неразрывным пробелом: «Короткий\u00a0GI» — \s его тоже ловит */
			n = t.replace(/,\s*(?:HE-|VHT-|EHT-)?(?:MCS|NSS)\s*\d+/g, '').replace(/,?\s*(?:Короткий|Short)\s+GI/g, '');
		}
		else if (el.nodeName == 'STRONG' && el.parentNode && el.parentNode.nodeName == 'BIG' && /802\.11[a-z]+(?:\/[a-z]+)*\s*$/i.test(t)) {
			/* «Qualcomm Atheros IPQ8074 802.11ac/ax/n» → «Wi-Fi 5 ГГц — быстрая сеть рядом с роутером»; модель — во всплывающей подсказке */
			var hb = bandOf(t);
			if (hb) {
				el.title = t.trim();
				n = 'Wi-Fi ' + hb + (hb == '2,4 ГГц' ? ' — дальше бьёт, подходит для умных устройств' : ' — быстрее, лучше рядом с роутером');
			}
		}
		else if (/^\s*Master\s*$/.test(t)) {
			n = t.replace('Master', 'Точка доступа');
		}
		else if (/\(\d{1,3}(?:\.\d{1,3}){3},\s*[0-9a-f:]{6,}\)/i.test(t)) {
			n = t.replace(/,\s*[0-9a-f:]{6,}\)/i, ')');
		}
		else if (document.body.getAttribute('data-page') == 'admin-system-leds' && el.closest('.td')) {
			var lm = /^\s*([a-z]+):([a-z0-9_-]+)\s*$/i.exec(t);
			if (lm && LED_COLORS[lm[1].toLowerCase()])
				n = LED_COLORS[lm[1].toLowerCase()] + ' — ' + (LED_FUNCS[lm[2].toLowerCase()] || lm[2]);
			else if (Object.prototype.hasOwnProperty.call(LED_TRIG, t.trim()))
				n = LED_TRIG[t.trim()];
		}

		if (n !== t) node.nodeValue = n;
	}

	function sweep(root) {
		var w = document.createTreeWalker(root, NodeFilter.SHOW_TEXT, null), x;
		while ((x = w.nextNode())) fixText(x);
	}

	var pending = false;
	function schedule() {
		if (pending) return;
		pending = true;
		setTimeout(function() {
			pending = false;
			var mc = document.getElementById('maincontent');
			if (mc) sweep(mc);
		}, 60);
	}

	document.addEventListener('DOMContentLoaded', function() {
		var mc = document.getElementById('maincontent');
		if (!mc) return;
		new MutationObserver(schedule).observe(mc, { childList: true, subtree: true, characterData: true });
		schedule();
		loadBands();
	});

	/* Полоски памяти и хранилища: «286.10 MiB / 448.23 MiB (63%)» → «286 из 448 МБ (63%)», чтобы влезало на телефон */
	var U = { K: 'КБ', M: 'МБ', G: 'ГБ', T: 'ТБ' };
	var setAttr = Element.prototype.setAttribute;
	Element.prototype.setAttribute = function(name, value) {
		if (name == 'title' && this.classList && this.classList.contains('cbi-progressbar')) {
			var m = String(value).match(/^([\d.]+) ?([KMGT])iB \/ ([\d.]+) ?([KMGT])iB \((\d+)%\)$/);
			if (m) {
				var n = function(v) { v = +v; return (v >= 100 || v == Math.round(v) ? Math.round(v) : v.toFixed(1)).toString().replace('.', ','); };
				value = (m[2] == m[4] ? n(m[1]) : n(m[1]) + ' ' + U[m[2]]) + ' из ' + n(m[3]) + ' ' + U[m[4]] + ' (' + m[5] + '%)';
			}
		}
		return setAttr.call(this, name, value);
	};

	/* Время работы: в cbi.js формат «4h 48m 51s» зашит без перевода — показываем «4 ч 48 мин» */
	var fmt = String.prototype.format;
	if (typeof fmt == 'function') {
		String.prototype.format = function() {
			var r = fmt.apply(this, arguments);
			if (this == '%dh %dm %ds' || this == '%dd %dh %dm %ds') {
				var m = String(r).match(/^(?:(\d+)d )?(\d+)h (\d+)m \d+s$/);
				if (m) r = (m[1] ? m[1] + ' д ' : '') + m[2] + ' ч ' + m[3] + ' мин';
			}
			return r;
		};
	}

	var orig = window._;
	if (typeof orig != 'function')
		return;

	window._ = function(s, c) {
		if (c == null && typeof s == 'string') {
			var k = s.trim();
			if (Object.prototype.hasOwnProperty.call(NAMES, k))
				return NAMES[k];
		}
		return orig.apply(this, arguments);
	};
})();
