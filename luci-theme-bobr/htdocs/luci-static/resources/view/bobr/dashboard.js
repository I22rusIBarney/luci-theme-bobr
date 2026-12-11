'use strict';
'require view';
'require rpc';
'require poll';
'require uci';
'require ui';
'require fs';
'require bobr.common as bk';
'require bobr.oui as oui';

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
.bd-title { display: flex; align-items: center; justify-content: space-between; gap: 12px; margin: 0 0 12px; font-size: 16.5px; font-weight: 650; letter-spacing: -.005em; color: var(--t); }
.bd-title a { font-size: 14px; font-weight: 550; color: var(--a); text-decoration: none; }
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
.bd-chart .area { stroke: none; }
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
.bd-switch { appearance: none !important; -webkit-appearance: none !important; width: 44px !important; height: 26px !important; min-width: 44px !important; min-height: 0 !important; margin: 0 !important; padding: 0 !important; border: 0 !important; border-radius: 999px !important;
	background: var(--l) !important; position: relative !important; cursor: pointer; transition: background .2s; flex: 0 0 auto; box-shadow: none !important; outline: none; vertical-align: middle; }
.bd-switch::before { display: none !important; content: none !important; }
input.bd-switch::after, input.bd-switch:checked::after { content: "" !important; position: absolute !important; top: 3px !important; left: 3px !important; right: auto !important; bottom: auto !important; width: 20px !important; height: 20px !important; margin: 0 !important; border: 0 !important; border-radius: 50% !important;
	background: #fff !important; box-shadow: 0 1px 3px rgba(0,0,0,.3) !important; transition: transform .2s; -webkit-mask: none !important; mask: none !important; transform: none; }
input.bd-switch:checked { background: var(--ok, #12a150) !important; }
input.bd-switch:checked::after { transform: translateX(18px) !important; }
.bd-client { cursor: pointer; }
.bd-client:active { opacity: .7; }
.bd-client-name.guess { color: var(--m); font-weight: 500; }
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
.bd-svc-name { font-weight: 600; }
.bd-svc-descr { font-size: 13px; color: var(--m); margin-top: 2px; line-height: 1.4; }
.bd-svc-descr a { white-space: nowrap; }
/* Главный блок: состояние интернета поверх живого графика трафика */
.bd-hero { grid-column: 1 / -1; padding: 22px 24px 0; overflow: hidden; }
.bd-hero-top { display: flex; justify-content: space-between; align-items: flex-start; gap: 18px 32px; flex-wrap: wrap; }
.bd-hero-state { display: flex; align-items: center; gap: 12px; font-size: 26px; font-weight: 700; letter-spacing: -.015em; line-height: 1.15; }
.bd-hero-dot { width: 12px; height: 12px; border-radius: 50%; flex: 0 0 12px; background: var(--ok); box-shadow: 0 0 0 5px color-mix(in srgb, var(--ok) 20%, transparent); }
.bd-hero.down .bd-hero-dot { background: var(--err); box-shadow: 0 0 0 5px color-mix(in srgb, var(--err) 20%, transparent); }
.bd-hero-note { margin: 6px 0 0 24px; color: var(--m); font-size: 14px; line-height: 1.45; max-width: 46ch; }
.bd-speeds { display: flex; gap: 32px; }
.bd-speed { display: flex; flex-direction: column; gap: 6px; }
.bd-speed b { font-size: 34px; font-weight: 650; line-height: 1; letter-spacing: -.02em; font-variant-numeric: tabular-nums; }
.bd-speed b small { font-size: 14px; font-weight: 500; color: var(--m); letter-spacing: 0; margin-left: 4px; }
.bd-speed > span { display: flex; align-items: center; gap: 7px; font-size: 13px; color: var(--m); }
.bd-speed > span::before { content: ""; width: 14px; height: 3px; border-radius: 2px; background: var(--a); }
.bd-speed.up > span::before { background: #f0605d; }
.bd-hero .bd-chart { height: 104px; margin: 18px -24px 0; }
.bd-hero .bd-chart svg { top: 0; height: 104px; }
.bd-hero .bd-chart .grid { display: none; }
.bd-more { border-top: 1px solid var(--ls); margin: 0 -24px; padding: 0 24px; }
.bd-more summary { cursor: pointer; list-style: none; padding: 13px 0; font-size: 14px; font-weight: 550; color: var(--a); }
.bd-more summary::-webkit-details-marker { display: none; }
.bd-more summary::after { content: ""; display: inline-block; width: 7px; height: 7px; margin-left: 8px; border: solid currentColor; border-width: 0 1.8px 1.8px 0; transform: translateY(-3px) rotate(45deg); transition: transform .2s; }
.bd-more[open] summary::after { transform: translateY(0) rotate(-135deg); }
.bd-more .bd-kv { padding-bottom: 16px; }
.bd-wifi-ssid { min-width: 0; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
.bd-wifi-cnt { display: none; }
.bd-new { margin-left: 8px; padding: 1px 7px; border-radius: 999px; background: var(--as); color: var(--a); font-size: 11.5px; font-weight: 650; vertical-align: 1px; }
.bd-tag.warn { color: var(--warn); background: color-mix(in srgb, var(--warn) 14%, transparent); }
.bd-client.blocked .bd-client-ico { background: color-mix(in srgb, var(--warn) 14%, transparent); color: var(--warn); }
.bd-vpn { display: flex; align-items: center; gap: 12px; margin: 16px 0 0; padding: 12px 14px; border-radius: 12px; background: var(--as); }
.bd-vpn.off { background: var(--chip); }
.bd-vpn .bd-conn-ico { width: 36px; height: 36px; flex-basis: 36px; background: var(--c); }
.bd-vpn.off .bd-conn-ico { color: var(--m); }
.bd-vpn-main { flex: 1; min-width: 0; } .bd-vpn-main b { display: block; font-weight: 650; } .bd-vpn-main span { color: var(--m); font-size: 12.5px; }
.bd-hero-foot { display: flex; align-items: flex-start; justify-content: space-between; gap: 12px; border-top: 1px solid var(--ls); margin: 0 -24px; padding: 0 24px; }
.bd-hero-foot .bd-more { border: 0; margin: 0; padding: 0; flex: 1; }
.bd-speedbtn { margin: 0 !important; min-height: 0 !important; line-height: 1.4 !important; background: none !important; border: 0 !important; box-shadow: none !important; color: var(--a) !important; font-weight: 550; font-size: 14px; padding: 13px 0 !important; cursor: pointer; white-space: nowrap; }
.bd-speedres { color: var(--t); font-weight: 600; }
.bd-outs { margin: 4px 0 16px; font-size: 13.5px; }
.bd-outs div { display: flex; justify-content: space-between; gap: 12px; padding: 7px 0; border-top: 1px solid var(--ls); }
.bd-outs div span { color: var(--m); }
.bd-svc-side { display: flex; flex-direction: column; align-items: flex-end; gap: 6px; }
@media (prefers-reduced-motion: reduce) { .bd-more summary::after, .bd-switch, input.bd-switch::after { transition: none !important; } }
@media (max-width: 1100px) { .bd-grid { grid-template-columns: minmax(0, 1fr); } }
@media (max-width: 560px) {
	.bd-card { padding: 16px; }
	.bd-hero { padding: 18px 16px 0; } .bd-hero .bd-chart, .bd-hero-foot { margin-left: -16px; margin-right: -16px; } .bd-hero-foot { padding: 0 16px; }
	.bd-wifi-tag { display: none; } .bd-wifi-cnt { display: inline; }
	.bd-hero-state { font-size: 23px; } .bd-speed b { font-size: 30px; } .bd-speeds { gap: 28px; padding-left: 24px; }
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

function plural(n, one, few, many) {
	const m10 = n % 10, m100 = n % 100;
	return n + ' ' + (m10 == 1 && m100 != 11 ? one : m10 >= 2 && m10 <= 4 && (m100 < 12 || m100 > 14) ? few : many);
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
	return svg('svg', { viewBox: '0 0 24 24', 'class': 'bd-ico ' + (cls || '') }, [ svg('path', { d: ICON[name] || oui.ICON[name] || ICON.wifi }) ]);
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
			uci.load('wireless').catch(() => null), uci.load('dhcp').catch(() => null),
			Promise.all(SERVICES.map(s => Promise.all([ L.resolveDefault(callService(s[0]), {}), L.resolveDefault(fs.stat('/etc/init.d/' + s[0]), null) ]))),
			L.resolveDefault(fs.read('/tmp/bobr-outages'), ''),
			uci.load('bobr_guard').catch(() => null)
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

		const up = !!w.up;
		this.speedDown = E('b', {}, [ '—' ]);
		this.speedUp = E('b', {}, [ '—' ]);

		return E('section', { 'class': 'bd-card bd-hero' + (up ? '' : ' down') }, [
			E('div', { 'class': 'bd-hero-top' }, [
				E('div', {}, [
					E('div', { 'class': 'bd-hero-state' }, [ E('i', { 'class': 'bd-hero-dot' }), up ? 'Интернет работает' : 'Нет интернета' ]),
					E('p', { 'class': 'bd-hero-note' }, [ up
						? 'Без обрывов ' + duration(w.uptime) + '. Адрес от основного роутера: ' + (addr ? addr.address : '—') + '.'
						: 'Проверьте кабель от основного роутера в порт WAN и что основной роутер включён.' ])
				]),
				up ? E('div', { 'class': 'bd-speeds' }, [
					E('div', { 'class': 'bd-speed' }, [ this.speedDown, E('span', {}, [ 'Загрузка' ]) ]),
					E('div', { 'class': 'bd-speed up' }, [ this.speedUp, E('span', {}, [ 'Отдача' ]) ])
				]) : ''
			]),
			this.renderVpn(),
			this.chart,
			E('div', { 'class': 'bd-hero-foot' }, [ E('details', { 'class': 'bd-more' }, [
				E('summary', {}, [ 'Подробнее' ]),
				this.renderOutages(),
				kv([
					[ 'Способ', w.proto == 'dhcp' ? 'Автоматически (DHCP)' : w.proto == 'pppoe' ? 'PPPoE' : w.proto == 'static' ? 'Вручную' : (w.proto || '—') ],
					addr ? [ 'IP-адрес', addr.address + '/' + addr.mask ] : null,
					gw ? [ 'Шлюз', gw.nexthop ] : null,
					(w['dns-server'] || []).length ? [ 'DNS-серверы', w['dns-server'].join(', ') ] : null,
					dev.mac ? [ 'MAC-адрес', dev.mac ] : null,
					st.rx_bytes != null ? [ 'Скачано', bytes(st.rx_bytes) ] : null,
					st.tx_bytes != null ? [ 'Отправлено', bytes(st.tx_bytes) ] : null
				])
			]), up ? this.speedButton() : '' ])
		]);
	},

	/* Строка VPN: SSClash работает или нет, переключатель запускает/останавливает до перезагрузки */
	renderVpn() {
		const i = SERVICES.findIndex(x => x[0] == 'ssclash');
		const [ st, installed ] = (this.services || [])[i] || [];
		if (!installed) return '';
		const running = Object.values((st || {}).ssclash?.instances || {}).some(x => x.running);
		const sw = E('input', { 'type': 'checkbox', 'class': 'bd-switch', 'checked': running ? '' : null, 'aria-label': 'VPN' });
		sw.addEventListener('change', () => {
			const on = sw.checked;
			if (!on && !confirm('Выключить VPN? Заблокированные сайты перестанут открываться. После перезагрузки роутера VPN включится снова.')) { sw.checked = true; return; }
			sw.disabled = true;
			callInit('ssclash', on ? 'start' : 'stop').then(() => setTimeout(() => location.reload(), on ? 5000 : 2000));
		});
		return E('div', { 'class': 'bd-vpn' + (running ? '' : ' off') }, [
			E('span', { 'class': 'bd-conn-ico' }, [ ico('shield') ]),
			E('div', { 'class': 'bd-vpn-main' }, [
				E('b', {}, [ running ? 'VPN включён' : 'VPN выключен' ]),
				E('span', {}, [ running ? 'Заблокированные сайты идут через VPN, российские — напрямую.' : 'Все сайты открываются напрямую, заблокированные не откроются.' ])
			]),
			sw
		]);
	},

	/* Обрывы по журналу bobr-guard (проверка раз в минуту, хранится до перезагрузки) */
	renderOutages() {
		const ev = String(this.outages || '').trim().split('\n').map(l => l.split(' ')).filter(x => +x[0]);
		if (!ev.length) return '';
		const list = [];
		let down = null;
		ev.forEach(([ t, k ]) => {
			if (k == 'down') down = +t;
			else if (k == 'up' && down) { list.push([ down, +t ]); down = null; }
		});
		if (down) list.push([ down, null ]);
		const since = new Date(+ev[0][0] * 1000);
		const day = d => d.toLocaleDateString('ru-RU', { day: 'numeric', month: 'short' }) + ', ' + d.getHours() + ':' + ('0' + d.getMinutes()).slice(-2);
		const mins = s => s < 90 ? 'около минуты' : bk.plural(Math.round(s / 60), 'минута', 'минуты', 'минут');
		return E('div', { 'class': 'bd-outs' }, [
			E('p', { 'class': 'bd-sub', 'style': 'margin:0 0 6px' }, [ list.length
				? 'Обрывы с ' + day(since) + ':'
				: 'С ' + day(since) + ' обрывов не было.' ])
		].concat(list.slice(-5).reverse().map(([ a, b ]) => E('div', {}, [
			E('span', {}, [ day(new Date(a * 1000)) ]), b ? mins(b - a) + ' без интернета' : 'нет интернета сейчас'
		]))));
	},

	speedButton() {
		const out = E('span', { 'class': 'bd-speedres' });
		const btn = E('button', { 'class': 'bd-speedbtn', 'type': 'button' }, [ 'Проверить скорость' ]);
		btn.addEventListener('click', () => {
			btn.disabled = true;
			btn.textContent = 'Проверяю, 10 секунд…';
			bk.guardExec([ 'speed' ]).then(r => {
				btn.disabled = false;
				btn.textContent = r && r.bytes > 100000 ? 'Скорость: ' + r.mbps + ' Мбит/с, ещё раз?' : 'Не удалось проверить, повторить';
				btn.title = 'Файл скачивает сам роутер, поэтому Wi-Fi на результат не влияет.';
			});
		});
		return btn;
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
		const x = i => h.length < 2 ? 0 : i * W / (h.length - 1);   /* пока точек мало — растягиваем на всю ширину */
		const y = v => H - v / max * (H - 6);
		const line = key => h.map((p, i) => (i ? 'L' : 'M') + x(i).toFixed(1) + ' ' + y(p[key]).toFixed(1)).join(' ');
		const area = h.length > 1 ? line('rx') + ' L' + x(h.length - 1).toFixed(1) + ' ' + H + ' L' + x(0).toFixed(1) + ' ' + H + ' Z' : '';
		const grid = [0.25, 0.5, 0.75].map(f => svg('line', { x1: 0, x2: W, y1: H * f, y2: H * f, 'class': 'grid' }));

		this.chart.innerHTML = '';
		this.chart.appendChild(svg('svg', { viewBox: '0 0 ' + W + ' ' + H, preserveAspectRatio: 'none' }, grid.concat(h.length > 1 ? [
			svg('defs', {}, [ svg('linearGradient', { id: 'bd-fade', x1: 0, y1: 0, x2: 0, y2: 1 }, [
				svg('stop', { offset: '0', 'stop-color': 'var(--a)', 'stop-opacity': '.28' }), svg('stop', { offset: '1', 'stop-color': 'var(--a)', 'stop-opacity': '0' }) ]) ]),
			svg('path', { d: area, 'class': 'area', fill: 'url(#bd-fade)' }),
			svg('path', { d: line('rx'), 'class': 'rx' }),
			svg('path', { d: line('tx'), 'class': 'tx' })
		] : [])));

		const p = h[h.length - 1];
		if (p && this.speedDown) {
			const big = Math.max(p.rx, p.tx), [ div, unit ] = big >= 1e9 ? [ 1e9, 'Гбит/с' ] : big >= 1e6 ? [ 1e6, 'Мбит/с' ] : [ 1e3, 'кбит/с' ];
			const fmt = v => { const n = v / div; return (n >= 100 ? Math.round(n) : n.toFixed(1)).toString().replace('.', ','); };
			[ [ this.speedDown, p.rx ], [ this.speedUp, p.tx ] ].forEach(([ el, v ]) => { el.textContent = fmt(v); el.appendChild(E('small', {}, [ unit ])); });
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
						E('div', { 'class': 'bd-wifi-name' }, [ E('span', { 'class': 'bd-wifi-ssid' }, [ cfg.ssid || i.ifname ]), sw ]),
						E('div', { 'class': 'bd-sub' }, [
							[ band, (i.iwinfo?.channel || r.config?.channel) ? 'канал ' + (i.iwinfo?.channel || r.config.channel) : '',
							  r.config?.htmode ? r.config.htmode.replace(/^[A-Z]+/, '') + ' МГц' : '' ].filter(x => x).join(', '),
							E('span', { 'class': 'bd-wifi-cnt' }, [ on ? ', ' + plural(clients, 'устройство', 'устройства', 'устройств') : '' ])
						])
					]),
					E('span', { 'class': 'bd-tag bd-wifi-tag', 'title': 'Подключено устройств' }, [ on ? plural(clients, 'устройство', 'устройства', 'устройств') : 'выключена' ])
				]));
			});
		});

		return card('Мои сети и Wi-Fi', blocks.length ? blocks : [ E('div', { 'class': 'bd-empty' }, [ 'Wi-Fi не найден' ]) ],
			E('a', { 'href': L.url('admin/bobr/wifi') }, [ 'Настроить' ]));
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

		/* Свои имена из «Списка устройств» важнее всего */
		uci.sections('dhcp', 'host').forEach(h => [].concat(h.mac || []).forEach(m => {
			m = String(m).toUpperCase();
			if (byMac[m] && h.name) byMac[m].label = h.name;
		}));
		Object.values(byMac).forEach(c => { const g = bk.guardDev(c.mac); if (g?.label) c.label = g.label; });

		const list = Object.values(byMac).filter(c => c.online);
		list.forEach(c => {
			const n = c.label || (c.name && c.name != '*' ? c.name : null);
			if (n) { c.title = n; return; }
			c.guess = true;
			c.title = oui.guess(c.mac);
			c.hint = !oui.vendor(c.mac) && oui.isRandom(c.mac) ? 'скрытый MAC' : null;
		});
		list.sort((a, b) => (b.wifi ? 1 : 0) - (a.wifi ? 1 : 0) || (b.signal || -999) - (a.signal || -999) || String(a.title).localeCompare(String(b.title)));

		const rows = list.map(c => {
			const block = bk.guardBlock(c.mac), isNew = bk.isNew(c.mac);
			const sub = block ? (block.why == 'pause' ? 'Интернет на паузе до ' + bk.hhmm(block.until) : 'По расписанию интернет включится в ' + block.on)
				: [ c.wifi ? 'Wi-Fi ' + c.band + ', ' + bk.signalWord(c.signal) : 'Кабель', c.ip ].filter(x => x).join(', ');
			return E('div', { 'class': 'bd-client' + (block ? ' blocked' : ''), 'title': c.mac + (c.hint ? ' (' + c.hint + ')' : ''),
				'click': () => { location.href = L.url('admin/bobr/devices') + '?mac=' + encodeURIComponent(c.mac); } }, [
				E('span', { 'class': 'bd-client-ico wifi' }, [ ico(oui.kind(c.mac, c.label || c.name, !c.wifi)) ]),
				E('div', { 'class': 'bd-client-main' }, [
					E('div', { 'class': 'bd-client-name' + (c.guess ? ' guess' : '') }, [ c.title, isNew ? E('span', { 'class': 'bd-new' }, [ 'новое' ]) : '' ]),
					E('div', { 'class': 'bd-sub' }, [ sub ])
				]),
				block ? E('span', { 'class': 'bd-tag warn' }, [ block.why == 'pause' ? 'пауза' : 'ночь' ]) : (c.wifi ? signalBars(c.signal) : '')
			]);
		});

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
			[ 'Память', bar(m.total ? used / m.total : 0, Math.round(used / 1048576) + ' из ' + Math.round(m.total / 1048576) + ' МБ') ],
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
					E('div', { 'class': 'bd-svc-descr' }, [ s[2] + '. ',
						s[0] == 'ssclash' ? E('a', { 'href': '%s//%s:9091/settings'.format(location.protocol, location.hostname), 'target': '_blank', 'rel': 'noopener' }, [ 'Открыть панель ', ico('ext', 'small') ]) : '' ])
				]),
				E('div', { 'class': 'bd-svc-side' }, [
					E('div', { 'class': 'bd-sub ' + (running ? 'ok' : 'warn') }, [ running ? 'Работает' : 'Остановлена' ]),
					btn
				])
			]);
		});

		const shown = rows.filter(r => r);
		return shown.length ? card('Службы', shown) : '';
	},

	render(data) {
		const [ ifaces, devices, wireless, hints, leases, info, board, arp, , , services, outages, , assoc ] = data;
		this.services = services;
		this.outages = outages;

		const view = E('div', { 'class': 'bd' }, [
			E('style', {}, [ CSS ]),
			E('div', { 'class': 'bd-grid' }, [
				this.renderInternet(ifaces, devices),
				E('div', { 'class': 'bd-col' }, [ this.renderClients(hints, leases, arp, assoc) ]),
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
