'use strict';
'require baseclass';
'require ui';
'require fs';

/* Тема «Бобр»: боковое меню с разделами, вкладки и строка «раздел › страница».
 * Основано на menu-bootstrap.js из luci-theme-bootstrap (Apache License 2.0). */

const ICONS = {
	status:     'M3 12h4l3-8 4 16 3-8h4',
	system:     'M12 15a3 3 0 1 0 0-6 3 3 0 0 0 0 6zM19.4 15a1.7 1.7 0 0 0 .3 1.8l.1.1a2 2 0 1 1-2.8 2.8l-.1-.1a1.7 1.7 0 0 0-1.8-.3 1.7 1.7 0 0 0-1 1.5V21a2 2 0 1 1-4 0v-.1a1.7 1.7 0 0 0-1.1-1.5 1.7 1.7 0 0 0-1.8.3l-.1.1a2 2 0 1 1-2.8-2.8l.1-.1a1.7 1.7 0 0 0 .3-1.8 1.7 1.7 0 0 0-1.5-1H3a2 2 0 1 1 0-4h.1a1.7 1.7 0 0 0 1.5-1.1 1.7 1.7 0 0 0-.3-1.8l-.1-.1a2 2 0 1 1 2.8-2.8l.1.1a1.7 1.7 0 0 0 1.8.3H9a1.7 1.7 0 0 0 1-1.5V3a2 2 0 1 1 4 0v.1a1.7 1.7 0 0 0 1 1.5 1.7 1.7 0 0 0 1.8-.3l.1-.1a2 2 0 1 1 2.8 2.8l-.1.1a1.7 1.7 0 0 0-.3 1.8V9a1.7 1.7 0 0 0 1.5 1H21a2 2 0 1 1 0 4h-.1a1.7 1.7 0 0 0-1.5 1z',
	network:    'M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M2 9a15 15 0 0 1 20 0M12 20h.01',
	services:   'M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM14 14h6v6h-6z',
	vpn:        'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6l8-3zM9 12l2 2 4-4',
	nas:        'M4 5h16v5H4zM4 14h16v5H4zM8 7.5h.01M8 16.5h.01',
	statistics: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
	control:    'M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zM12 6v6l4 2',
	docker:     'M3 13h18c-1 4-4.5 7-9 7s-8-3-9-7zM6 9h3v4H6zM10 9h3v4h-3zM10 5h3v4h-3zM14 9h3v4h-3z',
	bobr:       'M12 3l2.6 5.6 6.1.7-4.5 4.2 1.2 6L12 16.6 6.6 19.5l1.2-6-4.5-4.2 6.1-.7z',
	globe:      'M12 3a9 9 0 1 0 0 18 9 9 0 0 0 0-18zM3 12h18M12 3c2.5 2.5 3.8 5.5 3.8 9s-1.3 6.5-3.8 9c-2.5-2.5-3.8-5.5-3.8-9S9.5 5.5 12 3z',
	devices:    'M3 5h12v9H3zM1 18h16M18 8h4v11h-4zM20 16h.01',
	apps:       'M4 4h6v6H4zM14 4h6v6h-6zM4 14h6v6H4zM17 14v6M14 17h6',
	expert:     'M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6',
	_default:   'M4 6h16M4 12h16M4 18h10'
};

function icon(name, extra) {
	const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
	svg.setAttribute('viewBox', '0 0 24 24');
	svg.setAttribute('aria-hidden', 'true');
	svg.setAttribute('class', 'bobr-ico' + (extra ? ' ' + extra : ''));
	const p = document.createElementNS('http://www.w3.org/2000/svg', 'path');
	p.setAttribute('d', ICONS[name] || ICONS._default);
	svg.appendChild(p);
	return svg;
}

function chevron() {
	const svg = document.createElementNS('http://www.w3.org/2000/svg', 'svg');
	svg.setAttribute('viewBox', '0 0 24 24');
	svg.setAttribute('class', 'bobr-chev');
	const p = document.createElementNS('http://www.w3.org/2000/svg', 'path');
	p.setAttribute('d', 'M9 6l6 6-6 6');
	svg.appendChild(p);
	return svg;
}

