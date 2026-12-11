#!/bin/sh
# Тема «Бобр» для LuCI (OpenWrt 23.05 – 25.12) + Панель в духе Keenetic + русский язык.
# Установка:  sh install-bobr-theme.sh        Откат на стандартную тему:  sh install-bobr-theme.sh --remove
# Без установки русского языка:  BOBR_NO_RU=1 sh install-bobr-theme.sh
set -e
if [ "$1" = "--remove" ]; then
  uci set luci.main.mediaurlbase=/luci-static/bootstrap; uci -q delete luci.themes.Bobr || true; uci commit luci
  rm -rf /usr/share/ucode/luci/template/themes/bobr /www/luci-static/bobr /www/luci-static/resources/menu-bobr.js \
         /www/luci-static/resources/view/bobr /www/luci-static/resources/bobr /usr/share/luci/menu.d/luci-app-bobr-dashboard.json \
         /usr/share/rpcd/acl.d/luci-app-bobr-dashboard.json /usr/libexec/bobr-update /etc/bobr-theme.sha /tmp/luci-*
  /etc/init.d/rpcd restart
  echo "Тема и Панель удалены, включена стандартная тема. Обновите страницу роутера."; exit 0
fi
[ -f /www/luci-static/bootstrap/cascade.css ] || { echo "Нет стандартной темы bootstrap: apk add luci-theme-bootstrap (на OpenWrt до 25.12: opkg install luci-theme-bootstrap)"; exit 1; }
mkdir -p /usr/share/ucode/luci/template/themes/bobr /www/luci-static/bobr /www/luci-static/resources/bobr /www/luci-static/resources/view/bobr /www/luci-static/resources/bobr /usr/share/luci/menu.d /usr/share/rpcd/acl.d /usr/libexec
cat > /usr/share/ucode/luci/template/themes/bobr/header.ut <<'BOBR_EOF'
{#
 Тема «Бобр» для LuCI (OpenWrt 23.05 – 25.12): боковое меню, карточки, светлая и тёмная версии.
 Основана на luci-theme-bootstrap (Apache License 2.0).
-#}
{%
	import { getuid, getspnam } from 'luci.core';
	const boardinfo = ubus.call('system', 'board');
	http.prepare_content('text/html; charset=UTF-8');
-%}
<!DOCTYPE html>
<html lang="{{ dispatcher.lang }}">
	<head>
		<meta charset="utf-8">
		<title>{{ striptags(`${boardinfo.hostname ?? '?'}${node ? ` - ${node.title}` : ''}`) }} - LuCI</title>
		<script type="text/javascript">
			(function() {
				var root = document.documentElement, mq = window.matchMedia('(prefers-color-scheme: dark)');
				window.bobrApplyTheme = function() {
					var m = 'auto';
					try { m = localStorage.getItem('bobr-theme') || 'auto'; } catch (e) {}
					root.setAttribute('data-theme-mode', m);
					root.setAttribute('data-darkmode', m == 'dark' || (m == 'auto' && mq.matches));
				};
				mq.addEventListener('change', window.bobrApplyTheme);
				window.bobrApplyTheme();
			})();
			{% if (getuid() == 0 && getspnam('root')?.pwdp === ''): %}window.bobrNoPass = true;{% endif %}
		</script>
		<meta name="viewport" content="width=device-width, initial-scale=1.0, viewport-fit=cover">
		<meta name="theme-color" content="#f2f4f8" media="(prefers-color-scheme: light)">
		<meta name="theme-color" content="#0e131a" media="(prefers-color-scheme: dark)">
		{# Приложение на экране «Домой»: иконка, название, запуск без панелей браузера #}
		<link rel="manifest" href="{{ media }}/manifest.json" crossorigin="use-credentials">
		<link rel="apple-touch-icon" href="{{ media }}/icon-180.png">
		<meta name="apple-mobile-web-app-capable" content="yes">
		<meta name="mobile-web-app-capable" content="yes">
		<meta name="apple-mobile-web-app-title" content="Роутер">
		<meta name="apple-mobile-web-app-status-bar-style" content="black-translucent">
		<link rel="stylesheet" href="{{ media }}/cascade.css">
		<link rel="icon" href="data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 32 32'%3E%3Crect width='32' height='32' rx='8' fill='%232a6df4'/%3E%3Cpath d='M9 19a7 7 0 0 1 14 0' stroke='white' stroke-width='2.4' fill='none' stroke-linecap='round'/%3E%3Ccircle cx='16' cy='20' r='2.2' fill='white'/%3E%3C/svg%3E">
		{% if (node?.css): %}
		<link rel="stylesheet" href="{{ resource }}/{{ node.css }}">
		{% endif %}
		{% if (css): %}
		<style title="text/css">{{ css }}</style>
		{% endif %}
		<script src="{{ dispatcher.build_url('admin/translations', dispatcher.lang) }}"></script>
		<script src="{{ resource }}/cbi.js"></script>
		<script src="{{ media }}/names.js"></script>
	</head>

	<body class="bobr lang_{{ dispatcher.lang }} {{ blank_page ? 'bobr-blank' : '' }} {{ entityencode(striptags(node?.title ?? ''), true) }}" data-page="{{ entityencode(join('-', ctx.request_path), true) }}">
		{% if (!blank_page): %}
		<aside id="sidebar">
			<a class="bobr-brand" href="/">
				<span class="bobr-logo"><svg viewBox="0 0 32 32" aria-hidden="true"><path d="M9 19a7 7 0 0 1 14 0" stroke="currentColor" stroke-width="2.4" fill="none" stroke-linecap="round"/><path d="M5 15.5a11.5 11.5 0 0 1 22 0" stroke="currentColor" stroke-width="2.4" fill="none" stroke-linecap="round" opacity=".55"/><circle cx="16" cy="20.5" r="2.4" fill="currentColor"/></svg></span>
				<span class="bobr-host">{{ striptags(boardinfo.hostname ?? '?') }}<small>{{ striptags(boardinfo.model ?? '') }}</small></span>
			</a>
			<nav id="sidemenu"></nav>
			<div class="bobr-side-bottom" id="sidebottom"></div>
		</aside>
		<div id="sidebar-overlay"></div>
		<div id="page">
		<header class="topbar">
			<button id="menutoggle" type="button" aria-label="Меню"><span></span><span></span><span></span></button>
			<div class="crumbs" id="crumbs"></div>
			<div id="indicators" class="pull-right"></div>
		</header>

		<div id="maincontent" class="container">
			{% if (getuid() == 0 && getspnam('root')?.pwdp === ''): %}
				<div class="alert-message warning">
					<h4>{{ _('No password set!') }}</h4>
					<p>{{ _('There is no password set on this router. Please configure a root password to protect the web interface.') }}</p>
					{% if (dispatcher.lookup("admin/system/admin")): %}
					  <div class="right"><a class="btn" href="{{ dispatcher.build_url("admin/system/admin") }}">{{ _('Go to password configuration...') }}</a></div>
					{% endif %}
				</div>
			{% endif %}

			{% if (boardinfo.rootfs_type == "initramfs"): %}
				<div class="alert-message warning">
					<h4>{{ _('System running in recovery (initramfs) mode.') }}</h4>
					<p>{{ _('No changes to settings will be stored and are lost after rebooting. This mode should only be used to install a firmware upgrade') }}</p>
					{% if (dispatcher.lookup("admin/system/flash")): %}
					  <div class="right"><a class="btn" href="{{ dispatcher.build_url("admin/system/flash") }}">{{ _('Go to firmware upgrade...') }}</a></div>
					{% endif %}
				</div>
			{% endif %}

			<noscript>
				<div class="alert-message warning">
					<h4>{{ _('JavaScript required!') }}</h4>
					<p>{{ _('You must enable JavaScript in your browser or LuCI will not work properly.') }}</p>
				</div>
			</noscript>

			<div id="tabmenu" style="display:none"></div>
		{% endif %}
BOBR_EOF
cat > /usr/share/ucode/luci/template/themes/bobr/footer.ut <<'BOBR_EOF'
{#
 Тема «Бобр» для LuCI. Основана на luci-theme-bootstrap (Apache License 2.0).
-#}
		{% if (!blank_page): %}
		</div>
		<footer>
			<span>
				<a href="https://github.com/openwrt/luci" target="_blank" rel="noreferrer">{{ version.luciname }} ({{ version.luciversion }})</a>
				·
				<a href="{{ entityencode(version.disturl ?? '#', true) }}" target="_blank" rel="noreferrer">{{ version.distname }} {{ version.distversion }} ({{ version.distrevision }})</a>
				{% if (lua_active): %}
					· {{ _('Lua compatibility mode active') }}
				{% endif %}
			</span>
		</footer>
		</div>
		<script type="text/javascript">L.require('menu-bobr')</script>
		{% endif %}
	</body>
</html>
BOBR_EOF
cat > /usr/share/ucode/luci/template/themes/bobr/sysauth.ut <<'BOBR_EOF'
{#
 Тема «Бобр» для LuCI: страница входа. Основана на luci-theme-bootstrap (Apache License 2.0).
-#}

{% include('header', { blank_page: true }) %}

<section hidden>
	<div class="bobr-login-brand">
		<span class="bobr-logo"><svg viewBox="0 0 32 32" aria-hidden="true"><path d="M9 19a7 7 0 0 1 14 0" stroke="currentColor" stroke-width="2.4" fill="none" stroke-linecap="round"/><path d="M5 15.5a11.5 11.5 0 0 1 22 0" stroke="currentColor" stroke-width="2.4" fill="none" stroke-linecap="round" opacity=".55"/><circle cx="16" cy="20.5" r="2.4" fill="currentColor"/></svg></span>
	</div>
	<form method="post" class="cbi-map">
		<div class="cbi-section">
			<div class="cbi-section-node">
				<div class="cbi-value">
					<label class="cbi-value-title" for="luci_username">{{ _('Username') }}</label>
					<div class="cbi-value-field">
						<input name="luci_username" id="luci_username" type="text" autocomplete="username" value="{{ entityencode(duser, true) }}">
					</div>
				</div>
				<div class="cbi-value">
					<label class="cbi-value-title" for="luci_password">{{ _('Password') }}</label>
					<div class="cbi-value-field">
						<input name="luci_password" id="luci_password" type="password" autocomplete="current-password">
					</div>
				</div>
			</div>
		</div>
	</form>

	{% if (fuser): %}
	<div class="alert-message error">
		{{ _('Invalid username and/or password! Please try again.') }}
	</div>
	{% endif %}

	<button class="btn cbi-button-positive important">{{ _('Log in') }}</button>
</section>

<div id="view">
	<div class="spinning">{{ _('Loading view…') }}</div>
	<script type="text/javascript">
		L.require('ui').then(function(ui) {
			ui.instantiateView('bootstrap.sysauth');
		});
	</script>
</div>

{% include('footer', { blank_page: true }) %}
BOBR_EOF
cat > /www/luci-static/bobr/cascade.css <<'BOBR_EOF'
/*
 * Тема «Бобр» для LuCI (OpenWrt 23.05 – 25.12)
 * Боковое меню, карточки, светлая и тёмная версии.
 * Поверх стандартной темы bootstrap (Apache License 2.0): все её компоненты работают,
 * здесь меняются раскладка и внешний вид.
 */
@import url("../bootstrap/cascade.css");
@import url("../bootstrap/mobile.css") only screen and (max-width: 860px);

/* ---------- Цвета ---------- */
:root {
	--background-color-h: 218;
	--background-color-s: 22%;
	--background-color-l: 100%;
	--text-color-h: 222;
	--text-color-s: 28%;
	--text-color-l: 12%;

	--primary-color-high: #2a6df4;
	--primary-color-medium: #1f5fe0;
	--primary-color-low: #174bc0;
	--on-primary-color: #fff;

	--b-bg: #f2f4f8;
	--b-card: #ffffff;
	--b-side: #ffffff;
	--b-line: #e3e7ee;
	--b-line-soft: #eef1f5;
	--b-text: #1b2333;
	--b-muted: #6b7486;
	--b-hover: #f1f4f9;
	--b-chip: #e9edf3;
	--b-accent: #2a6df4;
	--b-accent-soft: rgba(42, 109, 244, .1);
	--b-ok: #12a150;
	--b-warn: #e5a50a;
	--b-err: #e5484d;
	--b-shadow: 0 1px 2px rgba(16, 24, 40, .05), 0 1px 3px rgba(16, 24, 40, .06);
	--b-shadow-lg: 0 12px 32px rgba(16, 24, 40, .14);
	--b-radius: 14px;
	--b-radius-sm: 10px;
	--b-side-w: 252px;
	color-scheme: light;
}

:root[data-darkmode="true"] {
	--background-color-h: 216;
	--background-color-s: 18%;
	--background-color-l: 12%;
	--text-color-h: 216;
	--text-color-s: 20%;
	--text-color-l: 96%;

	--primary-color-high: #4c8dff;
	--primary-color-medium: #3b7cf0;
	--primary-color-low: #2d6ad8;

	--b-bg: #0e131a;
	--b-card: #161c25;
	--b-side: #121821;
	--b-line: #252e3b;
	--b-line-soft: #1e2632;
	--b-text: #e7eaf0;
	--b-muted: #8d96a7;
	--b-hover: #1c2430;
	--b-chip: #1d2530;
	--b-accent: #4c8dff;
	--b-accent-soft: rgba(76, 141, 255, .14);
	--b-ok: #2fbf71;
	--b-warn: #f0b429;
	--b-err: #ff6b6b;
	--b-shadow: 0 1px 2px rgba(0, 0, 0, .3);
	--b-shadow-lg: 0 16px 40px rgba(0, 0, 0, .5);
	color-scheme: dark;
}

/* ---------- Основа ---------- */
body.bobr {
	display: block;
	padding: 0;
	margin: 0;
	min-height: 100vh;
	background: var(--b-bg);
	color: var(--b-text);
	font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, "Helvetica Neue", Arial, sans-serif;
	font-size: 14px;
	line-height: 1.5;
	-webkit-font-smoothing: antialiased;
}

body.bobr label, body.bobr input, body.bobr button, body.bobr select, body.bobr textarea {
	font-family: inherit;
	font-size: 14px;
}

body.bobr a { color: var(--b-accent); }
body.bobr a:hover { color: var(--primary-color-low); text-decoration: none; }

/* ---------- Боковое меню ---------- */
#sidebar {
	position: fixed;
	top: 0;
	left: 0;
	bottom: 0;
	width: var(--b-side-w);
	background: var(--b-side);
	border-right: 1px solid var(--b-line);
	display: flex;
	flex-direction: column;
	z-index: 900;
	overflow-y: auto;
	overscroll-behavior: contain;
	transition: transform .22s ease;
}

.bobr-brand {
	display: flex;
	align-items: center;
	gap: 12px;
	padding: 20px 20px 16px;
	color: var(--b-text) !important;
	text-decoration: none !important;
}

.bobr-logo {
	flex: 0 0 38px;
	height: 38px;
	border-radius: 11px;
	background: linear-gradient(135deg, #3b82ff, #1f5fe0);
	color: #fff;
	display: inline-flex;
	align-items: center;
	justify-content: center;
	box-shadow: 0 4px 12px rgba(42, 109, 244, .35);
}

.bobr-logo svg { width: 26px; height: 26px; }

.bobr-host {
	display: flex;
	flex-direction: column;
	font-size: 16px;
	font-weight: 650;
	line-height: 1.2;
	min-width: 0;
}

.bobr-host small {
	font-size: 12px;
	font-weight: 400;
	color: var(--b-muted);
	white-space: nowrap;
	overflow: hidden;
	text-overflow: ellipsis;
}

#sidemenu { flex: 1; padding: 4px 0 12px; }

.side-cats, .side-sub { list-style: none; margin: 0; padding: 0; }

.side-head {
	display: flex;
	align-items: center;
	gap: 12px;
	margin: 2px 12px;
	padding: 10px 12px;
	border-radius: var(--b-radius-sm);
	color: var(--b-text) !important;
	font-weight: 550;
	text-decoration: none !important;
	transition: background .15s;
}

.side-head:hover { background: var(--b-hover); }

.side-cat.active > .side-head { color: var(--b-accent) !important; }
.side-cat.active:not(.open) > .side-head { background: var(--b-accent-soft); }

.bobr-ico {
	flex: 0 0 20px;
	width: 20px;
	height: 20px;
	fill: none;
	stroke: currentColor;
	stroke-width: 1.8;
	stroke-linecap: round;
	stroke-linejoin: round;
	opacity: .9;
}

.side-head span { flex: 1; min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }

.bobr-chev {
	width: 16px;
	height: 16px;
	fill: none;
	stroke: var(--b-muted);
	stroke-width: 2;
	stroke-linecap: round;
	stroke-linejoin: round;
	transition: transform .2s;
}

.side-cat.open .bobr-chev { transform: rotate(90deg); }

.side-sub {
	display: none;
	margin: 2px 12px 6px 30px;
	padding-left: 14px;
	border-left: 1px solid var(--b-line);
}

.side-cat.open .side-sub { display: block; }

.side-sub a {
	display: block;
	padding: 7px 12px;
	margin: 1px 0;
	border-radius: 8px;
	color: var(--b-muted) !important;
	text-decoration: none !important;
	white-space: nowrap;
	overflow: hidden;
	text-overflow: ellipsis;
}

.side-sub a:hover { color: var(--b-text) !important; background: var(--b-hover); }

.side-sub li.active a {
	color: var(--b-accent) !important;
	background: var(--b-accent-soft);
	font-weight: 600;
}

.bobr-side-bottom {
	padding: 10px 12px 16px;
	border-top: 1px solid var(--b-line);
	display: flex;
	flex-direction: column;
	gap: 2px;
}

.side-mode, .side-logout {
	display: flex;
	align-items: center;
	gap: 12px;
	width: 100%;
	padding: 9px 12px;
	border: 0;
	border-radius: var(--b-radius-sm);
	background: transparent;
	color: var(--b-muted) !important;
	font-size: 14px;
	text-align: left;
	cursor: pointer;
	text-decoration: none !important;
	box-shadow: none;
}

.side-mode:hover, .side-logout:hover { background: var(--b-hover); color: var(--b-text) !important; }
.side-logout:hover { color: var(--b-err) !important; }

#sidebar-overlay { display: none; }

/* ---------- Страница и шапка ---------- */
#page {
	margin-left: var(--b-side-w);
	min-height: 100vh;
	display: flex;
	flex-direction: column;
}

header.topbar {
	position: sticky;
	top: 0;
	z-index: 800;
	display: flex;
	align-items: center;
	gap: 14px;
	min-height: 60px;
	margin: 0;
	padding: 0 32px;
	background: color-mix(in srgb, var(--b-bg) 82%, transparent);
	-webkit-backdrop-filter: saturate(160%) blur(12px);
	backdrop-filter: saturate(160%) blur(12px);
	border-bottom: 1px solid var(--b-line);
	box-shadow: none;
	color: var(--b-text);
}

#menutoggle {
	display: none;
	flex-direction: column;
	justify-content: center;
	gap: 4px;
	width: 38px;
	height: 38px;
	padding: 0 9px;
	border: 1px solid var(--b-line);
	border-radius: var(--b-radius-sm);
	background: var(--b-card);
	box-shadow: none;
	cursor: pointer;
}

#menutoggle span { display: block; height: 2px; border-radius: 2px; background: var(--b-text); }

.crumbs { display: flex; align-items: baseline; gap: 8px; min-width: 0; }

.crumb-cat { color: var(--b-muted); font-size: 14px; white-space: nowrap; }
.crumb-cat::after { content: "›"; margin-left: 8px; }

.crumb-page {
	font-size: 17px;
	font-weight: 650;
	white-space: nowrap;
	overflow: hidden;
	text-overflow: ellipsis;
}

header.topbar .pull-right { margin-left: auto; margin-right: 0; display: flex; flex-wrap: wrap; gap: 6px; justify-content: flex-end; }

header.topbar [data-indicator] {
	margin: 0;
	padding: 5px 11px;
	border-radius: 999px;
	font-size: 12px;
	font-weight: 600;
	text-transform: none;
	letter-spacing: 0;
	color: var(--b-muted);
	background: var(--b-chip);
}

header.topbar [data-indicator][data-style="active"] {
	color: #fff;
	background: var(--b-accent);
}

#maincontent.container {
	width: 100%;
	max-width: 1200px;
	margin: 0 auto;
	padding: 26px 32px 32px;
	box-sizing: border-box;
	flex: 1;
}

footer {
	margin: 0;
	padding: 18px 32px 22px;
	border-top: 0;
	color: var(--b-muted);
	font-size: 12px;
	justify-content: center;
}

footer a { color: var(--b-muted) !important; }
footer a:hover { color: var(--b-accent) !important; }

/* ---------- Заголовки ---------- */
body.bobr h2 {
	font-size: 24px;
	line-height: 1.25;
	font-weight: 700;
	margin: 0 0 6px;
	color: var(--b-text);
	letter-spacing: -.01em;
}

body.bobr h3, body.bobr legend, body.bobr fieldset legend {
	font-size: 16px;
	line-height: 1.35;
	font-weight: 650;
	margin: 0 0 12px;
	padding: 0;
	color: var(--b-text);
	border: 0;
}

body.bobr h4 { font-size: 15px; font-weight: 650; }

.cbi-map-descr, .cbi-section-descr {
	color: var(--b-muted);
	margin-bottom: 18px;
}

/* ---------- Карточки ---------- */
#view > .cbi-section,
#view > div > .cbi-section,
.cbi-map > .cbi-section,
.cbi-map > div > .cbi-section,
#view > fieldset.cbi-section,
#maincontent > .cbi-section,
#maincontent > form > .cbi-section,
#maincontent > fieldset {
	background: var(--b-card);
	border: 1px solid var(--b-line);
	border-radius: var(--b-radius);
	box-shadow: var(--b-shadow);
	padding: 20px 22px;
	margin: 0 0 18px;
}

