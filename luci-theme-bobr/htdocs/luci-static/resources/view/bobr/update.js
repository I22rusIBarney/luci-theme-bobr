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
			bk.card('check', 'Версия темы', '', [ state, this.logBox, this.err, E('div', { 'class': 'bk-actions' }, [ E('span'), E('div', { 'class': 'bk-right' }, [ btn ]) ]) ]),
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