/* Простое меню в духе Keenetic. Пункт показывается, только если такая страница есть на роутере. */
const SIMPLE = [
	{ title: 'Системный монитор', icon: 'status', path: 'status/dashboard' },
	{ title: 'Интернет', icon: 'globe', path: 'bobr/internet' },
	{ title: 'Мои сети и Wi-Fi', icon: 'network', path: 'bobr/wifi' },
	{ title: 'Список устройств', icon: 'devices', path: 'bobr/devices' },
	{ title: 'Приложения', icon: 'apps', apps: [ 'services', 'vpn', 'nas' ] },
	{ title: 'Управление', icon: 'system', pages: [
		[ 'Общие настройки', 'system/system' ],
		[ 'Пароль', 'system/admin' ],
		[ 'Обновление и резервная копия', 'system/flash' ],
		[ 'Пакеты', 'system/package-manager' ],
		[ 'Пакеты', 'system/opkg' ],
		[ 'Ночной режим', 'bobr/wifi', '#night' ],
		[ 'Мастер настройки', 'bobr/wizard' ],
		[ 'Обновление темы', 'bobr/update' ],
		[ 'Журнал', 'status/logs' ],
		[ 'Перезагрузка', 'system/reboot' ]
	] }
];

function isExpert() {
	try { return localStorage.getItem('bobr-expert') == '1'; } catch (e) { return false; }
}

const MODES = [ ['auto', 'Тема: авто'], ['light', 'Тема: светлая'], ['dark', 'Тема: тёмная'] ];