.cbi-section .cbi-section {
	background: transparent;
	border: 0;
	box-shadow: none;
	padding: 0;
}

fieldset { margin-bottom: 0; padding-top: 0; }

/* ---------- Вкладки: сегментированный переключатель ---------- */
#tabmenu { margin-bottom: 18px; }

body.bobr .tabs, body.bobr .cbi-tabmenu {
	display: inline-flex;
	flex-wrap: wrap;
	gap: 4px;
	max-width: 100%;
	margin: 0 0 18px;
	padding: 4px;
	background: var(--b-chip) !important;
	border-radius: 12px;
	box-sizing: border-box;
}

body.bobr #tabmenu .tabs { margin-bottom: 8px; }
body.bobr #tabmenu .tabs + .tabs { display: flex; width: fit-content; }

body.bobr .tabs > li, body.bobr .cbi-tabmenu > li {
	height: auto;
	max-width: none;
	margin: 0;
	border: 0 !important;
	border-radius: 9px;
	background: transparent !important;
	color: var(--b-muted);
}

body.bobr .tabs > li > a, body.bobr .cbi-tabmenu > li > a {
	padding: 7px 14px;
	line-height: 1.3;
	border-radius: 9px;
	color: inherit;
	font-weight: 550;
}

body.bobr .tabs > li:not(.active):hover, body.bobr .cbi-tabmenu > .cbi-tab-disabled:hover {
	color: var(--b-text);
	background: color-mix(in srgb, var(--b-card) 55%, transparent) !important;
}

body.bobr .tabs > li.active, body.bobr .cbi-tabmenu > li.cbi-tab {
	background: var(--b-card) !important;
	color: var(--b-text);
	box-shadow: var(--b-shadow);
}

/* ---------- Таблицы ---------- */
body.bobr .table {
	border: 0;
	border-collapse: separate;
	border-spacing: 0;
	width: 100%;
	margin-bottom: 4px;
}

body.bobr .table .th {
	padding: 10px 12px;
	font-size: 12px;
	font-weight: 600;
	color: var(--b-muted);
	text-transform: uppercase;
	letter-spacing: .04em;
	background: transparent;
	border-top: 0;
	border-bottom: 1px solid var(--b-line);
}

body.bobr .table .td {
	padding: 11px 12px;
	border-top: 1px solid var(--b-line-soft);
	vertical-align: middle;
}

body.bobr .table .tr:first-child .td { border-top: 0; }

body.bobr .table .td.left[width="33%"],
body.bobr .table .tr > .td:first-child[width="33%"] { color: var(--b-muted); }

body.bobr .cbi-section-table .tr:hover .td,
body.bobr .cbi-section-table .tr:hover .th,
body.bobr .cbi-section-table .tr:hover::before { background: var(--b-hover); }

body.bobr .cbi-section-table-row .td:first-child { border-radius: 8px 0 0 8px; }
body.bobr .cbi-section-table-row .td:last-child { border-radius: 0 8px 8px 0; }

/* ---------- Поля формы ---------- */
body.bobr .cbi-value {
	margin: 0;
	padding: 13px 0;
	border-top: 1px solid var(--b-line-soft);
	align-items: center;
}

body.bobr .cbi-section-node > .cbi-value:first-child,
body.bobr .cbi-section-node .cbi-value:first-of-type { border-top: 0; }

body.bobr .cbi-value label.cbi-value-title {
	flex: 0 0 240px;
	padding-top: 0;
	font-size: 14px;
	font-weight: 500;
	color: var(--b-text);
}

body.bobr .cbi-value-field { margin-left: 16px; }

body.bobr .cbi-value-description {
	color: var(--b-muted);
	font-size: 13px;
	margin-top: 4px;
}

body.bobr input[type="text"],
body.bobr input[type="password"],
body.bobr input[type="number"],
body.bobr input[type="email"],
body.bobr input[type="url"],
body.bobr input[type="search"],
body.bobr input:not([type]),
body.bobr select,
body.bobr textarea,
body.bobr .cbi-dropdown:not(.btn):not(.cbi-button) {
	min-height: 38px;
	padding: 0 12px;
	border: 1px solid var(--b-line);
	border-radius: var(--b-radius-sm);
	background-color: var(--b-card);
	color: var(--b-text);
	box-shadow: none;
	box-sizing: border-box;
	transition: border-color .15s, box-shadow .15s;
}

body.bobr textarea { padding: 10px 12px; }

body.bobr input:focus, body.bobr select:focus, body.bobr textarea:focus,
body.bobr .cbi-dropdown:not(.btn):not(.cbi-button):focus,
body.bobr .cbi-dropdown[open] {
	border-color: var(--b-accent) !important;
	box-shadow: 0 0 0 3px var(--b-accent-soft) !important;
	outline: none;
}

body.bobr .cbi-dropdown > ul.dropdown {
	border-radius: var(--b-radius-sm);
	border: 1px solid var(--b-line);
	box-shadow: var(--b-shadow-lg);
	background: var(--b-card);
}

body.bobr input[type="checkbox"] { accent-color: var(--b-accent); width: 18px; height: 18px; }

/* ---------- Кнопки ---------- */
body.bobr .btn, body.bobr .cbi-button, body.bobr button:not(#menutoggle):not(.side-mode) {
	min-height: 36px;
	padding: 0 16px;
	border: 1px solid var(--b-line);
	border-radius: var(--b-radius-sm);
	background: var(--b-card);
	color: var(--b-text);
	font-weight: 550;
	line-height: 34px;
	text-shadow: none;
	box-shadow: var(--b-shadow);
	transition: background .15s, border-color .15s, color .15s, transform .05s;
	background-image: none;
}

body.bobr .btn:hover, body.bobr .cbi-button:hover { border-color: color-mix(in srgb, var(--b-accent) 40%, var(--b-line)); text-decoration: none; }
body.bobr .btn:active, body.bobr .cbi-button:active { transform: translateY(1px); }

body.bobr .btn.primary,
body.bobr .cbi-button-apply,
body.bobr .cbi-button-action.important,
body.bobr .cbi-button-positive.important,
body.bobr .cbi-page-actions .cbi-button-save,
body.bobr .cbi-button-add,
body.bobr .modal .btn.primary,
body.bobr .modal .cbi-button-positive {
	background: var(--b-accent) !important;
	border-color: var(--b-accent) !important;
	color: #fff !important;
}

body.bobr .btn.primary:hover,
body.bobr .cbi-button-apply:hover,
body.bobr .cbi-button-action.important:hover,
body.bobr .cbi-button-positive.important:hover,
body.bobr .cbi-page-actions .cbi-button-save:hover,
body.bobr .cbi-button-add:hover {
	background: var(--primary-color-medium) !important;
}

body.bobr .cbi-button-edit, body.bobr .cbi-button-action:not(.important), body.bobr .cbi-button-neutral {
	color: var(--b-accent);
	background: var(--b-accent-soft);
	border-color: transparent;
	box-shadow: none;
}

body.bobr .cbi-button-positive:not(.important), body.bobr .cbi-button-save:not(.cbi-page-actions *) {
	color: var(--b-ok);
	border-color: color-mix(in srgb, var(--b-ok) 35%, var(--b-line));
}

body.bobr .cbi-button-remove,
body.bobr .cbi-button-negative,
body.bobr .cbi-button-reset,
body.bobr .btn.danger {
	color: var(--b-err) !important;
	background: var(--b-card) !important;
	border-color: color-mix(in srgb, var(--b-err) 35%, var(--b-line)) !important;
}

body.bobr .cbi-button-remove:hover,
body.bobr .cbi-button-negative:hover,
body.bobr .cbi-button-reset:hover { background: color-mix(in srgb, var(--b-err) 8%, var(--b-card)) !important; }

body.bobr .btn[disabled], body.bobr .cbi-button[disabled] { opacity: .5; }

/* Кнопки «Сохранить / Применить» внизу — прилипают к низу экрана */
body.bobr .cbi-page-actions {
	position: sticky;
	bottom: 12px;
	z-index: 50;
	display: flex;
	flex-wrap: wrap;
	justify-content: flex-end;
	align-items: center;
	gap: 8px;
	margin: 6px 0 0;
	padding: 12px 14px;
	background: color-mix(in srgb, var(--b-card) 88%, transparent);
	-webkit-backdrop-filter: blur(10px);
	backdrop-filter: blur(10px);
	border: 1px solid var(--b-line);
	border-radius: var(--b-radius);
	box-shadow: var(--b-shadow-lg);
}

body.bobr .cbi-page-actions > * { margin: 0 !important; float: none !important; }
body.bobr .cbi-page-actions form { display: inline-flex; }

/* ---------- Сообщения ---------- */
body.bobr .alert-message {
	border: 1px solid var(--b-line);
	border-left: 4px solid var(--b-accent);
	border-radius: var(--b-radius-sm);
	background: var(--b-card);
	color: var(--b-text);
	box-shadow: var(--b-shadow);
	padding: 14px 16px;
	text-shadow: none;
	background-image: none;
}

body.bobr .alert-message.warning { border-left-color: var(--b-warn); }
body.bobr .alert-message.error, body.bobr .alert-message.danger { border-left-color: var(--b-err); }
body.bobr .alert-message.success { border-left-color: var(--b-ok); }

/* ---------- Окна ---------- */
body.bobr #modal_overlay {
	background: rgba(10, 14, 20, .45);
	-webkit-backdrop-filter: blur(4px);
	backdrop-filter: blur(4px);
}

body.bobr .modal {
	border: 1px solid var(--b-line);
	border-radius: 18px;
	background: var(--b-card);
	box-shadow: var(--b-shadow-lg);
	padding: 22px 24px;
}

/* ---------- Интерфейсы и мелочи ---------- */
body.bobr .ifacebox {
	border: 1px solid var(--b-line);
	border-radius: 12px;
	background: var(--b-card);
	box-shadow: var(--b-shadow);
	overflow: hidden;
}

body.bobr .ifacebox .ifacebox-head { font-weight: 650; padding: 6px 8px; }

body.bobr .cbi-progressbar {
	border: 0;
	border-radius: 999px;
	background: var(--b-chip);
	height: 20px;
	overflow: hidden;
}

body.bobr .cbi-progressbar > div {
	background: linear-gradient(90deg, #3b82ff, #2a6df4);
	border-radius: 999px;
}

body.bobr .cbi-progressbar::before { color: var(--b-text); font-weight: 600; font-size: 12px; }

body.bobr .cbi-tooltip { border-radius: 10px; box-shadow: var(--b-shadow-lg); }

body.bobr pre, body.bobr code, body.bobr #syslog {
	border-radius: var(--b-radius-sm);
	border-color: var(--b-line);
	background: var(--b-bg);
}

body.bobr .spinning { color: var(--b-muted); }

/* ---------- Вход ---------- */
body.bobr-blank { display: flex !important; align-items: center; justify-content: center; }

body.bobr-blank .modal.login,
body.bobr .modal.login {
	max-width: 380px;
	width: calc(100% - 32px);
	margin: 12vh auto 0;
	padding: 28px 28px 24px;
	text-align: left;
}

.modal.login .bobr-login-brand { display: flex; justify-content: center; margin-bottom: 10px; }
.modal.login .bobr-login-brand .bobr-logo { width: 54px; height: 54px; flex-basis: 54px; border-radius: 16px; }
.modal.login .bobr-login-brand .bobr-logo svg { width: 34px; height: 34px; }
.modal.login h4 { text-align: center; font-size: 19px; margin: 0 0 16px; }
.modal.login .cbi-section { padding: 0; border: 0; box-shadow: none; background: none; }
.modal.login .cbi-value { display: block; padding: 0 0 12px; border: 0; }
.modal.login .cbi-value label.cbi-value-title { display: block; margin-bottom: 6px; color: var(--b-muted); font-size: 13px; }
.modal.login .cbi-value-field { margin: 0; }
.modal.login input { width: 100%; }
.modal.login .btn { width: 100%; margin-top: 8px; }

