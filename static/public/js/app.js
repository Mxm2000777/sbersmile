// Базовый URL API — те же /api/v1, без /admin.
export const api = {
	async get(p) {
		const r = await fetch('/api/v1' + p);
		const b = await r.json().catch(() => ({}));
		if (!r.ok) throw new Error(b.error || r.statusText);
		return b;
	},
	async post(p, d) {
		const r = await fetch('/api/v1' + p, {
			method: 'POST',
			headers: { 'Content-Type': 'application/json' },
			body: JSON.stringify(d ?? {}),
		});
		const b = await r.json().catch(() => ({}));
		if (!r.ok) throw new Error(b.error || r.statusText);
		return b;
	},
};

export const toast = (msg, ok = true) => {
	const el = document.createElement('div');
	el.className =
		'position-fixed bottom-0 end-0 m-3 px-3 py-2 rounded text-white ' +
		(ok ? 'bg-success' : 'bg-danger');
	el.style.zIndex = 9999;
	el.textContent = msg;
	document.body.appendChild(el);
	setTimeout(() => el.remove(), 3000);
};

export const h = (tag, props = {}, ...ch) => {
	const el = Object.assign(document.createElement(tag), props);
	for (const c of ch) {
		if (c == null) continue;
		el.append(c.nodeType ? c : document.createTextNode(String(c)));
	}
	return el;
};

export const pct = (n) => `${(Number(n) * 100).toFixed(1)}%`;

export const CITIES = [
	'Москва', 'Санкт-Петербург', 'Новосибирск', 'Екатеринбург',
	'Казань', 'Нижний Новгород', 'Челябинск', 'Самара',
	'Омск', 'Ростов-на-Дону',
];

const NAV = [
	{ href: '/index.html', label: 'Дашборд' },
	{ href: '/users.html', label: 'Пользователи' },
	{ href: '/achievements.html', label: 'Достижения' },
	{ href: '/challenges.html', label: 'Челленджи' },
	{ href: '/teams.html', label: 'Команды' },
	{ href: '/ratings.html', label: 'Рейтинги' },
];

const mountNav = () => {
	const current = location.pathname === '/' ? '/index.html' : location.pathname;
	const nav = document.createElement('nav');
	nav.className = 'mb-4 d-flex flex-wrap gap-2';
	for (const it of NAV) {
		const a = document.createElement('a');
		a.href = it.href;
		a.textContent = it.label;
		a.className = 'btn btn-sm ' + (current === it.href ? 'btn-primary' : 'btn-outline-secondary');
		nav.appendChild(a);
	}
	document.body.prepend(nav);
};

mountNav();