return baseclass.extend({
	__init__() {
		ui.menu.load().then(L.bind(this.render, this));
		this.bindMobile();
	},

	bindMobile() {
		const toggle = document.querySelector('#menutoggle'),
		      overlay = document.querySelector('#sidebar-overlay');
		const close = () => document.body.classList.remove('sidebar-open');

		if (toggle)
			toggle.addEventListener('click', () => document.body.classList.toggle('sidebar-open'));
		if (overlay)
			overlay.addEventListener('click', close);
		document.addEventListener('keydown', ev => { if (ev.key == 'Escape') close(); });
	},

	render(tree) {
		let node = tree;
		let url = '';

		const mode = this.findMode(tree);
		if (mode)
			this.renderSideMenu(mode.node, mode.node.name);

		if (L.env.dispatchpath.length >= 3) {
			for (let i = 0; i < 3 && node; i++) {
				node = node.children[L.env.dispatchpath[i]];
				url = url + (url ? '/' : '') + L.env.dispatchpath[i];
			}

			if (node)
				this.renderTabMenu(node, url);
		}
	},

	findMode(tree) {
		const children = ui.menu.getChildren(tree);
		let found = null;

		children.forEach((child, index) => {
			const isActive = L.env.requestpath.length
				? child.name === L.env.requestpath[0]
				: index === 0;
			if (isActive)
				found = { node: child };
		});

		return found;
	},

	lookup(modeNode, path) {
		let n = modeNode;
		path.split('/').forEach(seg => { n = n && n.children ? n.children[seg] : null; });
		return n || null;
	},

	/* Простое меню: разделы как у Keenetic, сложное — в режиме эксперта */
	renderSimple(modeNode, base, ul) {
		const here = L.env.requestpath.slice(1).join('/');
		let crumb = null;
		const link = (title, path, hash) => E('a', { 'href': L.url(base, path) + (hash || '') }, [ title ]);

		SIMPLE.forEach(item => {
			let pages = [];
			if (item.apps)
				item.apps.forEach(cat => {
					const c = modeNode.children?.[cat];
					if (c) ui.menu.getChildren(c).forEach(p => pages.push([ _(p.title), cat + '/' + p.name ]));
				});
			else if (item.pages)
				item.pages.forEach(([ t, path, hash ]) => { if (this.lookup(modeNode, path) && !pages.some(x => x[0] == t)) pages.push([ t, path, hash ]); });

			if (item.path) {
				if (!this.lookup(modeNode, item.path)) return;
				const active = here == item.path || here.indexOf(item.path + '/') == 0;
				if (active) crumb = [ null, item.title ];
				ul.appendChild(E('li', { 'class': 'side-cat' + (active ? ' active' : '') }, [
					E('a', { 'href': L.url(base, item.path), 'class': 'side-head' }, [ icon(item.icon), E('span', {}, [ item.title ]) ])
				]));
				return;
			}

			if (!pages.length && !item.apps) return;

			const activePage = pages.find(p => p[1] && !p[2] && (here == p[1] || here.indexOf(p[1] + '/') == 0));
			if (activePage) crumb = [ item.title, activePage[0] ];
			const li = E('li', { 'class': 'side-cat' + (activePage ? ' active open' : '') });
			const head = E('a', { 'href': '#', 'class': 'side-head' }, [ icon(item.icon), E('span', {}, [ item.title ]), chevron() ]);
			head.addEventListener('click', ev => {
				ev.preventDefault();
				const was = li.classList.contains('open');
				ul.querySelectorAll('.side-cat.open').forEach(o => o.classList.remove('open'));
				if (!was) li.classList.add('open');
			});
			const sub = E('ul', { 'class': 'side-sub' }, pages.map(p => E('li', { 'class': p == activePage ? 'active' : '' }, [ link(p[0], p[1], p[2]) ])));
			if (item.apps) {
				this.appsSub = sub;
				if (!pages.length) sub.appendChild(E('li', {}, [ E('a', { 'href': L.url(base, 'system/package-manager') }, [ 'Установить приложение…' ]) ]));
			}
			li.appendChild(head);
			li.appendChild(sub);
			ul.appendChild(li);
		});
		return crumb;
	},

	/* Раз в сутки спросить у роутера, есть ли новая версия темы; если есть — синяя точка у «Обновление темы» */
	markThemeUpdate(nav) {
		let st = null;
		try { st = JSON.parse(localStorage.getItem('bobr-upd') || 'null'); } catch (e) {}
		const paint = avail => {
			if (!avail) return;
			nav.querySelectorAll('a[href$="bobr/update"]').forEach(a => {
				a.appendChild(E('i', { 'class': 'bobr-upd-dot', 'title': 'Доступна новая версия темы' }));
				const cat = a.closest('.side-cat');
				if (cat) cat.querySelector('.side-head span')?.appendChild(E('i', { 'class': 'bobr-upd-dot' }));
			});
		};
		if (st && Date.now() - st.t < 86400000) return paint(st.avail);
		L.require('fs').then(fs => fs.exec('/usr/libexec/bobr-update', [ 'check' ])).then(r => {
			const d = JSON.parse(r.stdout || '{}');
			const c = Array.isArray(d.commits) ? d.commits : null;
			if (!c) return;
			const idx = d.installed ? c.findIndex(x => x.sha.indexOf(d.installed) == 0) : -1;
			const avail = idx < 0 || c.slice(0, idx).some(x => !(x.parents && x.parents.length > 1));
			try { localStorage.setItem('bobr-upd', JSON.stringify({ t: Date.now(), avail: avail })); } catch (e) {}
			paint(avail);
		}).catch(() => {});
	},

	renderSideMenu(modeNode, base) {
		const nav = document.querySelector('#sidemenu'),
		      bottom = document.querySelector('#sidebottom'),
		      crumbs = document.querySelector('#crumbs'),
		      path = L.env.dispatchpath;
		const ul = E('ul', { 'class': 'side-cats' });
		let logout = null, crumbCat = null, crumbPage = null;
		const expert = isExpert();
		logout = ui.menu.getChildren(modeNode).find(c => c.name == 'logout') || null;

		if (!expert) {
			const c = this.renderSimple(modeNode, base, ul);
			if (c) { crumbCat = c[0]; crumbPage = c[1]; }
		}

		(expert ? ui.menu.getChildren(modeNode) : []).forEach(cat => {
			if (cat.name == 'logout')
				return;

			const pages = ui.menu.getChildren(cat);
			const catActive = (path[1] == cat.name);
			const li = E('li', { 'class': 'side-cat' + (catActive ? ' active open' : '') });

			if (catActive)
				crumbCat = _(cat.title);

			if (pages.length) {
				const head = E('a', { 'href': '#', 'class': 'side-head' }, [ icon(cat.name), E('span', {}, [ _(cat.title) ]), chevron() ]);
				head.addEventListener('click', ev => {
					ev.preventDefault();
					const wasOpen = li.classList.contains('open');
					ul.querySelectorAll('.side-cat.open').forEach(o => o.classList.remove('open'));
					if (!wasOpen)
						li.classList.add('open');
				});

				const sub = E('ul', { 'class': 'side-sub' });
				pages.forEach(page => {
					const pageActive = catActive && path[2] == page.name;
					if (pageActive)
						crumbPage = _(page.title);
					sub.appendChild(E('li', { 'class': pageActive ? 'active' : '' }, [
						E('a', { 'href': L.url(base, cat.name, page.name) }, [ _(page.title) ])
					]));
				});

				li.appendChild(head);
				li.appendChild(sub);
			}
			else {
				li.appendChild(E('a', { 'href': L.url(base, cat.name), 'class': 'side-head' }, [ icon(cat.name), E('span', {}, [ _(cat.title) ]) ]));
			}

			ul.appendChild(li);
		});

		nav.appendChild(ul);
		this.markThemeUpdate(nav);

		/* быстрые ссылки: панель SSClash, если он установлен на роутере */
		ICONS._clash = 'M12 3l8 3v6c0 5-3.5 8-8 9-4.5-1-8-4-8-9V6l8-3zM9 12l2 2 4-4';
		ICONS._ext = 'M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5';
		L.resolveDefault(fs.stat('/etc/init.d/ssclash'), null).then(st => {
			if (!st) return;
			const url = '%s//%s:9091/settings'.format(location.protocol, location.hostname);
			if (this.appsSub) {
				this.appsSub.querySelectorAll('a[href$="package-manager"]').forEach(a => a.parentNode.remove());
				this.appsSub.appendChild(E('li', {}, [ E('a', { 'href': url, 'target': '_blank', 'rel': 'noopener' }, [ 'SSClash (VPN) ↗' ]) ]));
				return;
			}
			nav.appendChild(E('div', { 'class': 'side-label' }, [ 'Быстрый доступ' ]));
			nav.appendChild(E('a', {
				'class': 'side-head side-quick',
				'href': '%s//%s:9091/settings'.format(location.protocol, location.hostname),
				'target': '_blank',
				'rel': 'noopener'
			}, [ icon('_clash'), E('span', {}, [ 'SSClash' ]), icon('_ext', 'bobr-ext') ]));
		});

		/* переключатель темы и выход внизу меню */
		const modeBtn = E('button', { 'type': 'button', 'class': 'side-mode' });
		const paintMode = () => {
			const m = document.documentElement.getAttribute('data-theme-mode') || 'auto';
			const label = (MODES.find(x => x[0] == m) || MODES[0])[1];
			modeBtn.innerHTML = '';
			modeBtn.appendChild(icon('_mode', 'mode-' + m));
			modeBtn.appendChild(E('span', {}, [ label ]));
		};
		ICONS._mode = 'M12 3a9 9 0 1 0 9 9 7 7 0 0 1-9-9z';
		modeBtn.addEventListener('click', () => {
			const cur = document.documentElement.getAttribute('data-theme-mode') || 'auto';
			const next = MODES[(MODES.findIndex(x => x[0] == cur) + 1) % MODES.length][0];
			try { localStorage.setItem('bobr-theme', next); } catch (e) {}
			window.bobrApplyTheme && window.bobrApplyTheme();
			paintMode();
		});
		paintMode();

		/* Режим эксперта: полное меню LuCI со всеми техническими разделами */
		const expBtn = E('button', { 'type': 'button', 'class': 'side-mode side-expert' }, [ icon('expert'), E('span', {}, [ expert ? 'Режим эксперта: вкл' : 'Режим эксперта' ]) ]);
		expBtn.title = expert ? 'Вернуть простое меню' : 'Показать все технические разделы';
		expBtn.addEventListener('click', () => {
			try { localStorage.setItem('bobr-expert', expert ? '0' : '1'); } catch (e) {}
			location.reload();
		});
		bottom.appendChild(expBtn);
		bottom.appendChild(modeBtn);

		if (logout) {
			ICONS._logout = 'M15 4h3a2 2 0 0 1 2 2v12a2 2 0 0 1-2 2h-3M10 17l5-5-5-5M15 12H3';
			bottom.appendChild(E('a', { 'class': 'side-logout', 'href': L.url(base, logout.name) }, [ icon('_logout'), E('span', {}, [ _(logout.title) ]) ]));
		}

		/* строка «раздел › страница» в шапке */
		if (crumbs) {
			if (crumbCat)
				crumbs.appendChild(E('span', { 'class': 'crumb-cat' }, [ crumbCat ]));
			crumbs.appendChild(E('span', { 'class': 'crumb-page' }, [ crumbPage || crumbCat || document.title.replace(/ - LuCI$/, '') ]));
		}
	},

	renderTabMenu(tree, url, level) {
		const container = document.querySelector('#tabmenu');
		const ul = E('ul', { 'class': 'tabs' });
		const children = ui.menu.getChildren(tree);
		let activeNode = null;

		children.forEach(child => {
			const isActive = (L.env.dispatchpath[3 + (level || 0)] == child.name);
			const activeClass = isActive ? ' active' : '';
			const className = 'tabmenu-item-%s %s'.format(child.name, activeClass);

			ul.appendChild(E('li', { 'class': className }, [
				E('a', { 'href': L.url(url, child.name) }, [ _(child.title) ] )]));

			if (isActive)
				activeNode = child;
		});

		if (ul.children.length == 0)
			return E([]);

		container.appendChild(ul);
		container.style.display = '';

		if (activeNode)
			this.renderTabMenu(activeNode, url + '/' + activeNode.name, (level || 0) + 1);

		return ul;
	}
});