/* ---------- Телефон и узкий экран ---------- */
@media (max-width: 860px) {
	#sidebar { transform: translateX(-100%); box-shadow: var(--b-shadow-lg); }
	body.sidebar-open #sidebar { transform: none; }
	body.sidebar-open #sidebar-overlay {
		display: block;
		position: fixed;
		inset: 0;
		z-index: 850;
		background: rgba(10, 14, 20, .4);
	}
	#page { margin-left: 0; }
	#menutoggle { display: flex; }
	header.topbar { padding: 0 14px; min-height: 56px; }
	.crumb-cat { display: none; }
	#maincontent.container { padding: 16px 14px 24px; }
	#view > .cbi-section, .cbi-map > .cbi-section, .cbi-map > div > .cbi-section, #view > div > .cbi-section { padding: 16px; }
	body.bobr .cbi-value { display: block; }
	body.bobr .cbi-value label.cbi-value-title { display: block; margin-bottom: 6px; }
	body.bobr .cbi-value-field { margin-left: 0; }
	body.bobr .tabs, body.bobr .cbi-tabmenu { display: flex; overflow-x: auto; flex-wrap: nowrap; }
	body.bobr .tabs > li, body.bobr .cbi-tabmenu > li { flex: 0 0 auto; }
	body.bobr .cbi-page-actions { bottom: 8px; justify-content: stretch; }
	body.bobr .cbi-page-actions > * { flex: 1 1 auto; }
	footer { padding: 14px; }
}

/* ---------- Быстрый доступ (SSClash) ---------- */
.side-label {
	margin: 18px 24px 4px;
	font-size: 11px;
	font-weight: 600;
	letter-spacing: .06em;
	text-transform: uppercase;
	color: var(--b-muted);
}

.side-quick .bobr-ext { flex: 0 0 15px; width: 15px; height: 15px; opacity: .5; }
.side-quick:hover .bobr-ext { opacity: .9; }

/* ---------- Поправки ---------- */
body.bobr .cbi-value label.cbi-value-title { text-align: left; }
body.bobr .cbi-section-actions > div { display: inline-flex; flex-wrap: wrap; gap: 6px; justify-content: flex-end; }
body.bobr .cbi-section-actions .cbi-button { margin: 0; }
#page { min-width: 0; overflow-x: clip; }

@media (max-width: 860px) {
	body.bobr .tabs, body.bobr .cbi-tabmenu { width: 100%; max-width: 100%; scrollbar-width: none; }
	body.bobr .tabs::-webkit-scrollbar, body.bobr .cbi-tabmenu::-webkit-scrollbar { display: none; }
	body.bobr .cbi-section-actions > div { justify-content: flex-start; }
	body.bobr .table .td.cbi-section-actions { flex-basis: 100%; }
}

/* ---------- Флажки ---------- */
body.bobr input[type="checkbox"]::before {
	width: 18px;
	height: 18px;
	border-radius: 5px;
	background: var(--b-card);
	border: 1.5px solid color-mix(in srgb, var(--b-muted) 45%, var(--b-line));
	box-sizing: border-box;
}
body.bobr input[type="checkbox"]:checked::before { background: var(--b-accent); border-color: var(--b-accent); }
body.bobr input[type="checkbox"]::after { top: 4px; left: 4px; width: 10px; height: 10px; }
body.bobr input[type="checkbox"]:checked::after { background: #fff; }

/* ---------- Современные значки вместо старых картинок LuCI ---------- */
body.bobr img[src*="/resources/icons/"]:not([src$=".gif"]):not([src*="loading"]) { width: 26px !important; height: 26px !important; vertical-align: middle; object-fit: contain; margin: 1px; }
body.bobr img[src*="/icons/ethernet.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3Cpath%20d=%27M9%209v2.2M11%209v2.2M13%209v2.2M15%209v2.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/ethernet_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3Cpath%20d=%27M9%209v2.2M11%209v2.2M13%209v2.2M15%209v2.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/ethernet.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3Cpath%20d=%27M9%209v2.2M11%209v2.2M13%209v2.2M15%209v2.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/ethernet_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3Cpath%20d=%27M9%209v2.2M11%209v2.2M13%209v2.2M15%209v2.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/bridge.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%274%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%2714%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%279%27%20y=%2714%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Cpath%20d=%27M7%2010v2h10v-2M12%2012v2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/bridge_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%274%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%2714%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%279%27%20y=%2714%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Cpath%20d=%27M7%2010v2h10v-2M12%2012v2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/bridge.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%274%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%2714%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%279%27%20y=%2714%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Cpath%20d=%27M7%2010v2h10v-2M12%2012v2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/bridge_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%274%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%2714%27%20y=%274%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Crect%20x=%279%27%20y=%2714%27%20width=%276%27%20height=%276%27%20rx=%271.5%27/%3E%3Cpath%20d=%27M7%2010v2h10v-2M12%2012v2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wifi.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%2011.5a10%2010%200%200%201%2014%200M8%2014.8a5.5%205.5%200%200%201%208%200%27/%3E%3Ccircle%20cx=%2712%27%20cy=%2718%27%20r=%271.2%27%20fill=%27%232a6df4%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wifi_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%2011.5a10%2010%200%200%201%2014%200M8%2014.8a5.5%205.5%200%200%201%208%200%27/%3E%3Ccircle%20cx=%2712%27%20cy=%2718%27%20r=%271.2%27%20fill=%27%2394a3b8%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wifi.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%2011.5a10%2010%200%200%201%2014%200M8%2014.8a5.5%205.5%200%200%201%208%200%27/%3E%3Ccircle%20cx=%2712%27%20cy=%2718%27%20r=%271.2%27%20fill=%27%232a6df4%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wifi_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%2011.5a10%2010%200%200%201%2014%200M8%2014.8a5.5%205.5%200%200%201%208%200%27/%3E%3Ccircle%20cx=%2712%27%20cy=%2718%27%20r=%271.2%27%20fill=%27%2394a3b8%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/switch.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%273.5%27%20y=%277%27%20width=%2717%27%20height=%2710%27%20rx=%272.5%27/%3E%3Cpath%20d=%27M7.5%2012h.01M10.5%2012h.01M13.5%2012h.01M16.5%2012h.01%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/switch_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%273.5%27%20y=%277%27%20width=%2717%27%20height=%2710%27%20rx=%272.5%27/%3E%3Cpath%20d=%27M7.5%2012h.01M10.5%2012h.01M13.5%2012h.01M16.5%2012h.01%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/switch.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%273.5%27%20y=%277%27%20width=%2717%27%20height=%2710%27%20rx=%272.5%27/%3E%3Cpath%20d=%27M7.5%2012h.01M10.5%2012h.01M13.5%2012h.01M16.5%2012h.01%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/switch_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Crect%20x=%273.5%27%20y=%277%27%20width=%2717%27%20height=%2710%27%20rx=%272.5%27/%3E%3Cpath%20d=%27M7.5%2012h.01M10.5%2012h.01M13.5%2012h.01M16.5%2012h.01%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vlan.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M4%2012V5.5A1.5%201.5%200%200%201%205.5%204H12l8%208-8%208-8-8z%27/%3E%3Ccircle%20cx=%278.5%27%20cy=%278.5%27%20r=%271.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vlan_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M4%2012V5.5A1.5%201.5%200%200%201%205.5%204H12l8%208-8%208-8-8z%27/%3E%3Ccircle%20cx=%278.5%27%20cy=%278.5%27%20r=%271.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vlan.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M4%2012V5.5A1.5%201.5%200%200%201%205.5%204H12l8%208-8%208-8-8z%27/%3E%3Ccircle%20cx=%278.5%27%20cy=%278.5%27%20r=%271.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vlan_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M4%2012V5.5A1.5%201.5%200%200%201%205.5%204H12l8%208-8%208-8-8z%27/%3E%3Ccircle%20cx=%278.5%27%20cy=%278.5%27%20r=%271.2%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/alias.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M10%2014a4%204%200%200%200%205.7%200l3-3a4%204%200%200%200-5.7-5.7l-1%201M14%2010a4%204%200%200%200-5.7%200l-3%203a4%204%200%200%200%205.7%205.7l1-1%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/alias_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M10%2014a4%204%200%200%200%205.7%200l3-3a4%204%200%200%200-5.7-5.7l-1%201M14%2010a4%204%200%200%200-5.7%200l-3%203a4%204%200%200%200%205.7%205.7l1-1%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/alias.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M10%2014a4%204%200%200%200%205.7%200l3-3a4%204%200%200%200-5.7-5.7l-1%201M14%2010a4%204%200%200%200-5.7%200l-3%203a4%204%200%200%200%205.7%205.7l1-1%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/alias_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M10%2014a4%204%200%200%200%205.7%200l3-3a4%204%200%200%200-5.7-5.7l-1%201M14%2010a4%204%200%200%200-5.7%200l-3%203a4%204%200%200%200%205.7%205.7l1-1%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/tunnel.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/tunnel_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/tunnel.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/tunnel_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wireguard.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wireguard_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wireguard.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/wireguard_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M12%204l7%202.8v5c0%204.4-3%207-7%208.2-4-1.2-7-3.8-7-8.2v-5L12%204z%27/%3E%3Cpath%20d=%27M9.5%2012l1.8%201.8%203.5-3.6%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vrf.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Ccircle%20cx=%2712%27%20cy=%2712%27%20r=%277%27/%3E%3Cpath%20d=%27M12%205v14M5%2012h14%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vrf_disabled.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Ccircle%20cx=%2712%27%20cy=%2712%27%20r=%277%27/%3E%3Cpath%20d=%27M12%205v14M5%2012h14%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vrf.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Ccircle%20cx=%2712%27%20cy=%2712%27%20r=%277%27/%3E%3Cpath%20d=%27M12%205v14M5%2012h14%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/vrf_disabled.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Ccircle%20cx=%2712%27%20cy=%2712%27%20r=%277%27/%3E%3Cpath%20d=%27M12%205v14M5%2012h14%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/port_up.png"], body.bobr img[src*="/icons/port_pse_up.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2316a34a%27%20fill-opacity=%27.16%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2316a34a%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/port_down.png"], body.bobr img[src*="/icons/port_pse_down.png"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/port_up.svg"], body.bobr img[src*="/icons/port_pse_up.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2316a34a%27%20fill-opacity=%27.16%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2316a34a%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/port_down.svg"], body.bobr img[src*="/icons/port_pse_down.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%2394a3b8%27%20fill-opacity=%27.12%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%2394a3b8%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%206h14v9h-3.5v3h-7v-3H5z%27/%3E%3C/g%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/signal-none.png"], body.bobr img[src*="/icons/signal-none.svg"], body.bobr img[src*="/icons/signal-0.png"], body.bobr img[src*="/icons/signal-0.svg"], body.bobr img[src*="/icons/signal-000-000.png"], body.bobr img[src*="/icons/signal-000-000.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20x=%275%27%20y=%2718%27%20width=%273.2%27%20height=%274%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3Crect%20x=%2710%27%20y=%2714%27%20width=%273.2%27%20height=%278%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3Crect%20x=%2715%27%20y=%2710%27%20width=%273.2%27%20height=%2712%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3Crect%20x=%2720%27%20y=%276%27%20width=%273.2%27%20height=%2716%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/signal-0-25.png"], body.bobr img[src*="/icons/signal-0-25.svg"], body.bobr img[src*="/icons/signal-000-025.png"], body.bobr img[src*="/icons/signal-000-025.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20x=%275%27%20y=%2718%27%20width=%273.2%27%20height=%274%27%20rx=%271.2%27%20fill=%27%23ef4444%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2710%27%20y=%2714%27%20width=%273.2%27%20height=%278%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3Crect%20x=%2715%27%20y=%2710%27%20width=%273.2%27%20height=%2712%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3Crect%20x=%2720%27%20y=%276%27%20width=%273.2%27%20height=%2716%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/signal-25-50.png"], body.bobr img[src*="/icons/signal-25-50.svg"], body.bobr img[src*="/icons/signal-025-050.png"], body.bobr img[src*="/icons/signal-025-050.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20x=%275%27%20y=%2718%27%20width=%273.2%27%20height=%274%27%20rx=%271.2%27%20fill=%27%23f59e0b%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2710%27%20y=%2714%27%20width=%273.2%27%20height=%278%27%20rx=%271.2%27%20fill=%27%23f59e0b%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2715%27%20y=%2710%27%20width=%273.2%27%20height=%2712%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3Crect%20x=%2720%27%20y=%276%27%20width=%273.2%27%20height=%2716%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/signal-50-75.png"], body.bobr img[src*="/icons/signal-50-75.svg"], body.bobr img[src*="/icons/signal-050-075.png"], body.bobr img[src*="/icons/signal-050-075.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20x=%275%27%20y=%2718%27%20width=%273.2%27%20height=%274%27%20rx=%271.2%27%20fill=%27%2316a34a%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2710%27%20y=%2714%27%20width=%273.2%27%20height=%278%27%20rx=%271.2%27%20fill=%27%2316a34a%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2715%27%20y=%2710%27%20width=%273.2%27%20height=%2712%27%20rx=%271.2%27%20fill=%27%2316a34a%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2720%27%20y=%276%27%20width=%273.2%27%20height=%2716%27%20rx=%271.2%27%20fill=%27%2394a3b8%27%20fill-opacity=%270.35%27/%3E%3C/svg%3E"); }
body.bobr img[src*="/icons/signal-75-100.png"], body.bobr img[src*="/icons/signal-75-100.svg"], body.bobr img[src*="/icons/signal-075-100.png"], body.bobr img[src*="/icons/signal-075-100.svg"] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20x=%275%27%20y=%2718%27%20width=%273.2%27%20height=%274%27%20rx=%271.2%27%20fill=%27%2316a34a%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2710%27%20y=%2714%27%20width=%273.2%27%20height=%278%27%20rx=%271.2%27%20fill=%27%2316a34a%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2715%27%20y=%2710%27%20width=%273.2%27%20height=%2712%27%20rx=%271.2%27%20fill=%27%2316a34a%27%20fill-opacity=%271%27/%3E%3Crect%20x=%2720%27%20y=%276%27%20width=%273.2%27%20height=%2716%27%20rx=%271.2%27%20fill=%27%2316a34a%27%20fill-opacity=%271%27/%3E%3C/svg%3E"); }

/* Плашки интерфейсов в духе карточек */
body.bobr .ifacebox { min-width: 120px; border-radius: 14px; }
body.bobr .ifacebox .ifacebox-head { color: var(--b-text) !important; font-size: 13px; font-weight: 650; letter-spacing: .02em; text-shadow: none !important; border-bottom: 1px solid var(--b-line-soft); padding: 7px 8px; }
body.bobr .ifacebox .ifacebox-head:not([style]) { background: var(--b-accent-soft) !important; color: var(--b-accent) !important; }
body.bobr .ifacebox .ifacebox-body { padding: 8px 8px 9px; display: flex; flex-direction: column; align-items: center; gap: 4px; font-size: 12.5px; color: var(--b-muted); }
body.bobr .ifacebox .ifacebox-body > span { display: inline-flex; align-items: center; gap: 2px; flex-wrap: wrap; justify-content: center; }
/* Значки-бейджи устройств (br-lan, radio0, уровень сигнала) */
body.bobr .ifacebadge { display: inline-flex; align-items: center; gap: 6px; padding: 4px 10px; border: 1px solid var(--b-line); border-radius: 999px; background: var(--b-card); box-shadow: none; font-size: 13px; color: var(--b-text); }
body.bobr .ifacebadge img { width: 18px !important; height: 18px !important; }
/* Кнопки действий в списках — в ряд, а не столбиком */
body.bobr .table .td.cbi-section-actions { width: 1%; white-space: nowrap; }
body.bobr .table .td.cbi-section-actions > div { display: flex; flex-direction: row; flex-wrap: nowrap; gap: 6px; justify-content: flex-end; }
body.bobr .table .td.cbi-section-actions .cbi-button { width: auto; flex: 0 0 auto; margin: 0 !important; }
@media (max-width: 860px) {
	body.bobr .table .td.cbi-section-actions { width: auto; white-space: normal; }
	body.bobr .table .td.cbi-section-actions > div { flex-wrap: wrap; justify-content: flex-start; }
}

/* ---------- Таблицы: компактнее и спокойнее ---------- */
body.bobr .cbi-rowstyle-2 { background: transparent; }
body.bobr .tr.table-titles, body.bobr .tr.cbi-section-table-titles { background: transparent; }
body.bobr .table .tr:not(.table-titles):not(.cbi-section-table-titles):hover > .td { background: var(--b-hover); }
body.bobr .table .td { padding: 10px 12px; }
body.bobr .table .th { font-size: 11.5px; line-height: 1.35; padding: 8px 12px 10px; }

/* Кнопки внутри таблиц: мягкие и небольшие */
body.bobr .table .cbi-button, body.bobr .table .btn {
	min-height: 30px;
	line-height: 28px;
	padding: 0 12px;
	font-size: 13px;
	box-shadow: none;
}
body.bobr .table .cbi-button-apply, body.bobr .table .cbi-button-action, body.bobr .table .cbi-button-positive {
	background: var(--b-accent-soft) !important;
	border-color: transparent !important;
	color: var(--b-accent) !important;
}
body.bobr .table .cbi-button-apply:hover, body.bobr .table .cbi-button-action:hover, body.bobr .table .cbi-button-positive:hover {
	background: color-mix(in srgb, var(--b-accent) 22%, transparent) !important;
}
body.bobr .table .cbi-button-remove, body.bobr .table .cbi-button-negative {
	background: transparent !important;
	border-color: transparent !important;
}
body.bobr .table .cbi-button-remove:hover, body.bobr .table .cbi-button-negative:hover {
	background: color-mix(in srgb, var(--b-err) 12%, transparent) !important;
}
body.bobr .table .cbi-section-table-row .td.cbi-section-actions .cbi-button-action.important,
body.bobr .table .td.cbi-section-actions .cbi-button-edit { background: var(--b-accent-soft) !important; color: var(--b-accent) !important; border-color: transparent !important; }

/* Плашки в таблицах (точка доступа, сигнал): в одну строку */
body.bobr .table .ifacebadge {
	white-space: nowrap;
	padding: 4px 10px;
	font-size: 12.5px;
	background: var(--b-chip);
	border-color: transparent;
}
body.bobr .table .ifacebadge small { display: none; }
body.bobr .table .ifacebadge img { width: 16px !important; height: 16px !important; }

/* ---------- Обзор: карточки радиомодулей Wi-Fi ---------- */
body.bobr .network-status-table { gap: 14px; }
body.bobr .network-status-table .ifacebox {
	margin: 0;
	flex: 1 1 320px;
	text-align: left;
	white-space: normal;
	border-radius: 14px;
}
body.bobr .network-status-table .ifacebox .ifacebox-head {
	text-align: left;
	padding: 12px 16px;
	font-size: 14px;
	background: transparent !important;
	color: var(--b-text) !important;
	border-bottom: 1px solid var(--b-line-soft);
	display: flex;
	align-items: center;
	gap: 8px;
}
body.bobr .network-status-table .ifacebox .ifacebox-head::before {
	content: "";
	width: 9px;
	height: 9px;
	border-radius: 50%;
	background: var(--b-muted);
	opacity: .5;
}
body.bobr .network-status-table .ifacebox .ifacebox-head.active::before {
	background: var(--b-ok);
	opacity: 1;
	box-shadow: 0 0 0 4px color-mix(in srgb, var(--b-ok) 18%, transparent);
}
body.bobr .network-status-table .ifacebox-body {
	padding: 12px 16px 14px;
	align-items: stretch;
	color: var(--b-text);
	font-size: 13.5px;
	line-height: 1.7;
}
body.bobr .network-status-table .ifacebox-body > * { margin: 0; }
body.bobr .network-status-table .ifacebox-body strong { color: var(--b-muted); font-weight: 500; }
body.bobr .network-status-table .ifacebox-body > div { margin: 10px 0 0; gap: 8px; }
body.bobr .ifacebadge.large,
body.bobr .network-status-table .ifacebox-body .ifacebadge {
	padding: 10px 12px;
	gap: 10px;
	align-items: flex-start;
	border: 0;
	border-radius: 12px;
	background: var(--b-bg);
	line-height: 1.6;
	white-space: normal;
}
body.bobr .network-status-table .ifacebox-body .ifacebadge img { margin-top: 2px; }

/* Поправки к плашкам и карточкам Wi-Fi */
body.bobr .assoclist .ifacebadge { flex-direction: row; align-items: center; gap: 6px; }
body.bobr .network-status-table .ifacebox-body > span { display: block; text-align: left; }
body.bobr .network-status-table .ifacebox { text-align: left; }
body.bobr .assoclist .td > span > span { white-space: nowrap; }

/* ---------- Приложение на экране «Домой» (iOS/Android) ---------- */
/* Без viewport-fit=cover и вне режима приложения отступы равны нулю */
header.topbar {
	box-sizing: border-box;
	padding-top: env(safe-area-inset-top, 0px);
	min-height: calc(60px + env(safe-area-inset-top, 0px));
}
#sidebar {
	padding-top: env(safe-area-inset-top, 0px);
	padding-bottom: env(safe-area-inset-bottom, 0px);
}
#page { padding-bottom: env(safe-area-inset-bottom, 0px); }
body.bobr-blank { padding-top: env(safe-area-inset-top, 0px); padding-bottom: env(safe-area-inset-bottom, 0px); }
@media (max-width: 860px) {
	header.topbar { min-height: calc(56px + env(safe-area-inset-top, 0px)); }
	body.bobr .cbi-page-actions { bottom: calc(8px + env(safe-area-inset-bottom, 0px)); }
}


/* ---------- Интерфейсы на телефоне ---------- */
body.bobr #cbi-network-interface .td { white-space: normal !important; overflow-wrap: anywhere; min-width: 0; }
@media (max-width: 640px) {
	body.bobr #cbi-network-interface .tr { flex-wrap: wrap; }
	body.bobr #cbi-network-interface .td[data-name="_ifacebox"] { flex: 0 0 100%; max-width: 100%; }
	body.bobr #cbi-network-interface .td[data-name="_ifacebox"] .ifacebox { width: 100%; }
}

/* ==========================================================================
   Аудит под LuCI 25.12: элементы, которые оставались в старом виде
   ========================================================================== */

/* Выпадающие списки LuCI (устройство, маска, зона): без градиента, со своей стрелкой */
body.bobr .cbi-dropdown:not(.btn):not(.cbi-button) { background-image: none !important; display: inline-flex; align-items: center; padding: 0 4px 0 10px; }
body.bobr .cbi-dropdown:not(.btn):not(.cbi-button) > .open {
	font-size: 0 !important; width: 26px; min-width: 26px; align-self: stretch; padding: 0 !important; border: 0 !important; color: transparent !important;
	background: no-repeat center / 16px url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' viewBox='0 0 24 24' fill='none' stroke='%2394a3b8' stroke-width='2.2' stroke-linecap='round' stroke-linejoin='round'%3E%3Cpath d='M6 9l6 6 6-6'/%3E%3C/svg%3E");
}
body.bobr .cbi-dropdown[open] > .open { transform: rotate(180deg); }
body.bobr .cbi-dropdown > ul.dropdown { padding: 6px !important; }
body.bobr .cbi-dropdown > ul.dropdown > li {
	border: 0 !important; border-radius: 8px; padding: 7px 10px !important; min-height: 0; line-height: 1.35; color: var(--b-text) !important; background: none !important;
}
body.bobr .cbi-dropdown > ul.dropdown > li:hover,
body.bobr .cbi-dropdown > ul.dropdown > li[display]:not([placeholder]):hover { background: var(--b-accent-soft) !important; }
body.bobr .cbi-dropdown > ul.dropdown > li[selected] { background: var(--b-accent-soft) !important; color: var(--b-accent) !important; font-weight: 600; }
body.bobr .cbi-dropdown > ul.dropdown > li[placeholder] { color: var(--b-muted) !important; font-style: normal; }
body.bobr .cbi-dropdown > ul > li img { width: 22px !important; height: 22px !important; margin-right: 6px; vertical-align: middle; }
body.bobr .cbi-dropdown > ul.dropdown > li input[type="text"] { width: 100%; }

/* Списки с добавлением (DNS, NTP-серверы): аккуратные плашки вместо старых строк */
body.bobr .cbi-dynlist > .item { border: 1px solid var(--b-line) !important; border-radius: var(--b-radius-sm); background: var(--b-chip) !important; padding: 6px 30px 6px 10px; margin-bottom: 6px; position: relative; color: var(--b-text); }
body.bobr .cbi-dynlist > .item::after { color: var(--b-muted) !important; right: 8px !important; top: 50% !important; transform: translateY(-50%); border: 0 !important; background: none !important; }

/* Выпадающие списки в таблицах (зоны файрвола) не сжимаются до «acce▾» */
body.bobr .table .td select, body.bobr .table .td .cbi-dropdown:not(.btn):not(.cbi-button) { min-width: 104px; }

/* Зоны файрвола и шапки интерфейсов: нейтральные плашки в цвет темы, цвет зоны — только точкой.
   LuCI кладёт цвет зоны в переменную --zone-color-rgb — её и берёт точка (::before). */
body.bobr .zonebadge,
body.bobr .ifacebox .ifacebox-head[style],
:root[data-darkmode="true"] body.bobr .zonebadge[style],
:root[data-darkmode="true"] body.bobr .ifacebox .ifacebox-head[style] {
	background: var(--b-chip) !important;
	color: var(--b-text) !important; border: 0 !important; text-shadow: none !important;
}
body.bobr .zonebadge {
	display: inline-flex !important; align-items: center; gap: 6px; border-radius: 8px !important;
	padding: 3px 10px !important; font-weight: 600; font-size: 12.5px; line-height: 1.3;
}
body.bobr .zonebadge::before,
body.bobr .ifacebox .ifacebox-head[style]::before {
	content: ""; flex: 0 0 auto; width: 8px; height: 8px; border-radius: 50%;
	background: rgb(var(--zone-color-rgb, 148, 163, 184)); box-shadow: 0 0 0 1px rgba(0,0,0,.12);
	filter: saturate(1.6) brightness(.85);
}
body.bobr .ifacebox .ifacebox-head[style] { display: flex; align-items: center; justify-content: center; gap: 7px; }
:root[data-darkmode="true"] body.bobr .zonebadge::before,
:root[data-darkmode="true"] body.bobr .ifacebox .ifacebox-head[style]::before { filter: saturate(1.4) brightness(1.1); box-shadow: none; }
body.bobr .zonebadge em, body.bobr .zonebadge > em { color: var(--b-muted); font-style: normal; font-weight: 500; }
body.bobr .zonebadge .zonebadge, body.bobr .zone-forwards .zonebadge { margin: 2px 0; }

/* Метка «Скрыть/Показать» на обзоре */
body.bobr .label[data-style], body.bobr .cbi-title-section .label { border-radius: 6px; font-size: 11px; letter-spacing: .04em; padding: 2px 8px; }

/* Wi-Fi в режиме эксперта на телефоне: значок диапазона сверху, описание во всю ширину */
@media (max-width: 640px) {
	body.bobr #cbi-wireless .tr { flex-wrap: wrap; }
	body.bobr #cbi-wireless .td:first-child { flex: 0 0 100%; max-width: 100%; text-align: left; padding-bottom: 0; }
	body.bobr #cbi-wireless .td { min-width: 0; overflow-wrap: anywhere; }
}

/* У точки доступа «сигнал» не имеет смысла (у LuCI там всегда серые столбики) — показываем значок Wi-Fi */
body.bobr #cbi-wireless .tr:not([data-sid^="radio"]) .ifacebadge img[src*="signal-000-000"],
body.bobr #cbi-wireless .tr:not([data-sid^="radio"]) .ifacebadge img[src*="signal-none"],
body.bobr #cbi-wireless .tr:not([data-sid^="radio"]) .ifacebadge img[src*="signal-0."] { content: url("data:image/svg+xml,%3Csvg%20xmlns=%27http://www.w3.org/2000/svg%27%20width=%2728%27%20height=%2728%27%20viewBox=%270%200%2028%2028%27%3E%3Crect%20width=%2728%27%20height=%2728%27%20rx=%278%27%20fill=%27%232a6df4%27%20fill-opacity=%27.14%27/%3E%3Cg%20transform=%27translate%282%202%29%27%20fill=%27none%27%20stroke=%27%232a6df4%27%20stroke-width=%271.9%27%20stroke-linecap=%27round%27%20stroke-linejoin=%27round%27%3E%3Cpath%20d=%27M5%2011.5a10%2010%200%200%201%2014%200M8%2014.8a5.5%205.5%200%200%201%208%200%27/%3E%3Ccircle%20cx=%2712%27%20cy=%2718%27%20r=%271.2%27%20fill=%27%232a6df4%27/%3E%3C/g%3E%3C/svg%3E"); }
@media (max-width: 640px) { body.bobr #cbi-wireless .td:first-child { text-align: left !important; justify-content: flex-start; } }

/* Крутилка «Загрузка/Применяем»: в цвет темы вместо чёрного кружка LuCI */
body.bobr .spinning::before {
	-webkit-mask: none !important; mask: none !important; background: none !important;
	border: 2.5px solid var(--b-line); border-top-color: var(--b-accent); border-radius: 50%;
	box-sizing: border-box; animation: bobr-spin .8s linear infinite;
}
.cbi-button.spinning::before, .btn.spinning::before { border-color: rgba(255,255,255,.35); border-top-color: currentColor; }
@keyframes bobr-spin { to { transform: rotate(360deg); } }
body.bobr .modal .alert-message, body.bobr .modal > p { font-size: 14.5px; color: var(--b-text); }

/* Подсказки под полями — просто серый текст, как в Keenetic, без синего «?» */
body.bobr .cbi-value-description { margin-left: 0 !important; color: var(--b-muted); font-size: 12.5px; line-height: 1.45; }
body.bobr .cbi-value-description:not(:empty)::before { display: none !important; }

/* Листалка списка пакетов: компактные круглые кнопки вместо широких пустых полей */
body.bobr .controls > .pager { display: flex; align-items: center; justify-content: center; gap: 12px; }
body.bobr .controls > .pager > .btn, body.bobr .controls > .pager > button { flex: 0 0 auto !important; width: 38px !important; min-width: 0 !important; padding: 0 !important; border-radius: 50% !important; }
body.bobr .controls > .pager > .text { flex: 0 1 auto !important; color: var(--b-muted); }

/* Вход: фон страницы вместо серой затемнённой подложки, карточка покрупнее */
body.bobr.bobr-blank #modal_overlay {
	background: radial-gradient(1200px 600px at 50% -10%, var(--b-accent-soft), transparent 70%), var(--b-bg) !important;
	-webkit-backdrop-filter: none !important; backdrop-filter: none !important;
}
body.bobr-blank .modal.login { width: min(400px, 92vw) !important; padding: 30px 28px 26px !important; border-radius: 20px !important; box-shadow: 0 20px 60px rgba(15, 23, 42, .12) !important; }
body.bobr-blank .modal.login h4 { font-size: 19px; text-align: center; margin-bottom: 14px; }
body.bobr-blank .modal.login input { min-height: 44px; font-size: 15px; }
body.bobr-blank .modal.login .btn, body.bobr-blank .modal.login .cbi-button { min-height: 46px; font-size: 15.5px; border-radius: 12px; }

/* Точка «доступна новая версия темы» в меню */
body.bobr .bobr-upd-dot { display: inline-block; width: 8px; height: 8px; border-radius: 50%; background: var(--b-accent); margin-left: 7px; vertical-align: middle; box-shadow: 0 0 0 3px var(--b-accent-soft); }
BOBR_EOF
cat > /www/luci-static/bobr/names.js <<'BOBR_EOF'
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
BOBR_EOF
cat > /www/luci-static/resources/menu-bobr.js <<'BOBR_EOF'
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
		const link = (title, path) => E('a', { 'href': L.url(base, path) }, [ title ]);

		SIMPLE.forEach(item => {
			let pages = [];
			if (item.apps)
				item.apps.forEach(cat => {
					const c = modeNode.children?.[cat];
					if (c) ui.menu.getChildren(c).forEach(p => pages.push([ _(p.title), cat + '/' + p.name ]));
				});
			else if (item.pages)
				item.pages.forEach(([ t, path ]) => { if (this.lookup(modeNode, path) && !pages.some(x => x[0] == t)) pages.push([ t, path ]); });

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

			const activePage = pages.find(p => p[1] && (here == p[1] || here.indexOf(p[1] + '/') == 0));
			if (activePage) crumb = [ item.title, activePage[0] ];
			const li = E('li', { 'class': 'side-cat' + (activePage ? ' active open' : '') });
			const head = E('a', { 'href': '#', 'class': 'side-head' }, [ icon(item.icon), E('span', {}, [ item.title ]), chevron() ]);
			head.addEventListener('click', ev => {
				ev.preventDefault();
				const was = li.classList.contains('open');
				ul.querySelectorAll('.side-cat.open').forEach(o => o.classList.remove('open'));
				if (!was) li.classList.add('open');
			});
			const sub = E('ul', { 'class': 'side-sub' }, pages.map(p => E('li', { 'class': p == activePage ? 'active' : '' }, [ link(p[0], p[1]) ])));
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
BOBR_EOF
cat > /www/luci-static/resources/view/bobr/dashboard.js <<'BOBR_EOF'
'use strict';
'require view';
'require rpc';
'require poll';
'require uci';
'require ui';
'require fs';

/* Панель в духе Keenetic для темы «Бобр»: интернет с графиком, Wi-Fi, устройства, порты, система, службы. */

const callHints     = rpc.declare({ object: 'luci-rpc', method: 'getHostHints', expect: { '': {} } });
const callLeases    = rpc.declare({ object: 'luci-rpc', method: 'getDHCPLeases', expect: { '': {} } });
const callDevices   = rpc.declare({ object: 'luci-rpc', method: 'getNetworkDevices', expect: { '': {} } });
const callWireless  = rpc.declare({ object: 'luci-rpc', method: 'getWirelessDevices', expect: { '': {} } });
const callAssoc     = rpc.declare({ object: 'iwinfo', method: 'assoclist', params: [ 'device' ], expect: { results: [] } });
const callIfaces    = rpc.declare({ object: 'network.interface', method: 'dump', expect: { interface: [] } });
const callSysInfo   = rpc.declare({ object: 'system', method: 'info', expect: { '': {} } });
const callBoard     = rpc.declare({ object: 'system', method: 'board', expect: { '': {} } });
const callService   = rpc.declare({ object: 'service', method: 'list', params: [ 'name' ], expect: { '': {} } });
const callInit      = rpc.declare({ object: 'luci', method: 'setInitAction', params: [ 'name', 'action' ], expect: { result: false } });

const SERVICES = [
	[ 'ssclash', 'SSClash', 'VPN для всей домашней сети' ],
	[ 'podkop', 'Podkop', 'Обход блокировок для выбранных сайтов' ],
	[ 'jarvis-music', 'Музыкальный агент', 'Музыка на колонках Алисы' ],
	[ 'dnsmasq', 'DNS и DHCP', 'Раздаёт адреса устройствам в сети' ]
];

const CSS = `
.bd { --c: var(--b-card, #fff); --l: var(--b-line, #e3e7ee); --ls: var(--b-line-soft, #eef1f5); --t: var(--b-text, #1b2333);
	--m: var(--b-muted, #6b7486); --a: var(--b-accent, #2a6df4); --as: var(--b-accent-soft, rgba(42,109,244,.1));
	--ok: var(--b-ok, #12a150); --err: var(--b-err, #e5484d); --warn: var(--b-warn, #e5a50a); --chip: var(--b-chip, #e9edf3); color: var(--t); }
.bd-grid { display: grid; grid-template-columns: minmax(0, 1fr) minmax(0, 1fr); gap: 18px; align-items: start; }
.bd-col { display: flex; flex-direction: column; gap: 18px; min-width: 0; }
.bd-card { background: var(--c); border: 1px solid var(--l); border-radius: var(--b-radius, 14px); box-shadow: var(--b-shadow, 0 1px 3px rgba(0,0,0,.06)); padding: 18px 20px 20px; }
.bd-title { display: flex; align-items: center; justify-content: space-between; margin: 0 0 14px; font-size: 13px; font-weight: 650; letter-spacing: .08em; text-transform: uppercase; color: var(--m); }
.bd-count { min-width: 26px; padding: 2px 8px; border-radius: 999px; background: var(--as); color: var(--a); text-align: center; letter-spacing: 0; }
.bd-sub { color: var(--m); font-size: 12.5px; line-height: 1.4; }
.bd-sub.ok { color: var(--ok); } .bd-sub.warn { color: var(--warn); }
.bd-empty { color: var(--m); text-align: center; padding: 10px 0; }
.bd-ico { width: 20px; height: 20px; fill: none; stroke: currentColor; stroke-width: 1.8; stroke-linecap: round; stroke-linejoin: round; flex: 0 0 auto; }
.bd-ico.small { width: 13px; height: 13px; vertical-align: -1px; }
.bd-pill { display: inline-block; padding: 3px 10px; border-radius: 999px; font-size: 11.5px; font-weight: 650; white-space: nowrap; }
.bd-pill-ok { color: var(--ok); background: color-mix(in srgb, var(--ok) 12%, transparent); }
.bd-pill-err { color: var(--err); background: color-mix(in srgb, var(--err) 12%, transparent); }
.bd-btn { display: inline-flex; align-items: center; min-height: 32px !important; line-height: 30px !important; padding: 0 12px !important; border: 1px solid var(--l) !important; border-radius: 9px !important;
	background: var(--c) !important; color: var(--a) !important; font-size: 13px; font-weight: 550; white-space: nowrap; box-shadow: none !important; cursor: pointer; text-decoration: none !important; }
.bd-btn:hover { border-color: var(--a) !important; }
.bd-kv { display: grid; grid-template-columns: minmax(110px, 38%) 1fr; column-gap: 14px; font-size: 13.5px; }
.bd-k, .bd-v { padding: 8px 0; border-top: 1px solid var(--ls); }
.bd-k { color: var(--m); } .bd-v { word-break: break-word; }
.bd-kv > :nth-child(1), .bd-kv > :nth-child(2) { border-top: 0; }
.bd-conn { display: flex; align-items: center; gap: 12px; padding-bottom: 14px; border-bottom: 1px solid var(--ls); margin-bottom: 12px; }
.bd-conn-ico, .bd-wifi-ico, .bd-client-ico { width: 38px; height: 38px; flex: 0 0 38px; border-radius: 11px; display: inline-flex; align-items: center; justify-content: center; background: var(--chip); color: var(--m); }
.bd-conn-ico { background: var(--as); color: var(--a); }
.bd-conn-name { flex: 1; font-weight: 600; display: flex; flex-direction: column; }
.bd-conn-name small, .bd-conn-state small { font-weight: 400; color: var(--m); font-size: 12px; }
.bd-conn-state { display: flex; flex-direction: column; align-items: flex-end; gap: 3px; }
.bd-chart { position: relative; height: 170px; margin: 4px 0 6px; }
.bd-chart svg { position: absolute; left: 0; right: 0; top: 18px; width: 100%; height: 132px; overflow: visible; }
.bd-chart .grid { stroke: var(--ls); stroke-width: 1; vector-effect: non-scaling-stroke; }
.bd-chart .area { fill: var(--a); opacity: .12; }
.bd-chart .rx { fill: none; stroke: var(--a); stroke-width: 2; vector-effect: non-scaling-stroke; stroke-linejoin: round; }
.bd-chart .tx { fill: none; stroke: #f0605d; stroke-width: 1.6; vector-effect: non-scaling-stroke; stroke-linejoin: round; }
.bd-chart-max { position: absolute; top: 0; left: 0; font-size: 12px; color: var(--m); }
.bd-chart-time { position: absolute; bottom: 0; left: 0; right: 0; display: flex; justify-content: space-between; font-size: 11.5px; color: var(--m); }
.bd-legend { display: flex; justify-content: flex-end; gap: 16px; font-size: 12.5px; color: var(--m); margin-bottom: 10px; }
.bd-legend .dl::first-letter { color: var(--a); } .bd-legend .ul::first-letter { color: #f0605d; }
.bd-legend span span { color: var(--t); font-weight: 600; }
.bd-wifi, .bd-client, .bd-svc { display: flex; align-items: center; gap: 12px; padding: 11px 0; border-top: 1px solid var(--ls); }
.bd-wifi:first-child, .bd-client:first-child, .bd-svc:first-child { border-top: 0; padding-top: 2px; }
.bd-wifi-ico.on { background: var(--as); color: var(--a); }
.bd-wifi-main, .bd-client-main, .bd-svc-main { flex: 1; min-width: 0; }
.bd-wifi-name { display: flex; align-items: center; gap: 10px; font-weight: 600; }
.bd-switch { appearance: none; -webkit-appearance: none; width: 38px !important; height: 22px !important; min-height: 0 !important; margin: 0; padding: 0 !important; border: 0 !important; border-radius: 999px !important;
	background: var(--l) !important; position: relative; cursor: pointer; transition: background .2s; flex: 0 0 auto; box-shadow: none !important; }
.bd-switch::after { content: ""; position: absolute; top: 3px; left: 3px; width: 16px; height: 16px; border-radius: 50%; background: #fff; box-shadow: 0 1px 2px rgba(0,0,0,.25); transition: transform .2s; }
.bd-switch::before { display: none !important; }
.bd-switch::after { -webkit-mask: none !important; mask: none !important; background: #fff !important; }
.bd-switch:checked { background: var(--ok, #12a150) !important; }
.bd-switch:checked::after { transform: translateX(16px); }
.bd-client-ico.wifi { background: var(--as); color: var(--a); }
.bd-client-name { font-weight: 600; white-space: nowrap; overflow: hidden; text-overflow: ellipsis; }
.bd-client-link { display: flex; align-items: center; gap: 8px; }
.bd-tag { padding: 2px 8px; border-radius: 7px; background: var(--chip); color: var(--m); font-size: 12px; white-space: nowrap; }
.bd-bars { display: inline-flex; align-items: flex-end; gap: 2px; height: 14px; }
.bd-bars i { width: 3px; border-radius: 1px; background: var(--l); }
.bd-bars i:nth-child(1) { height: 4px; } .bd-bars i:nth-child(2) { height: 7px; } .bd-bars i:nth-child(3) { height: 10px; } .bd-bars i:nth-child(4) { height: 14px; }
.bd-bars i.on { background: var(--a); }
.bd-ports { display: flex; flex-wrap: wrap; gap: 14px; }
.bd-port { width: 66px; text-align: center; }
.bd-port-box { position: relative; height: 46px; border: 1.5px solid var(--l); border-radius: 10px; display: flex; align-items: center; justify-content: center; color: var(--m); margin-bottom: 6px; }
.bd-port.up .bd-port-box { border-color: var(--a); background: var(--as); color: var(--a); }
.bd-port-led { position: absolute; top: -4px; right: -4px; width: 9px; height: 9px; border-radius: 50%; background: var(--l); border: 2px solid var(--c); }
.bd-port.up .bd-port-led { background: var(--ok); }
.bd-port-name { font-size: 12.5px; font-weight: 600; }
.bd-meter { display: flex; align-items: center; gap: 10px; }
.bd-meter-bar { flex: 0 0 38%; height: 8px; border-radius: 999px; background: var(--chip); overflow: hidden; }
.bd-meter-bar i { display: block; height: 100%; border-radius: 999px; background: linear-gradient(90deg, #3b82ff, var(--a)); }
.bd-meter span { font-size: 12.5px; min-width: 0; }
.bd-svc { align-items: flex-start; }
.bd-svc-state { padding-top: 5px; }
.bd-svc-state i { display: block; width: 10px; height: 10px; border-radius: 50%; background: var(--l); }
.bd-svc-state i.on { background: var(--ok); box-shadow: 0 0 0 4px color-mix(in srgb, var(--ok) 18%, transparent); }
.bd-svc-state i.off { background: var(--warn); }
.bd-svc-main { flex: 0 0 34%; }
.bd-svc-name { font-weight: 600; }
.bd-svc-descr { flex: 1; font-size: 13px; color: var(--m); }
.bd-svc-descr a { white-space: nowrap; }
@media (max-width: 1100px) { .bd-grid { grid-template-columns: minmax(0, 1fr); } }
@media (max-width: 560px) {
	.bd-card { padding: 16px; }
	.bd-svc { flex-wrap: wrap; } .bd-svc-main { flex: 1; } .bd-svc-descr { flex-basis: 100%; order: 3; padding-left: 22px; }
	.bd-wifi { flex-wrap: wrap; } .bd-wifi-main { flex: 1 1 calc(100% - 52px); } .bd-wifi .bd-btn { margin-left: 50px; }
	.bd-kv { grid-template-columns: 1fr 1.4fr; }
}
`;

const HISTORY = 60;          /* точек на графике, по одной в 2 секунды */

function bits(v) {
	if (v == null || isNaN(v)) return '—';
	if (v >= 1e9) return (v / 1e9).toFixed(2) + ' Гбит/с';
	if (v >= 1e6) return (v / 1e6).toFixed(2) + ' Мбит/с';
	if (v >= 1e3) return (v / 1e3).toFixed(1) + ' кбит/с';
	return Math.round(v) + ' бит/с';
}

function bytes(v) {
	if (v == null || isNaN(v)) return '—';
	const u = [ 'Б', 'КБ', 'МБ', 'ГБ', 'ТБ' ];
	let i = 0;
	while (v >= 1024 && i < u.length - 1) { v /= 1024; i++; }
	return (i ? v.toFixed(v < 10 ? 2 : 1) : v) + ' ' + u[i];
}

function duration(s) {
	if (!s) return '—';
	const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600), m = Math.floor(s % 3600 / 60);
	return (d ? d + ' д ' : '') + (d || h ? h + ' ч ' : '') + m + ' мин';
}

function clock(t) {
	const d = new Date(t);
	return ('0' + d.getHours()).slice(-2) + ':' + ('0' + d.getMinutes()).slice(-2) + ':' + ('0' + d.getSeconds()).slice(-2);
}

function svg(tag, attrs, kids) {
	const el = document.createElementNS('http://www.w3.org/2000/svg', tag);
	for (const k in attrs || {}) el.setAttribute(k, attrs[k]);
	(kids || []).forEach(c => el.appendChild(c));
	return el;
}

const ICON = {
	wifi:  'M5 12.5a10 10 0 0 1 14 0M8.5 16a5 5 0 0 1 7 0M2 9a15 15 0 0 1 20 0M12 20h.01',
	cable: 'M7 3v5M17 3v5M5 8h14v4a7 7 0 0 1-14 0zM12 19v2',
	globe: 'M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20zM2 12h20M12 2a15 15 0 0 1 0 20M12 2a15 15 0 0 0 0 20',
	port:  'M5 6h14v9h-3.5v3h-7v-3H5zM9 9v2.2M11 9v2.2M13 9v2.2M15 9v2.2',
	ext:   'M14 4h6v6M20 4l-9 9M18 14v5a1 1 0 0 1-1 1H5a1 1 0 0 1-1-1V7a1 1 0 0 1 1-1h5'
};

function ico(name, cls) {
	return svg('svg', { viewBox: '0 0 24 24', 'class': 'bd-ico ' + (cls || '') }, [ svg('path', { d: ICON[name] }) ]);
}

function card(title, body, extra) {
	return E('section', { 'class': 'bd-card' }, [
		E('div', { 'class': 'bd-title' }, [ E('span', {}, [ title ]), extra || '' ]),
		E('div', { 'class': 'bd-body' }, body)
	]);
}

function kv(rows) {
	return E('div', { 'class': 'bd-kv' }, rows.filter(r => r).map(r => [
		E('div', { 'class': 'bd-k' }, [ r[0] ]), E('div', { 'class': 'bd-v' }, [ r[1] ])
	]).flat());
}

function pill(text, kind) {
	return E('span', { 'class': 'bd-pill bd-pill-' + kind }, [ text ]);
}

function signalBars(dbm) {
	const lvl = dbm >= -55 ? 4 : dbm >= -65 ? 3 : dbm >= -75 ? 2 : 1;
	return E('span', { 'class': 'bd-bars', 'title': dbm + ' дБм' }, [1, 2, 3, 4].map(i => E('i', { 'class': i <= lvl ? 'on' : '' })));
}

return view.extend({
	history: [],
	last: null,

	load() {
		/* Первый вход после установки темы — сразу в мастер настройки */
		return uci.load('luci').catch(() => null).then(() => {
			if (uci.get('luci', 'bobr', 'wizard') != '1' && !sessionStorage.getItem('bobr-wizard-seen')) {
				try { sessionStorage.setItem('bobr-wizard-seen', '1'); } catch (e) {}
				location.href = L.url('admin/bobr/wizard');
				return new Promise(() => {});
			}
			return this.loadAll();
		});
	},

	loadAll() {
		return Promise.all([
			callIfaces(), callDevices(), callWireless(), callHints(), callLeases(),
			callSysInfo(), callBoard(), L.resolveDefault(fs.read('/proc/net/arp'), ''),
			uci.load('wireless').catch(() => null),
			Promise.all(SERVICES.map(s => Promise.all([ L.resolveDefault(callService(s[0]), {}), L.resolveDefault(fs.stat('/etc/init.d/' + s[0]), null) ])))
		]).then(r => this.loadAssoc(r[2]).then(assoc => r.concat([ assoc ])));
	},

	loadAssoc(wireless) {
		const list = [];
		Object.keys(wireless || {}).forEach(radio => {
			const r = wireless[radio];
			(r.interfaces || []).forEach(i => {
				if (i.ifname)
					list.push(L.resolveDefault(callAssoc(i.ifname), []).then(res => res.map(a => Object.assign(a, {
						band: this.band(r), ssid: i.config?.ssid, ifname: i.ifname
					}))));
			});
		});
		return Promise.all(list).then(x => x.flat());
	},

	band(radio) {
		const b = radio?.config?.band, ch = +(radio?.config?.channel || 0);
		if (b == '5g' || ch > 14) return '5 ГГц';
		if (b == '6g') return '6 ГГц';
		return '2,4 ГГц';
	},

	/* ---------- Интернет ---------- */
	wan(ifaces) {
		return ifaces.find(i => i.interface == 'wan') || ifaces.find(i => (i.route || []).some(r => r.target == '0.0.0.0'));
	},

	renderInternet(ifaces, devices) {
		const w = this.wan(ifaces) || {};
		const dev = devices[w.l3_device || w.device] || {};
		const addr = (w['ipv4-address'] || [])[0];
		const gw = (w.route || []).find(r => r.target == '0.0.0.0');
		const st = dev.stats || {};

		this.wanDev = w.l3_device || w.device;
		this.chart = E('div', { 'class': 'bd-chart' });
		this.rateDown = E('span', {}, [ '…' ]);
		this.rateUp = E('span', {}, [ '…' ]);

		return card('Интернет', [
			E('div', { 'class': 'bd-conn' }, [
				E('span', { 'class': 'bd-conn-ico' }, [ ico('globe') ]),
				E('div', { 'class': 'bd-conn-name' }, [ 'Подключение через WAN', E('small', {}, [ (w.proto == 'dhcp' ? 'DHCP-клиент' : w.proto || '') + (this.wanDev ? ' · ' + this.wanDev : '') ]) ]),
				E('div', { 'class': 'bd-conn-state' }, [ w.up ? pill('● Подключено', 'ok') : pill('● Нет подключения', 'err'), E('small', {}, [ w.up ? duration(w.uptime) : '' ]) ])
			]),
			this.chart,
			E('div', { 'class': 'bd-legend' }, [ E('span', { 'class': 'dl' }, [ '● Загрузка ', this.rateDown ]), E('span', { 'class': 'ul' }, [ '● Отдача ', this.rateUp ]) ]),
			kv([
				[ 'IP-адрес', addr ? addr.address + '/' + addr.mask : '—' ],
				[ 'Шлюз', gw ? gw.nexthop : '—' ],
				[ 'MAC-адрес', dev.mac || '—' ],
				[ 'DNS-серверы', (w['dns-server'] || []).join(', ') || '—' ],
				[ 'Получено', bytes(st.rx_bytes) ],
				[ 'Отправлено', bytes(st.tx_bytes) ]
			])
		]);
	},

	pollTraffic() {
		if (!this.wanDev) return Promise.resolve();
		return callDevices().then(devs => {
			const s = (devs[this.wanDev] || {}).stats;
			if (!s) return;
			const now = Date.now();
			if (this.last) {
				const dt = (now - this.last.t) / 1000;
				if (dt > 0) {
					this.history.push({ t: now, rx: Math.max(0, (s.rx_bytes - this.last.rx) * 8 / dt), tx: Math.max(0, (s.tx_bytes - this.last.tx) * 8 / dt) });
					if (this.history.length > HISTORY) this.history.shift();
				}
			}
			this.last = { t: now, rx: s.rx_bytes, tx: s.tx_bytes };
			this.drawChart();
		});
	},

	drawChart() {
		const h = this.history, W = 600, H = 150;
		if (!this.chart) return;
		const max = Math.max(1e6, ...h.map(p => Math.max(p.rx, p.tx))) * 1.15;
		const x = i => (h.length < 2 ? 0 : i * W / (HISTORY - 1)) + (HISTORY - h.length) * W / (HISTORY - 1);
		const y = v => H - v / max * (H - 6);
		const line = key => h.map((p, i) => (i ? 'L' : 'M') + x(i).toFixed(1) + ' ' + y(p[key]).toFixed(1)).join(' ');
		const area = h.length > 1 ? line('rx') + ' L' + x(h.length - 1).toFixed(1) + ' ' + H + ' L' + x(0).toFixed(1) + ' ' + H + ' Z' : '';
		const grid = [0.25, 0.5, 0.75].map(f => svg('line', { x1: 0, x2: W, y1: H * f, y2: H * f, 'class': 'grid' }));

		this.chart.innerHTML = '';
		this.chart.appendChild(E('div', { 'class': 'bd-chart-max' }, [ bits(max / 1.15) ]));
		this.chart.appendChild(svg('svg', { viewBox: '0 0 ' + W + ' ' + H, preserveAspectRatio: 'none' }, grid.concat(h.length > 1 ? [
			svg('path', { d: area, 'class': 'area' }),
			svg('path', { d: line('rx'), 'class': 'rx' }),
			svg('path', { d: line('tx'), 'class': 'tx' })
		] : [])));
		this.chart.appendChild(E('div', { 'class': 'bd-chart-time' }, [
			E('span', {}, [ h.length ? clock(h[0].t) : '' ]), E('span', {}, [ h.length ? clock(h[h.length - 1].t) : '' ])
		]));

		const p = h[h.length - 1];
		if (p) {
			this.rateDown.textContent = bits(p.rx);
			this.rateUp.textContent = bits(p.tx);
		}
	},

	/* ---------- Wi-Fi ---------- */
	renderWifi(wireless, assoc) {
		const blocks = [];
		Object.keys(wireless || {}).sort().forEach(radio => {
			const r = wireless[radio];
			const band = this.band(r);
			(r.interfaces || []).forEach(i => {
				const cfg = i.config || {};
				if (cfg.mode && cfg.mode != 'ap') return;
				const on = !cfg.disabled && !r.config?.disabled;
				const clients = assoc.filter(a => a.ifname == i.ifname).length;
				const sw = E('input', { 'type': 'checkbox', 'class': 'bd-switch', 'checked': on ? '' : null });
				sw.addEventListener('change', ev => this.toggleWifi(i.section, ev.target.checked, cfg.ssid));

				blocks.push(E('div', { 'class': 'bd-wifi' }, [
					E('span', { 'class': 'bd-wifi-ico' + (on ? ' on' : '') }, [ ico('wifi') ]),
					E('div', { 'class': 'bd-wifi-main' }, [
						E('div', { 'class': 'bd-wifi-name' }, [ cfg.ssid || i.ifname, sw ]),
						E('div', { 'class': 'bd-sub' }, [
							band + (i.iwinfo?.channel || r.config?.channel ? ' · канал ' + (i.iwinfo?.channel || r.config.channel) : '') +
							(r.config?.htmode ? ' · ' + r.config.htmode.replace(/^[A-Z]+/, '') + ' МГц' : '') +
							' · клиентов: ' + clients
						])
					]),
					E('a', { 'class': 'bd-btn', 'href': L.url('admin/bobr/wifi') }, [ 'Настроить' ])
				]));
			});
		});

		return card('Мои сети и Wi-Fi', blocks.length ? blocks : [ E('div', { 'class': 'bd-empty' }, [ 'Wi-Fi не найден' ]) ]);
	},

	toggleWifi(section, on, ssid) {
		if (!on && !confirm('Выключить сеть «' + (ssid || section) + '»? Устройства в ней отключатся. Если вы сами подключены через неё, связь с роутером пропадёт.'))
			return location.reload();
		uci.set('wireless', section, 'disabled', on ? null : '1');
		return uci.save().then(() => ui.changes.apply(true));
	},

	/* ---------- Устройства ---------- */
	renderClients(hints, leases, arp, assoc) {
		const byMac = {};
		const add = (mac, o) => {
			mac = (mac || '').toUpperCase();
			if (!mac || mac == '00:00:00:00:00:00') return;
			byMac[mac] = Object.assign(byMac[mac] || { mac }, o);
		};

		(leases.dhcp_leases || []).forEach(l => add(l.macaddr, { name: l.hostname, ip: l.ipaddr }));
		Object.keys(hints || {}).forEach(mac => {
			const h = hints[mac];
			add(mac, { name: byMac[mac.toUpperCase()]?.name || h.name, ip: byMac[mac.toUpperCase()]?.ip || (h.ipaddrs || h.ipv4 || [])[0] });
		});
		String(arp || '').split('\n').slice(1).forEach(line => {
			const f = line.trim().split(/\s+/);
			if (f.length >= 6 && f[2] == '0x2' && /^br-|^lan/.test(f[5]))
				add(f[3], { ip: byMac[f[3].toUpperCase()]?.ip || f[0], wired: true, online: true });
		});
		assoc.forEach(a => add(a.mac, { wifi: true, online: true, wired: false, band: a.band, signal: a.signal, rate: a.rx?.rate }));

		const list = Object.values(byMac).filter(c => c.online);
		list.sort((a, b) => (b.wifi ? 1 : 0) - (a.wifi ? 1 : 0) || (b.signal || -999) - (a.signal || -999) || String(a.name || a.ip).localeCompare(String(b.name || b.ip)));

		const rows = list.map(c => E('div', { 'class': 'bd-client' }, [
			E('span', { 'class': 'bd-client-ico' + (c.wifi ? ' wifi' : '') }, [ ico(c.wifi ? 'wifi' : 'cable') ]),
			E('div', { 'class': 'bd-client-main' }, [
				E('div', { 'class': 'bd-client-name' }, [ c.name && c.name != '*' ? c.name : (c.ip || c.mac) ]),
				E('div', { 'class': 'bd-sub' }, [ [ c.ip, c.mac ].filter(x => x).join(' · ') ])
			]),
			E('div', { 'class': 'bd-client-link' }, c.wifi
				? [ E('span', { 'class': 'bd-tag' }, [ c.band ]), signalBars(c.signal) ]
				: [ E('span', { 'class': 'bd-tag' }, [ 'Кабель' ]) ])
		]));

		return card('Устройства в сети', rows.length ? rows : [ E('div', { 'class': 'bd-empty' }, [ 'Нет активных устройств' ]) ],
			E('span', { 'class': 'bd-count' }, [ String(list.length) ]));
	},

	/* ---------- Порты ---------- */
	renderPorts(devices) {
		const names = Object.keys(devices).filter(n => /^(wan|lan\d+|eth\d+)$/.test(n))
			.sort((a, b) => (a == 'wan' ? -1 : b == 'wan' ? 1 : a.localeCompare(b, undefined, { numeric: true })));
		if (!names.length) return '';

		return card('Сетевые порты', [ E('div', { 'class': 'bd-ports' }, names.map(n => {
			const d = devices[n], link = d.link || {};
			const up = link.carrier != null ? link.carrier : d.up;
			const sp = link.speed > 0 ? (link.speed >= 1000 ? link.speed / 1000 + ' Гбит' : link.speed + ' Мбит') : '';
			return E('div', { 'class': 'bd-port' + (up ? ' up' : '') }, [
				E('div', { 'class': 'bd-port-box' }, [ ico(n == 'wan' ? 'globe' : 'port'), E('i', { 'class': 'bd-port-led' }) ]),
				E('div', { 'class': 'bd-port-name' }, [ n == 'wan' ? 'WAN' : n.replace(/^lan/, 'LAN ') ]),
				E('div', { 'class': 'bd-sub' }, [ up ? (sp || 'подключён') : '—' ])
			]);
		})) ]);
	},

	/* ---------- Система ---------- */
	renderSystem(info, board) {
		const m = info.memory || {}, sw = info.swap || {};
		const used = m.total ? (m.total - (m.available || m.free)) : 0;
		const swUsed = sw.total ? sw.total - sw.free : 0;
		const load = (info.load || [0])[0] / 65536;
		const bar = (f, txt) => E('div', { 'class': 'bd-meter' }, [ E('div', { 'class': 'bd-meter-bar' }, [ E('i', { 'style': 'width:' + Math.min(100, Math.round(f * 100)) + '%' }) ]), E('span', {}, [ txt ]) ]);

		return card('О системе', [ kv([
			[ 'Нагрузка', bar(load / 4, load.toFixed(2)) ],
			[ 'Память', bar(m.total ? used / m.total : 0, Math.round(used / m.total * 100) + '% · ' + bytes(used) + ' из ' + bytes(m.total)) ],
			sw.total ? [ 'Swap', bar(swUsed / sw.total, Math.round(swUsed / sw.total * 100) + '% (' + bytes(swUsed) + ')') ] : null,
			[ 'Время работы', duration(info.uptime) ],
			[ 'Модель', board.model || '—' ],
			[ 'Прошивка', board.release?.description || '—' ],
			[ 'Ядро', board.kernel || '—' ]
		]) ]);
	},

	/* ---------- Службы ---------- */
	renderServices(states) {
		const rows = SERVICES.map((s, idx) => {
			const [ st, installed ] = states[idx] || [ {}, null ];
			if (!installed) return null;                   /* службы нет на этом роутере — не показываем */
			const inst = (st || {})[s[0]]?.instances || {};
			const known = true;
			const running = Object.values(inst).some(i => i.running);
			const btn = E('button', { 'class': 'bd-btn', 'type': 'button' }, [ 'Перезапустить' ]);
			btn.addEventListener('click', () => {
				btn.disabled = true;
				btn.textContent = 'Перезапускаю…';
				callInit(s[0], 'restart').then(() => setTimeout(() => location.reload(), 4000));
			});

			return E('div', { 'class': 'bd-svc' }, [
				E('label', { 'class': 'bd-svc-state' }, [ E('i', { 'class': running ? 'on' : (known ? 'off' : 'none') }) ]),
				E('div', { 'class': 'bd-svc-main' }, [
					E('div', { 'class': 'bd-svc-name' }, [ s[1] ]),
					E('div', { 'class': 'bd-sub ' + (running ? 'ok' : 'warn') }, [ running ? 'Работает' : (known ? 'Остановлена' : 'Не установлена') ])
				]),
				E('div', { 'class': 'bd-svc-descr' }, [ s[2],
					s[0] == 'ssclash' ? E('a', { 'href': '%s//%s:9091/settings'.format(location.protocol, location.hostname), 'target': '_blank', 'rel': 'noopener' }, [ ' Открыть панель ', ico('ext', 'small') ]) : '' ]),
				known ? btn : ''
			]);
		});

		const shown = rows.filter(r => r);
		return shown.length ? card('Службы', shown) : '';
	},

	render(data) {
		const [ ifaces, devices, wireless, hints, leases, info, board, arp, , services, assoc ] = data;

		const view = E('div', { 'class': 'bd' }, [
			E('style', {}, [ CSS ]),
			E('div', { 'class': 'bd-grid' }, [
				E('div', { 'class': 'bd-col' }, [ this.renderInternet(ifaces, devices), this.renderClients(hints, leases, arp, assoc) ]),
				E('div', { 'class': 'bd-col' }, [ this.renderWifi(wireless, assoc), this.renderPorts(devices), this.renderSystem(info, board), this.renderServices(services) ])
			])
		]);

		this.drawChart();
		poll.add(L.bind(this.pollTraffic, this), 2);
		return view;
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
BOBR_EOF
cat > /www/luci-static/resources/view/bobr/wizard.js <<'BOBR_EOF'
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
BOBR_EOF
cat > /www/luci-static/resources/view/bobr/wifi.js <<'BOBR_EOF'
'use strict';
'require view';
'require uci';
'require ui';
'require rpc';
'require bobr.common as bk';

/* «Мои сети и Wi-Fi» в духе Keenetic: одна домашняя сеть на все диапазоны, диапазоны отдельно, гостевая сеть.
 * Никаких radio0, wlan0 и названий чипов. Полная страница LuCI — в режиме эксперта. */

const callWireless = rpc.declare({ object: 'luci-rpc', method: 'getWirelessDevices', expect: { '': {} } });
const callAssoc = rpc.declare({ object: 'iwinfo', method: 'assoclist', params: [ 'device' ], expect: { results: [] } });

const GUEST_NET = '192.168.3.1';

return view.extend({
	load() {
		return Promise.all([ uci.load('wireless'), uci.load('network'), uci.load('dhcp'), uci.load('firewall'), L.resolveDefault(callWireless(), {}) ])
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
			const sub = r.dev.disabled == '1' ? 'Выключен' : [ ch ? 'канал ' + ch : null, li.clients != null ? 'устройств: ' + li.clients : null ].filter(x => x).join(' · ') || 'Включён';
			return E('div', { 'class': 'bk-row', 'style': 'flex-wrap:wrap;row-gap:0' }, [
				E('div', { 'class': 'bk-row-main' }, [ E('b', {}, [ 'Wi-Fi ' + r.band ]), E('span', {}, [ (r.band == '2,4 ГГц' ? 'Дальше бьёт, для умных устройств · ' : 'Быстрее рядом с роутером · ') + sub ]), E('div', {}, [ link ]) ]),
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
		const gBody = E('div', { 'class': 'bk-grid' }, [ bk.field('Имя гостевой сети', f.gSsid), bk.field('Пароль', f.gKey, 'Можно оставить пустым — сеть будет открытой.') ]);
		const syncG = () => { gBody.style.display = f.gOn.checked ? '' : 'none'; };
		f.gOn.addEventListener('change', syncG); syncG();
		const guest = bk.card('guest', 'Гостевая сеть', 'Интернет для гостей. Ваши компьютеры, телефоны и сам роутер им не видны.', [ gBody ], f.gOn);

		this.err = E('p', { 'class': 'bk-err' });
		const save = E('button', { 'class': 'bk-btn primary', 'type': 'button', 'click': ui.createHandlerFn(this, 'save') }, [ 'Сохранить' ]);

		return bk.page('Мои сети и Wi-Fi', 'Защита от ошибок: если после сохранения Wi-Fi не заработает, роутер сам вернёт прежние настройки через полторы минуты. Меняете имя или пароль, сидя на Wi-Fi, — переподключитесь к сети за это время.', [
			home, bands, guest, this.err,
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

		return bk.applyWithDialog(() => bk.wifiHealthy(!wifiOff), 'Применяем настройки Wi-Fi').then(res => {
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
BOBR_EOF
cat > /www/luci-static/resources/view/bobr/internet.js <<'BOBR_EOF'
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
BOBR_EOF
cat > /www/luci-static/resources/view/bobr/devices.js <<'BOBR_EOF'
'use strict';
'require view';
'require uci';
'require ui';
'require rpc';
'require poll';
'require bobr.common as bk';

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
			const row = E('div', { 'class': 'bd2-item' + (x.online ? ' on' : ''), 'style': 'cursor:pointer' }, [
				E('span', { 'class': 'bd2-ico' }, [ bk.ico(x.wifi ? 'device' : 'laptop') ]),
				E('div', { 'class': 'bd2-main' }, [
					E('div', { 'class': 'bd2-name' }, [ x.label || x.name || 'Без имени', x.pinned ? E('span', { 'class': 'bd2-pin' }, [ 'постоянный IP' ]) : '' ]),
					E('div', { 'class': 'bd2-meta' }, [ [ x.online ? how : 'не в сети', x.ip, x.signal ? x.signal + ' дБм' : null, x.mac ].filter(v => v).join(' · ') ])
				])
			]);
			row.addEventListener('click', () => this.edit(x));
			this.box.appendChild(row);
		});
	},

	edit(x) {
		const name = bk.input(x.label || x.name || '', 'например, Телевизор');
		const pin = bk.check('Всегда выдавать этот IP-адрес', !!x.pinned);
		const ip = bk.input(x.pinned || x.ip || '');
		const ipBox = bk.field('IP-адрес', ip, 'Пригодится для проброса портов и правил. Должен быть из вашей сети, например ' + (x.ip || '192.168.1.50') + '.');
		const sync = () => { ipBox.style.display = pin.box.checked ? '' : 'none'; };
		pin.box.addEventListener('change', sync); sync();
		const err = E('p', { 'class': 'bk-err' });

		ui.showModal('Устройство', [
			bk.style(),
			E('div', { 'class': 'bk', 'style': 'margin:0' }, [
				E('p', { 'style': 'color:var(--b-muted);margin:0 0 14px' }, [ x.mac ]),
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
BOBR_EOF
cat > /www/luci-static/resources/bobr/common.js <<'BOBR_EOF'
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
.bk-err { color: var(--err); font-size: 13.5px; margin: 6px 0 0; min-height: 1em; line-height: 1.4; }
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

	uptime(sec) {
		sec = +sec || 0;
		const d = Math.floor(sec / 86400), h = Math.floor(sec / 3600) % 24, m = Math.floor(sec / 60) % 60;
		return (d ? d + ' д ' : '') + (d || h ? h + ' ч ' : '') + m + ' мин';
	}
});
BOBR_EOF
cat > /www/luci-static/resources/view/bobr/update.js <<'BOBR_EOF'
'use strict';
'require view';
'require ui';
'require fs';
'require bobr.common as bk';

/* «Обновление темы»: сверяет установленный коммит с веткой main на GitHub и ставит новую версию в один клик. */

const CSS = `
.bu-list { display: grid; gap: 2px; }
.bu-item { display: flex; gap: 12px; padding: 10px 0; border-top: 1px solid var(--ls); }
.bu-item:first-child { border-top: 0; }
.bu-dot { width: 9px; height: 9px; border-radius: 50%; background: var(--a); margin-top: 6px; flex: 0 0 9px; }
.bu-item.old .bu-dot { background: var(--l); }
.bu-item b { display: block; font-weight: 600; font-size: 14px; line-height: 1.35; }
.bu-item span { color: var(--m); font-size: 12.5px; }
.bu-log { white-space: pre-wrap; font: 12px/1.45 var(--b-mono, ui-monospace, Menlo, monospace); background: var(--chip); border-radius: 10px; padding: 10px 12px; max-height: 220px; overflow: auto; }
`;

function when(iso) {
	try { return new Date(iso).toLocaleString('ru-RU', { day: 'numeric', month: 'long', hour: '2-digit', minute: '2-digit' }); }
	catch (e) { return iso; }
}

return view.extend({
	load() {
		return L.resolveDefault(fs.exec('/usr/libexec/bobr-update', [ 'check' ]), {}).then(r => {
			try { return JSON.parse(r.stdout || '{}'); } catch (e) { return {}; }
		});
	},

	render(d) {
		const commits = Array.isArray(d.commits) ? d.commits : null;
		const cur = d.installed || '';
		const latest = commits && commits[0];
		const idx = commits ? commits.findIndex(c => cur && c.sha.indexOf(cur) == 0) : -1;
		const newer = commits ? (idx > 0 ? commits.slice(0, idx) : idx < 0 ? commits : []) : [];
		/* слияния PR в списке не показываем и не считаем — в них нет своих изменений */
		const real = c => !(c.parents && c.parents.length > 1);
		const newCount = newer.filter(real).length;
		/* новее только слияния PR — по содержимому это та же версия */
		const fresh = !!latest && (idx == 0 || (idx > 0 && newCount == 0));

		try { localStorage.setItem('bobr-upd', JSON.stringify({ t: Date.now(), avail: !!(latest && !fresh) })); } catch (e) {}

		let state;
		if (!commits)
			state = bk.status('err', 'Не удалось связаться с GitHub', 'Проверьте интернет на роутере и попробуйте позже.');
		else if (fresh)
			state = bk.status('ok', 'Установлена последняя версия', 'от ' + when(latest.commit.committer.date));
		else if (!cur)
			state = bk.status('info', 'Тема ставилась вручную — версия неизвестна', 'Можно поставить последнюю версию, дальше обновления будут отслеживаться.');
		else
			state = bk.status('info', 'Доступно обновление', idx > 0 ? 'Новых изменений: ' + newCount : 'Новых изменений: больше ' + commits.filter(real).length);

		this.err = E('p', { 'class': 'bk-err' });
		this.logBox = E('div', { 'class': 'bu-log', 'style': 'display:none' });
		const btn = E('button', { 'class': 'bk-btn primary', 'type': 'button', 'disabled': (latest && !fresh) ? null : '' }, [ fresh ? 'Обновлять нечего' : 'Обновить тему' ]);
		if (latest) btn.addEventListener('click', ui.createHandlerFn(this, 'apply', latest.sha, btn));

		const list = commits ? E('div', { 'class': 'bu-list' }, commits.filter(real).slice(0, 8).map((c, i) => E('div', { 'class': 'bu-item' + (newer.includes(c) ? '' : ' old') }, [
			E('i', { 'class': 'bu-dot' }),
			E('div', {}, [ E('b', {}, [ c.commit.message.split('\n')[0] ]), E('span', {}, [ when(c.commit.committer.date) + (cur && c.sha.indexOf(cur) == 0 ? ' · установлена' : '') ]) ])
		]))) : '';

		return bk.page('Обновление темы', 'Тема «Бобр» обновляется прямо с GitHub. Настройки роутера при этом не меняются.', [
			E('style', {}, [ CSS ]),
			bk.card('spark', 'Версия темы', '', [ state, this.logBox, this.err, E('div', { 'class': 'bk-actions' }, [ E('span'), E('div', { 'class': 'bk-right' }, [ btn ]) ]) ]),
			commits ? bk.card('clock', 'Последние изменения', 'Синим отмечено то, чего у вас ещё нет.', [ list ]) : ''
		]);
	},

	apply(sha, btn) {
		btn.disabled = true;
		this.err.textContent = '';
		this.logBox.style.display = '';
		this.logBox.textContent = 'Скачиваем и устанавливаем…';
		return fs.exec('/usr/libexec/bobr-update', [ 'apply', sha ]).then(() => {
			const until = Date.now() + 180000;
			const tick = () => L.resolveDefault(fs.read('/tmp/bobr-update.log'), '').then(log => {
				this.logBox.textContent = (log || 'Скачиваем и устанавливаем…').replace(/^start [0-9a-f]+\n?/, '');
				this.logBox.scrollTop = this.logBox.scrollHeight;
				if (/BOBR-OK/.test(log)) {
					try { localStorage.removeItem('bobr-upd'); } catch (e) {}
					this.logBox.textContent += '\nГотово. Страница перезагрузится…';
					return setTimeout(() => location.reload(), 2500);
				}
				if (/BOBR-FAIL/.test(log)) { btn.disabled = false; this.err.textContent = 'Не получилось обновить — подробности выше.'; return; }
				if (Date.now() > until) { btn.disabled = false; this.err.textContent = 'Обновление идёт слишком долго. Обновите страницу через минуту.'; return; }
				setTimeout(tick, 2000);
			});
			setTimeout(tick, 2000);
		}).catch(e => { btn.disabled = false; this.err.textContent = e.message; });
	},

	handleSaveApply: null,
	handleSave: null,
	handleReset: null
});
BOBR_EOF
cat > /usr/libexec/bobr-update <<'BOBR_EOF'
#!/bin/sh
# Обновление темы «Бобр» с GitHub из веб-интерфейса.
#   bobr-update check        — JSON: установленный коммит и последние коммиты ветки main
#   bobr-update apply <sha>  — в фоне скачать установщик этого коммита и выполнить; ход — в /tmp/bobr-update.log
REPO="I22rusIBarney/luci-theme-bobr"
STATE=/etc/bobr-theme.sha
LOG=/tmp/bobr-update.log

fetch() {
	wget -q -T 20 -O - "$1" 2>/dev/null || uclient-fetch -q -T 20 -O - "$1" 2>/dev/null
}

case "$1" in
check)
	cur=$(cat "$STATE" 2>/dev/null | tr -cd '0-9a-f')
	commits=$(fetch "https://api.github.com/repos/$REPO/commits?sha=main&per_page=10")
	case "$commits" in "["*) ;; *) commits=null ;; esac
	printf '{"installed":"%s","commits":%s}\n' "$cur" "$commits"
	;;
apply)
	sha=$(echo "$2" | tr -cd '0-9a-f')
	[ ${#sha} -ge 7 ] || { echo "bad sha"; exit 1; }
	echo "start $sha" > "$LOG"
	(
		if fetch "https://raw.githubusercontent.com/$REPO/$sha/install-bobr-theme.sh" > /tmp/bobr-install.sh && [ -s /tmp/bobr-install.sh ] && head -1 /tmp/bobr-install.sh | grep -q '^#!/bin/sh'; then
			if sh /tmp/bobr-install.sh >> "$LOG" 2>&1; then
				echo "$sha" > "$STATE"
				echo "BOBR-OK" >> "$LOG"
			else
				echo "BOBR-FAIL установщик завершился с ошибкой" >> "$LOG"
			fi
		else
			echo "BOBR-FAIL не удалось скачать установщик с GitHub" >> "$LOG"
		fi
		rm -f /tmp/bobr-install.sh
	) </dev/null >/dev/null 2>&1 &
	echo started
	;;
*)
	echo "usage: $0 check | apply <sha>"; exit 1
	;;
esac
BOBR_EOF
cat > /usr/share/luci/menu.d/luci-app-bobr-dashboard.json <<'BOBR_EOF'
{
	"admin/status/dashboard": {
		"title": "Панель",
		"order": -1,
		"action": {
			"type": "view",
			"path": "bobr/dashboard"
		},
		"depends": {
			"acl": [
				"luci-app-bobr-dashboard"
			]
		}
	},
	"admin/bobr": {
		"title": "Простые настройки",
		"order": 15,
		"action": {
			"type": "firstchild"
		}
	},
	"admin/bobr/internet": {
		"title": "Интернет",
		"order": 10,
		"action": {
			"type": "view",
			"path": "bobr/internet"
		},
		"depends": {
			"acl": [
				"luci-app-bobr-wizard"
			]
		}
	},
	"admin/bobr/wifi": {
		"title": "Мои сети и Wi-Fi",
		"order": 20,
		"action": {
			"type": "view",
			"path": "bobr/wifi"
		},
		"depends": {
			"acl": [
				"luci-app-bobr-wizard"
			]
		}
	},
	"admin/bobr/devices": {
		"title": "Список устройств",
		"order": 30,
		"action": {
			"type": "view",
			"path": "bobr/devices"
		},
		"depends": {
			"acl": [
				"luci-app-bobr-wizard"
			]
		}
	},
	"admin/bobr/wizard": {
		"title": "Мастер настройки",
		"order": 40,
		"action": {
			"type": "view",
			"path": "bobr/wizard"
		},
		"depends": {
			"acl": [
				"luci-app-bobr-wizard"
			]
		}
	},
	"admin/bobr/update": {
		"title": "Обновление темы",
		"order": 50,
		"action": {
			"type": "view",
			"path": "bobr/update"
		},
		"depends": {
			"acl": [
				"luci-app-bobr-update"
			]
		}
	}
}
BOBR_EOF
cat > /usr/share/rpcd/acl.d/luci-app-bobr-dashboard.json <<'BOBR_EOF'
{
	"luci-app-bobr-dashboard": {
		"description": "Панель темы «Бобр»",
		"read": {
			"ubus": {
				"luci-rpc": [
					"getHostHints",
					"getDHCPLeases",
					"getNetworkDevices",
					"getWirelessDevices"
				],
				"iwinfo": [
					"assoclist",
					"info"
				],
				"network.interface": [
					"dump"
				],
				"system": [
					"info",
					"board"
				],
				"service": [
					"list"
				]
			},
			"file": {
				"/proc/net/arp": [
					"read"
				],
				"/etc/init.d/ssclash": [
					"list",
					"read"
				],
				"/etc/init.d/podkop": [
					"list",
					"read"
				],
				"/etc/init.d/jarvis-music": [
					"list",
					"read"
				],
				"/etc/init.d/dnsmasq": [
					"list",
					"read"
				]
			},
			"uci": [
				"wireless",
				"luci"
			]
		},
		"write": {
			"ubus": {
				"luci": [
					"setInitAction"
				]
			},
			"uci": [
				"wireless"
			]
		}
	},
	"luci-app-bobr-wizard": {
		"description": "Простые настройки темы «Бобр»: мастер, интернет, Wi-Fi, устройства",
		"read": {
			"uci": [
				"network",
				"wireless",
				"system",
				"luci",
				"dhcp",
				"firewall"
			],
			"ubus": {
				"luci-rpc": [
					"getHostHints",
					"getDHCPLeases",
					"getWirelessDevices",
					"getNetworkDevices"
				],
				"iwinfo": [
					"assoclist",
					"info"
				],
				"network.interface": [
					"status",
					"dump"
				],
				"network.device": [
					"status"
				],
				"system": [
					"board",
					"info"
				],
				"file": [
					"exec"
				],
				"network.wireless": [
					"status"
				]
			},
			"file": {
				"/bin/ping": [
					"exec"
				],
				"/bin/ping *": [
					"exec"
				]
			},
			"cgi-io": [
				"exec"
			]
		},
		"write": {
			"uci": [
				"network",
				"wireless",
				"system",
				"luci",
				"dhcp",
				"firewall"
			],
			"ubus": {
				"luci": [
					"setPassword"
				]
			}
		}
	},
	"luci-app-bobr-update": {
		"description": "Обновление темы «Бобр» с GitHub",
		"read": {
			"file": {
				"/usr/libexec/bobr-update check": [
					"exec"
				],
				"/tmp/bobr-update.log": [
					"read"
				]
			}
		},
		"write": {
			"file": {
				"/usr/libexec/bobr-update apply *": [
					"exec"
				]
			}
		}
	}
}
BOBR_EOF
cat > /www/luci-static/bobr/manifest.json <<'BOBR_EOF'
{
	"name": "Роутер",
	"short_name": "Роутер",
	"description": "Веб-интерфейс роутера (LuCI, тема «Бобр»)",
	"start_url": "/cgi-bin/luci/",
	"scope": "/",
	"display": "standalone",
	"background_color": "#0e131a",
	"theme_color": "#2a6df4",
	"lang": "ru",
	"icons": [
		{ "src": "icon-192.png", "sizes": "192x192", "type": "image/png", "purpose": "any" },
		{ "src": "icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "any" },
		{ "src": "icon-512.png", "sizes": "512x512", "type": "image/png", "purpose": "maskable" }
	]
}
BOBR_EOF
# base64 -d есть не во всех сборках BusyBox; тогда декодируем через ucode (он есть в OpenWrt 23.05)
bobr_unb64() {
  if command -v base64 >/dev/null 2>&1; then base64 -d > "$1"
  else ucode -e 'import { stdin, stdout } from "fs"; stdout.write(b64dec(replace(stdin.read("all"), /[^A-Za-z0-9+\/=]/g, "")));' > "$1"; fi
}
bobr_check() { [ "$(wc -c < "$1" 2>/dev/null)" = "$2" ] || { echo "    Иконка $1 не распаковалась — тема работает, но без иконки приложения."; rm -f "$1"; }; }
bobr_unb64 /www/luci-static/bobr/icon-180.png <<'BOBR_B64' || true
iVBORw0KGgoAAAANSUhEUgAAALQAAAC0CAMAAAAKE/YAAAADAFBMVEX///8bS8UgV9VelPkcTska
SsMeU88dUMsbTcchWNcqbfSIt/8eUs4hWtkaScEpavCDsf0fVNEfVtNkmfkjXd0WQrZil/pBf/cY
Rbt0pfszbeeHtf5clPlPifglYuUZR752qPwjXt9onPpglvluofsmZOdZkfklYeM1dvZbkvkXQ7kd
UcxGgveJtv5Ujfl7qvwkX+EiW9t2pvtSjPhNh/dRivfp7/9rn/s6c+v2+f8ucfVXj/gmZen4+v+G
sv16qfsvaOPn7v87efYZSMBwovpLhfeGtP5NiPhDgPe/0veBsP0fVdF4qPs4ePby9v82cOrl7P9y
o/s8e/ZtoPpIhfiItf5qnfozdPVmmvp9rf05cuooYd8xc/UfVdLj6/8sb/RAffYnZ+wlXdotZuH+
/v8rZN8+ffdLhvjs8f86dO1FgfcxauUYRr0kW9ju8/8pY+JcjO6Is/0mYN5onftIg/Z9q/uArvx7
rP0wcvUoYNw4d/UqZeUTO61zpfxYkPk+d+4oae54qvwVPrI2b+hWj/kdT8lFf/Q2cu5/r/1wo/wV
QLQua+pPh/YwcPIuaefA1Porau1Ri/k+e/WEs/4yb+5Lg/QqZ+gzburq8P9Ui/e70Ph/rPsraeqx
x/UtbfFkm/sUPbD09/87cOeBrvxCfPJPhvOJtP0pbPI7d/G1yvb5+//6/P84dfGDr/v8/f8+evJW
jfa+0vk1dPI4buTz9/+90vzh6f8tbe+4zfZIf/Hg6P8ubO1unveWt/ozcfHm7vw/depVhu1Deu6s
xvhPg+6txPRzovhPgOpdkPWzy/lIfOy4zvpNfedpmvY4a+FbiesjxWBilfVZhuglWtbK2vulwPdF
eNwlXc9JeeIjV9PY5PspZ+o2aNxCdOQhV8k+cNVGeOg9cd5Gc9Rkku01atcYS7x9o/AaTb9Ca87S
3/qfue5Xg+J0mugeU8U+ZsiWtO+IrPKPsPM5YcRpkeMcUMIiU86Hpum+6dlJzn1e04512Z+b4b19
2qaH3K3/S9UbV/kznwNqAAABAHRSTlP/////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////fvXoqAAA
IGxJREFUeNrV3QtcVVW+B/DtaGnllI0zlqKVzzQtG9KkLGTM9zN8P3pYPtHxgaEFTpKjYg4IieCb
LBTTJhIlUwwUOIIIApGcUtJ8oBSPO8I4Oa97P5/7f6y19tr7HPAwaffyPwfhfPJTX3/999prr7PP
0rjHrMfF83FLjR//+Hgvr0FeXoFQvlQtWrQYNmzYzp1LoSZPXrKkJ1a/ESNGeEO1bu3v7z9gQKcB
ncaOHdunz4QJEzp0mDRpUkuojlCN20J169Kly/K+ffs+8cRTTz21vne7doMHD549e+C4cUE9evSY
O2TIA1CzZs0aM2ZM//4hISFdu3adOPGll9569tlnX3311bvvNu65x862meHpNX68zQy1k9FLJwtz
PzZ7oxnVjCazQLcy0d26LF+OZhM9G9ADx/XQ0WQeSeiJiJZmK1pEbTdDeY3fHRgo2WTGpFE9eRsn
LdEUtP9aMCN6rB50K1Q3bozmbpQ0odevb0foXmAO0pKeNgbRIy1Bs/kjo27z42wej+bdMmo0JyaK
9li6hND9+on2YDQEPWCsTHqSRMuk0dylrxXNZkQPGYLqadHRZndg0G9J9Ec6msC1mYkt2gPVaOak
Eb2kXz+RdGvR0jZ0S9XSEm12hzQPHCiDRvM0Niv0W67ox2s3w3M3mqEsUUs0qRXaWwVt6Y5JendY
WpqD7oVoPgznspm7Q7U0Ba2hvRjsVZd5t272le2xU7THEtEe2uDBaP0wbMlmbunljN6yhdG9evUS
Y8dcKGzoafbDUAv6PoPMXvd4eQmwl928WyulTkyUSW/bhmqtpVtr3aEfhpbuWM4D3panJHq2Cnou
Bx0tmyMEzSYazPcZXgjGYq6XHDN43LCapZqSTuSgCU1jh3kcetAdffWW7tWLW1oOeNMU2qWlP3of
k/ZSRWay12E2oxbtsU20x4gR1p4e6w7dmNG2M0tEL/MwxLEDzdP4MBypdweg33dBe0nz+FrMu9VI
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
BOBR_B64
bobr_check /www/luci-static/bobr/icon-180.png 9405
bobr_unb64 /www/luci-static/bobr/icon-192.png <<'BOBR_B64' || true
iVBORw0KGgoAAAANSUhEUgAAAMAAAADACAMAAABlApw1AAADAFBMVEX///+ItP0hWdiJtf6It/8c
TskdUMsbTccfVdIbTMUfVNAkYOF3qPwaScEeUs4ZR75bkvl5qPx2pvxOifghWtr9/v8YRbxwo/tr
nvtFgvcoau8jXd6Esv0iXNwhWNZZkflDgPdflflXj/gdT8olYuQgVtQXRLpHg/czdPVom/pJhfhg
lvplmfpvoft7qfxsoPsmY+VMh/gxc/WAsP08evYqZuZpnfpQifjs8v8gVtNUjPeCsP0aSsJRi/hz
pPt/rvwqbfTp7//1+P9mm/o/fffw9P8nX9xXkPmGs/4zbedil/ldlPk6cusnZ+wZSL/m7f83d/YW
QLS/0/n7/P9Bf/cuZuI9fPZLhvcdUcxKg/Z8q/xUjvnj6/83cOk5efaGsv02dfUeU84pa/IeU89y
o/owaeR9rf0rZODi6v8ucPUpae2Gtf4XQ7iCrvxzpvwbS8MtZ+RSjPkoYuLz9v9dk/gjXt8vcvUo
Z+omZOcVPrI3ceuEsfwtb/Qsaekua+wWQrYkXNp/rPs7dOy/0vczbuonYN8TO605ePUkW9gvaudN
h/YgV9Vaiew5b+Uwbu4mZeklXtu80fgrYt5uoPorbO8rbvQxcPFCfvVDe/A0ce42c/FHgPQeUcxO
hfM5dO4dUctimfo/e/VXjfZHfvC5z/g6cek+du46d/EtbvJ7rP1Aee95q/23zPayyfbn7v/3+f++
0/wUPbD2+P9RiPb4+v/5+//q8P82b+jk7P89cufg6P9NgvBwoPdNf+o4bOJcjO48efMiWNVsnPY0
a+VKeuZilfYaS8OsxPV1pfqvxvXm7vxekPNnmPa0y/mVt/pHeN9CdeatxvhRgelVhetDeOpbh+gZ
TL4lWtUixV9Dddg3bNdIfOs1aN3T4PwlXM5/qvvG1/tTfNcgVshTiPJWg+UeUcI9cdwpYdedufOM
sPakwPeEo+dOdtKEqfJwmu6YuPdmkOeTsO15oe9JcMza7fBzl+Oiueyp5MmV37kvyWi/6thHzXp2
2aBCzHhCzXmIWf5xn3jEAAABAHRSTlP/////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////fvXoqAAA
JatJREFUeNrVnQlcl3Wexx+yNI0Y0HXUGRpTZ/JG0zVRU3M082Aax8YDzau8irWsyGYlXUVNdMIV
NMVbMbAUyl1KBw/wXFAgRbBGRaHFFHA5dMpm9nrt9/idz/+P/rFx58X3efjD3/P9+R6/63me3995
0Js1aIBflkUMa+CHNgUsmKwf2Jw5A8lmTgALCQkJ8vf3bwo2AK1FixZdu64Ba9nyKbDBYF26dBkB
1rlzmzYjR44MDGwN1rZt24kT+77xxhv9+/du1uxJsHHjOnVq3759q1aPP/5bsCFjx/492PLly0eN
mjp1aocOPXrMm/fKK+++++4Hzzzj3I1fC/HgjwJ+FjBzJvOH+PsbClqgAuDvRgI6CgFdlIDAQFRA
/Cigf//+zUjAOCngcRIwZMgQU0CHOwhAbjw8/S/5hQZSEEURYAUTOAJBQf5BJOA14J+OAjAA3bo9
ZQjYjvydOQBKQN++yO8ZgMeZXwkQAUAByO8SANwP+gkdPvBHRakUWjxBKjACMF2mULeWUgDz6wwK
FBnUt2/f/iigtxUAKWDsWFQw2SODPjAENPB7MALhG6CEBl75Gyh+khCFAua4IhAiMiibMmi6EtBS
lcD2EWYGMX9bGYDemELjUADxGwK8lQDxv+RYAfDD089LAPzcIUD+qDmWgBBKIVJAAqZPFyVAEejI
ERhBAtqoEmgrM+gN5l9JAtrrAKwfYtewUQLIjwIiHozAACj4BxHXiwQ/MwQkIMpMIeIHy5YZJAOw
hktAC+hMAgK9CVhJAjq1123QEFuA4OcSeOYjFBABAkjFgyoCDbyZH2eRi58ULKYaCAENooazkX+6
1Yp6lIDipxIQNbxypZVBgh8FTJb8LAD4P/oA+F9ygP9BP+L3i2B8P+/8rGHKFFOBLUA1QtksYLoI
gCFgu5FBkdwEtW3bV5fASlkCrVjAEBmAyZOpDZICIAAfgbEAhI+IUPlfSwBUQ+QOgUohUsARGMAR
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
BOBR_B64
bobr_check /www/luci-static/bobr/icon-192.png 10748
bobr_unb64 /www/luci-static/bobr/icon-512.png <<'BOBR_B64' || true
iVBORw0KGgoAAAANSUhEUgAAAgAAAAIACAMAAADDpiTIAAADAFBMVEX///8XRLoZSMAhWdgdUcwc
T8ofVdIeUs4gWNYdUMsfVNEhWtqArvwaS8RUjPg0dfUkYOJ5qPtWjvhAffZYkPgpau89evYmZOcg
VtMqbfRonPp3p/v6/P8ZR74eU89akfiItP1PifgbTcaIt/8cTccbTMU+fPZCf/czbecjX+A3d/Yu
cfX2+f8gV9RDgPciXNxkmfpflPiHtv74+v8cTshMiPhmm/ppnftKhvjh6f9glvpil/kkXNoWQrdt
n/oYRrx1pftNhvYpa/J0pfyJtf6GtP4aSsJFgfdvofsnYd8xc/UlYuVxovp7qvyDsPwtb/VOiPc2
cOro7/+Es/4nZuqCsP1Rivdrnvtflfo5ePb09//r8f9clPonZ+y/0/g6c+waScFIhPjj6/8uZ+JI
gvYoYN2+0fd9rf3y9v/t8v/v9P8jXd0yc/QjXt46evaCsv1Gg/hckvh6qfwpae1/r/1zo/qGsv04
cusmXtwubOwxa+VZkvouaOVRi/goYuIsZOA8du1AeO9Wj/l7rP1/rPsUPa99q/wqaOozbuoVQLQu
aukrbvT9/f8kWtdsoPtDfPEqZuZLhPaHtf5ci+0wb/A6cOZvo/z+/v8VPrJGf/SEsf02b+grY946
cel4qv12qPxyo/s1cezp7/8qZ+gXQ7g4bONQh/WvxvYrZeLm7f+Jtv46dvFLgvM4dO/k7P8sbfFi
mfvl7f9xpPwTOqw0cfAoZOUWQbUwaeO2zPa7z/eyyPa80fs9c+kxbu0xcfNSjPm+0/uJtP09efJH
f/BNf+sbTMRtnffA1Ps2dPJKeeWsxPZGeutYiO1Cduhxofhjlve3zvmWt/o5dvNbiOpThOstbe8i
xV9UivVPgu5omvdQhvIpYNg2aN0aTr+zyvkYSrtHed0lXdE1a9hZjvUjWcthk/MgVsdYheZdjvFR
f+YdUsNqmfRDdNc8b+FDdOE9cdg7btPP3Pra5/miv/h/o+uIqu9pkOKVs+9ymuqfuvGOsfZn1ZSY
4Lux5s5BzHcXSNjZCZqbAAABAHRSTlP/////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////////////
////////////////////////////////////////////////////////////////////fvXoqAAA
vBJJREFUeNrtvQmYldWV711fJHEIAYtyCngDmAQQWwJEQYFLQxODGAaJAw60xFigJgZFZRShMPUB
FwMlCvqVgIp2AVEMNBdbZrWgC5kVsYtJFAhRg5gwQ3Xf+3xr2vN+33OKSduq/Z465xTydBt///Vf
a6+93/3m/DDDeBWG/fnDlub3li1fjY6WPODzaRn6y9PXwWjQoMHTTzdQY1AwnpdxC43u3bvfUtMd
9/IYLaObHg8//HCuGvVodDCjU6dOL9GY9+yz19tjQnsevWS0plEXRysczfVoq0cbGrfR6N279wA1
6qtxwQUXPHHBBXX0qAXjLRyP42hI40YYV+txDYy71XiIRmcazWg05pGHoxGNi2T0x3E7jqZq1Fbj
gRt4LFt2hYwePZ7k8X0cOVkI4KT5t3T485cs+D+v+HfvXtNXQCFcSgHdrGH4iwIcAQj/efNc/hNY
Ab0mtLcUUDcLASj+LXoPuG1Ab7pc/p4AjAI0f08A10y8xuL/UMjfEgCxb9Sf+dsCqG3xf0DxVwro
oQTw/WwEkE38t4zyf1Xzb2nx1yMb/iSB7jKiHjA6VIDH31KAxf8ll//1YgAggV6te9Xt1bqu4p+N
AAC/coDHtAVcICMigMcfdxTg8gf88Mp/KBBA47gAUAGBAIB/U8X/gZB/D4t/kgAgfBEzvDHvH54w
/1dPhv/zz3fvXkkFPOzxr+fzBwHAm8a/fkJ7kwImtC5rX5csoG7dbBSgEkDv3mwAOgdcEAiglhLA
4wkCuEYMYCJI4KGsBdC/UWn/0sABLP4kgAc0/ywF8CqDb/lDP/5bZsf/VcX/1Uz8Awlkyb+mUwSM
Tub/os//JeTPAujKDiAG0H5CrzJADwqAy+EfE4BVA5ACVA3wWNwAaikBPO4JwPDvKA5w90TtAJ1D
AeTlaQWY/K/43y78N8JlGcADD9gVgCggRQCvsgG0fFXz/6HD/4fMOTP/VzX/n8X5h0ZwYvxHhyWA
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
QmCC
BOBR_B64
bobr_check /www/luci-static/bobr/icon-512.png 49251
chmod 755 /usr/libexec/bobr-update
# Русский язык: перевод LuCI и всех установленных приложений luci-app-*
bobr_ru() {
  [ "$BOBR_NO_RU" = 1 ] && return 0
  if command -v apk >/dev/null 2>&1; then
    bobr_add() { apk add "$1" >/dev/null 2>&1; }; bobr_list() { apk info 2>/dev/null; }; bobr_upd() { apk update >/dev/null 2>&1; }
  elif command -v opkg >/dev/null 2>&1; then
    bobr_add() { opkg install "$1" >/dev/null 2>&1; }; bobr_list() { opkg list-installed 2>/dev/null | cut -d" " -f1; }; bobr_upd() { opkg update >/dev/null 2>&1; }
  else return 0; fi
  echo "Ставлю русский язык (нужен интернет на роутере)..."
  if ! bobr_upd; then
    echo "    Нет доступа к репозиторию OpenWrt: русский язык не установлен. Тема работает, запустите установщик ещё раз, когда появится интернет."
    return 0
  fi
  ok=""; for p in luci-i18n-base-ru $(bobr_list | sed -nE "s/^luci-app-(.+)$/luci-i18n-\1-ru/p" | sort -u); do
    bobr_add "$p" && ok="$ok ${p#luci-i18n-}"
  done
  uci set luci.main.lang=ru
  echo "    Русский язык включён:${ok:- нет пакетов}" | sed "s/-ru//g"
}
bobr_ru || true
uci set luci.themes.Bobr=/luci-static/bobr
uci set luci.main.mediaurlbase=/luci-static/bobr
uci commit luci
rm -rf /tmp/luci-*
/etc/init.d/rpcd restart
echo "Готово: тема «Бобр» и Панель установлены."
echo "Выйдите из веб-интерфейса и войдите снова, затем обновите страницу: Cmd+Shift+R."
echo "Поставили новое приложение LuCI? Запустите установщик ещё раз, чтобы перевести и его."
echo "Вернуть стандартную тему:  sh /root/install-bobr-theme.sh --remove"
