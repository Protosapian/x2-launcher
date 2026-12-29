(function () {
'use strict';
if (window.X2CC) { window.X2CC.toggle(); return; }

const KEY = 'x2cc';
const saved = JSON.parse(localStorage.getItem(KEY) || '{}');
const state = Object.assign({ on: {}, val: {}, tab: 'Cookies', key: 'Insert', theme: 'Milk', x: null, y: null, news: '' }, saved);
const store = () => localStorage.setItem(KEY, JSON.stringify(state));

const THEMES = {
	Milk: { bar: '#7b4527', hi: '#a8683f', lo: '#4c2713', edge: '#68391f', ink: '#fff1da', dim: '#e2bf98', wrap: '#c8342f', wrap2: '#a92722', wrapInk: '#fff4df' },
	White: { bar: '#f0d9ae', hi: '#fff3d6', lo: '#c9a873', edge: '#e0c596', ink: '#4a2c14', dim: '#7d5b38', wrap: '#2f7fc4', wrap2: '#2569a5', wrapInk: '#ffffff' },
	Strawberry: { bar: '#e0708f', hi: '#f79fb5', lo: '#a9405f', edge: '#ca5d7c', ink: '#fff6f8', dim: '#ffdbe4', wrap: '#5b2c1a', wrap2: '#472011', wrapInk: '#ffe9d2' },
	Mint: { bar: '#3f9f83', hi: '#6cc7ab', lo: '#236a55', edge: '#348a71', ink: '#f2fff9', dim: '#c3ecdd', wrap: '#4a2716', wrap2: '#39190b', wrapInk: '#e6fff5' }
};

const on = id => !!state.on[id];
const val = (id, def) => state.val[id] === undefined ? def : state.val[id];
const say = (title, text) => Game.Notify(title, text || '', [16, 5], 3);
const minigame = name => Game.Objects[name].minigameLoaded ? Game.Objects[name].minigame : null;
const buildings = () => Object.values(Game.Objects);
const refresh = () => { Game.recalculateGains = 1; Game.storeToRefresh = 1; Game.upgradesToRebuild = 1; };

function amount(text) {
	const units = { k: 3, thousand: 3, m: 6, mil: 6, million: 6, b: 9, bil: 9, billion: 9, t: 12, trillion: 12, quadrillion: 15, quintillion: 18, sextillion: 21, septillion: 24, octillion: 27, nonillion: 30, decillion: 33 };
	const m = String(text).toLowerCase().replace(/,/g, '').trim().match(/^([\d.]+(?:e\+?\d+)?)\s*([a-z]*)$/);
	if (!m || m[2] && !units[m[2]]) return NaN;
	const n = parseFloat(m[1]) * Math.pow(10, units[m[2]] || 0);
	return n < 1e300 ? n : NaN;
}

function need(name) {
	const m = minigame(name);
	if (!m) say('Not unlocked yet', 'Hit "Unlock minigames" first, then give it a second to load.');
	return m;
}

const TABS = {
	Cookies: [
		{ input: 'cookies', name: 'How many cookies', def: '1 million', buttons: {
			'Add them': n => Game.Earn(n),
			'Set to this': n => { Game.cookies = n; Game.cookiesEarned = Math.max(Game.cookiesEarned, n); }
		} },
		{ name: 'x10 cookies', info: 'Ten times what you have.', run: () => Game.Earn(Game.cookies * 9) },
		{ name: 'x1000 cookies', info: 'A thousand times what you have.', run: () => Game.Earn(Game.cookies * 999) },
		{ name: 'Skip a day', info: '24 hours of cookies right now.', run: () => Game.Earn(Game.cookiesPs * 86400) },
		{ id: 'click', name: 'Autoclicker', info: 'Clicks the big cookie for you.', range: [10, 1000, 10, 50], unit: ' a second' },
		{ id: 'power', name: 'Click power', info: 'Each click is worth more.', range: [0, 12, 1, 3], show: n => 'x' + Beautify(Math.pow(10, n)), change: refresh },
		{ id: 'cps', name: 'Cookies per second', info: 'Everything bakes faster.', range: [0, 12, 1, 3], show: n => 'x' + Beautify(Math.pow(10, n)), change: refresh },
		{ id: 'freeb', name: 'Free buildings', info: 'Buildings cost nothing.', change: refresh },
		{ id: 'freeu', name: 'Free upgrades', info: 'Upgrades cost nothing.', change: refresh },
		{ id: 'speed', name: 'Game speed', info: 'The whole game runs faster.', range: [2, 50, 1, 5], unit: 'x' }
	],
	Golden: [
		{ id: 'pop', name: 'Auto click golden', info: 'Grabs golden cookies and reindeer.' },
		{ id: 'nowrath', name: 'No red cookies', info: 'Every golden cookie is a good one.' },
		{ id: 'spam', name: 'Golden spam', info: 'Keeps spawning golden cookies.', range: [0.2, 30, 0.2, 3], unit: 's apart' },
		{ id: 'buffs', name: 'Buffs never end', info: 'Good ones only.' },
		{ title: 'Spawn one that gives you' },
		...[['Frenzy', 'frenzy'], ['Lucky', 'multiply cookies'], ['Click frenzy', 'click frenzy'], ['Elder frenzy', 'blood frenzy'], ['Dragonflight', 'dragonflight'], ['Dragon harvest', 'dragon harvest'],
			['Building special', 'building special'], ['Cookie storm', 'cookie storm'], ['Cookie chain', 'chain cookie'], ['Free sugar lump', 'free sugar lump'], ['Blab', 'blab']]
			.map(([name, force]) => ({ name, small: true, run: () => { new Game.shimmer('golden', { noWrath: true }).force = force; } })),
		{ name: 'Reindeer', small: true, run: () => new Game.shimmer('reindeer') }
	],
	Buildings: [
		{ name: '+10 of everything', run: () => give(10) },
		{ name: '+100 of everything', run: () => give(100) },
		{ name: 'Level everything to 10', info: 'Without spending lumps.', run: () => { buildings().forEach(b => { b.level = Math.max(b.level, 10); }); afterLevels(); } },
		{ title: 'Set how many you have' },
		{ list: true }
	],
	Unlock: [
		{ name: 'All upgrades', info: 'Every normal upgrade.', run: () => { quiet(() => { Object.values(Game.Upgrades).forEach(u => { if (['toggle', 'prestige', 'debug', 'unused', 'dungeon'].indexOf(u.pool) < 0 && !u.bought) u.earn(); }); }); refresh(); } },
		{ name: 'All heavenly upgrades', info: 'The ones you get from ascending.', run: () => { quiet(() => { Game.PrestigeUpgrades.forEach(u => { if (!u.bought) u.earn(); }); }); refresh(); } },
		{ name: 'All achievements', info: 'Shadow ones too.', run: () => { quiet(() => { Object.values(Game.Achievements).forEach(a => { if (a.pool !== 'dungeon' && a.name !== 'Cheated cookies taste awful') Game.Win(a.name); }); }); refresh(); } },
		{ input: 'lumps', name: 'Sugar lumps', def: '100', buttons: { 'Add': n => { if (Game.lumps < 0) Game.lumps = 0; Game.lumpsTotal = Math.max(0, Game.lumpsTotal); Game.gainLumps(n); } } },
		{ input: 'chips', name: 'Heavenly chips', def: '1 million', buttons: { 'Add': n => { Game.heavenlyChips += n; Game.prestige += n; Game.cookiesReset = Math.max(Game.cookiesReset, Game.HowManyCookiesReset(Game.prestige)); refresh(); } } },
		{ name: 'Max dragon and Santa', run: () => { Game.Unlock('A crumbly egg'); Game.Upgrades['A crumbly egg'].earn(); Game.Upgrades['A festive hat'].earn(); Game.MaxSpecials(); refresh(); } },
		{ title: 'Season' },
		...[['Christmas', 'christmas'], ['Halloween', 'halloween'], ['Easter', 'easter'], ["Valentine's", 'valentines'], ['Business day', 'fools'], ['No season', '']]
			.map(([name, id]) => ({ name, small: true, lit: () => Game.season === id, run: () => { Game.season = id; Game.seasonT = id ? Game.fps * 60 * 60 * 24 : 0; refresh(); } }))
	],
	Autoplay: [
		{ id: 'buyb', name: 'Buy buildings', info: 'Picks whichever pays off fastest.' },
		{ id: 'buyu', name: 'Buy upgrades', info: 'Grabs the cheapest one you can afford.' },
		{ id: 'lump', name: 'Harvest sugar lumps', info: 'As soon as they\'re ripe.' },
		{ id: 'fortune', name: 'Click fortunes', info: 'The green ones in the news.' },
		{ id: 'wrinkle', name: 'Pop fat wrinklers', info: 'After they\'ve eaten for this long.', range: [1, 60, 1, 10], unit: ' min' },
		{ id: 'keep', name: 'Keep running in background', info: 'Doesn\'t fall asleep when you switch tabs.' }
	],
	Minigames: [
		{ name: 'Unlock minigames', info: 'Gives those four buildings what they need.', run: () => { ['Farm', 'Bank', 'Temple', 'Wizard tower'].forEach(n => { const b = Game.Objects[n]; if (!b.amount) b.getFree(1); b.level = Math.max(1, b.level); }); afterLevels(); } },
		{ title: 'Garden' },
		{ name: 'All seeds', small: true, run: () => { const m = need('Farm'); if (m) { m.plantsById.forEach(p => m.unlockSeed(p)); m.toRebuild = true; } } },
		{ name: 'Grow everything', small: true, run: () => { const m = need('Farm'); if (m) { m.plot.forEach(row => row.forEach(t => { if (t[0] > 0) t[1] = Math.max(t[1], m.plantsById[t[0] - 1].mature + 1); })); m.toRebuild = m.toCompute = true; } } },
		{ name: 'Skip one tick', small: true, run: () => { const m = need('Farm'); if (m) m.nextStep = Date.now(); } },
		{ title: 'Magic and gods' },
		{ id: 'magic', name: 'Infinite magic', info: 'Cast as much as you want.' },
		{ id: 'nofail', name: 'Spells never fail', info: 'No backfires.' },
		{ id: 'swaps', name: 'Infinite god swaps', info: 'Change gods whenever.' },
		{ title: 'Stock market' },
		{ name: 'Crash prices', small: true, run: () => prices(1) },
		{ name: 'Moon prices', small: true, run: () => prices(1000) },
		{ name: 'Fill warehouses', small: true, run: () => { const m = need('Bank'); if (m) { m.goodsById.forEach(g => { g.stock = m.getGoodMaxStock(g); g.last = 0; }); m.toRedraw = 2; } } }
	],
	Fun: [
		{ id: 'rainbow', name: 'Rainbow cookie', info: 'The cookie side cycles colors.', change: looks },
		{ id: 'disco', name: 'Disco mode', info: 'The whole game does.', change: looks },
		{ id: 'big', name: 'Cookie size', info: 'Make it huge or tiny.', range: [0.2, 2.5, 0.1, 1.6], unit: 'x', change: looks },
		{ id: 'flip', name: 'Upside down', info: 'Good luck.', change: looks },
		{ id: 'rain', name: 'Cookie storm', info: 'Cookies explode out of your mouse.' },
		{ name: 'Golden party', info: 'Fifty golden cookies at once.', run: () => { for (let i = 0; i < 50; i++) setTimeout(() => new Game.shimmer('golden', { noWrath: true, type: 'cookie storm drop' }, true), i * 60); } },
		{ text: 'news', name: 'Put this on the news', hint: 'Local cookie arrested for being too good' }
	],
	Menu: [
		{ bind: true, name: 'Open and close key' },
		{ themes: true },
		{ title: 'Your save' },
		{ name: 'Go back to before cheating', info: 'Loads the save from when you first opened this.', sure: 'You lose everything since then. Click again to do it.', run: () => { allOff(); Game.ImportSaveCode(localStorage.getItem(KEY + '_backup')); } },
		{ name: 'Download save', info: 'A file you can load in Options.', run: () => {
			const a = document.createElement('a');
			a.href = URL.createObjectURL(new Blob([Game.WriteSave(1)], { type: 'text/plain' }));
			a.download = 'cookie clicker save.txt';
			a.click();
		} },
		{ name: 'Make this the backup', info: 'Going back will load your game as it is now.', run: () => { localStorage.setItem(KEY + '_backup', Game.WriteSave(1)); say('Backup saved'); } },
		{ name: 'Turn everything off', run: allOff }
	]
};

const all = Object.values(TABS).flat().filter(t => t.id);
const setting = id => { const t = all.find(t => t.id === id); return val(id, t.range[3]); };

function quiet(fn) {
	const popups = Game.popups;
	Game.popups = 0;
	fn();
	Game.popups = popups;
}

function give(n) { buildings().forEach(b => b.getFree(n)); refresh(); draw(); }

function setCount(b, n) {
	const change = n - b.amount;
	b.amount += change;
	b.bought = Math.max(0, b.bought + change);
	b.highest = Math.max(b.highest, b.amount);
	Game.BuildingsOwned += change;
	b.refresh();
	refresh();
}

function afterLevels() {
	Game.LoadMinigames();
	buildings().forEach(b => b.refresh());
	refresh();
}

function prices(to) {
	const m = need('Bank');
	if (!m) return;
	m.goodsById.forEach(g => { g.val = to; g.d = 0; g.vals.unshift(to); g.last = 0; m.updateGoodStyle(g.id); });
	m.toRedraw = 2;
}

function allOff() {
	const was = Object.keys(state.on).filter(on);
	state.on = {};
	all.filter(t => was.includes(t.id) && t.change).forEach(t => t.change());
	store();
	draw();
}

function looks() {
	const game = l('game');
	// The cookie is painted on this canvas, the bigCookie element is only the part you click.
	l('backgroundLeftCanvas').classList.toggle('x2rainbow', on('rainbow'));
	game.classList.toggle('x2rainbow', on('disco'));
	game.classList.toggle('x2flip', on('flip'));
	l('cookieAnchor').style.transform = on('big') ? `scale(${setting('big')})` : '';
}

function click(times) {
	if (Game.OnAscend || Game.AscendTimer > 0) return;
	const { particles, numbers } = Game.prefs, sound = Game.playCookieClickSound;
	for (let i = 0; i < times; i++) {
		// The game ignores clicks that come too close together.
		Game.lastClick = 0;
		Game.ClickCookie();
		// One splash a frame is plenty, a thousand would freeze the page.
		Game.prefs.particles = Game.prefs.numbers = 0;
		Game.playCookieClickSound = () => {};
	}
	Object.assign(Game.prefs, { particles, numbers });
	Game.playCookieClickSound = sound;
}

function buyBuilding() {
	let best = null, bestTime = Infinity;
	buildings().forEach(b => {
		if (b.locked) return;
		const price = b.getSumPrice(1), each = b.amount ? b.storedTotalCps / b.amount : b.storedCps;
		const time = price / Math.max(each * Game.globalCpsMult, 1e-9);
		if (time < bestTime) { best = b; bestTime = time; }
	});
	const mode = Game.buyMode;
	Game.buyMode = 1;
	for (let i = 0; best && i < 10 && Game.cookies >= best.getSumPrice(1); i++) best.buy(1);
	Game.buyMode = mode;
}

function buyUpgrade() {
	const skip = ['toggle', 'tech'];
	const next = Game.UpgradesInStore.filter(u => !skip.includes(u.pool) && !u.isVaulted() && !u.clickFunction && !(u.priceLumps > 0)).sort((a, b) => a.getPrice() - b.getPrice())[0];
	if (next && next.canBuy()) next.buy(1);
}

const GOOD = b => !/^(Clot|Cursed finger|Loan|Nasty goblins|Haggler's misery|Magic inept)/.test(b.name) && b.type.name !== 'building debuff';
let owed = 0, last = Date.now(), nextSpam = 0, nextSlow = 0, inLogic = false;

function everyFrame() {
	if (inLogic) return;
	if (on('big')) Game.BigCookieSize = setting('big');
	const now = Date.now(), passed = Math.min(1, (now - last) / 1000);
	last = now;

	if (on('speed')) {
		inLogic = true;
		for (let i = 1; i < setting('speed'); i++) { Game.Logic(); Game.T++; }
		inLogic = false;
	}
	if (on('click')) {
		owed += passed * setting('click');
		click(Math.floor(owed));
		owed %= 1;
	}
	if (on('buffs')) Object.values(Game.buffs).forEach(b => { if (GOOD(b)) b.time = Math.max(b.time, b.maxTime); });
	if (on('spam') && now > nextSpam && Game.shimmers.length < 60) {
		nextSpam = now + setting('spam') * 1000;
		new Game.shimmer('golden');
	}
	if (on('nowrath')) Game.shimmers.forEach(s => {
		if (s.type === 'golden' && s.wrath) { s.wrath = 0; s.l.style.backgroundImage = `url(${Game.resPath}img/goldCookie.png)`; s.l.style.backgroundPosition = '0px 0px'; }
	});
	if (on('pop')) Game.shimmers.slice().forEach(s => s.pop());
	if (on('rain')) for (let i = 0; i < 3; i++) Game.particleAdd(Game.mouseX, Game.mouseY, Math.random() * 12 - 6, Math.random() * -10 - 2, Math.random() + 0.5, 2, 2);

	const tower = minigame('Wizard tower'), temple = minigame('Temple');
	if (on('magic') && tower) tower.magic = tower.magicM;
	if (on('swaps') && temple) temple.swaps = 3;
	if (on('keep')) Game.lastActivity = Game.time;

	if (now < nextSlow) return;
	nextSlow = now + 250;
	if (on('buyu')) buyUpgrade();
	if (on('buyb')) buyBuilding();
	if (on('lump') && Game.canLumps() && now - Game.lumpT >= Game.lumpRipeAge) Game.clickLump();
	if (on('fortune') && Game.TickerEffect && Game.TickerEffect.type === 'fortune') Game.tickerL.click();
	Game.wrinklers.forEach(w => {
		if (w.phase < 2) w.x2fed = 0;
		else if (!w.x2fed) w.x2fed = now;
		else if (on('wrinkle') && now - w.x2fed > setting('wrinkle') * 60000) w.hp = -10;
	});
}

function patch() {
	const price = Game.modifyBuildingPrice, upgrade = Game.Upgrade.prototype.getPrice;
	Game.modifyBuildingPrice = (b, p) => on('freeb') ? 0 : price(b, p);
	Game.Upgrade.prototype.getPrice = function () { return on('freeu') && this.pool !== 'prestige' ? 0 : upgrade.call(this); };
	Game.registerHook('logic', everyFrame);
	Game.registerHook('cps', n => on('cps') ? n * Math.pow(10, setting('cps')) : n);
	Game.registerHook('cookiesPerClick', n => on('power') ? n * Math.pow(10, setting('power')) : n);
	// The Steam version is older and has no hook for changing the news.
	const drawNews = Game.TickerDraw;
	Game.TickerDraw = () => {
		if (state.news) Game.Ticker = state.news.replace(/[&<>]/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
		drawNews();
	};
	// Minigames load later, so this waits for the wizard towers to show up.
	const timer = setInterval(() => {
		const m = minigame('Wizard tower');
		if (!m || !m.getFailChance) return;
		clearInterval(timer);
		const chance = m.getFailChance;
		m.getFailChance = spell => on('nofail') ? 0 : chance(spell);
	}, 500);
}

const CSS = `
#x2cc{position:fixed;inset:auto;margin:0;border:0;padding:0;overflow:visible;z-index:2147483647;width:640px;height:min(620px,calc(100vh - 20px));display:flex;flex-direction:column;background:var(--lo);color:var(--ink);font:13px/1.35 Tahoma,Arial,sans-serif;box-shadow:0 14px 40px rgba(0,0,0,.55);user-select:none;text-align:left;text-shadow:none}
#x2cc *{box-sizing:border-box;border-radius:0;text-shadow:none}
#x2cc .head{display:flex;align-items:center;height:54px;padding:0 8px 0 18px;cursor:move;color:var(--wrapInk);background:repeating-linear-gradient(115deg,var(--wrap) 0 26px,var(--wrap2) 26px 52px);flex:none}
#x2cc .head b{font:26px Kavoon,Merriweather,Georgia,serif;flex:1}
#x2cc .head i{font-style:normal;margin-right:12px;font-size:12px}
#x2cc .teeth{height:8px;flex:none;background:linear-gradient(135deg,var(--wrap2) 5.6px,transparent 0) 0 0/8px 8px repeat-x,linear-gradient(225deg,var(--wrap2) 5.6px,transparent 0) 0 0/8px 8px repeat-x}
#x2cc .body{display:flex;flex:1;min-height:0;padding:4px 8px 8px;gap:8px}
#x2cc .tabs{width:118px;display:flex;flex-direction:column;gap:4px;flex:none}
#x2cc .grid{flex:1;overflow-y:auto;display:grid;grid-template-columns:repeat(6,1fr);gap:4px;align-content:start;scrollbar-color:var(--hi) var(--lo)}
#x2cc .grid::-webkit-scrollbar{width:12px;background:var(--lo)}
#x2cc .grid::-webkit-scrollbar-thumb{background:var(--hi)}
#x2cc .sq{appearance:none;border:5px solid;border-color:var(--hi) var(--edge) var(--edge) var(--hi);background:var(--bar);color:var(--ink);padding:7px 9px;font:inherit;text-align:left;margin:0;width:auto;min-width:0}
#x2cc button.sq,#x2cc .sq.tog{cursor:pointer}
#x2cc button.sq:hover,#x2cc .sq.tog:hover{filter:brightness(1.12)}
#x2cc button.sq:active{border-color:var(--edge) var(--hi) var(--hi) var(--edge)}
#x2cc button:focus-visible,#x2cc input:focus-visible,#x2cc .tog:focus-visible{outline:2px solid var(--ink);outline-offset:-2px}
#x2cc .on{--ink:#4a2a06;--dim:#74500f;background:linear-gradient(120deg,#f2b632,#ffe07a 35%,#f0ac24 60%,#ffd55c);border-color:#fff0a8 #c5851a #c5851a #fff0a8;color:var(--ink)}
#x2cc .tabs .sq{font:15px Kavoon,Merriweather,Georgia,serif;padding:8px 9px;flex:1;max-height:58px}
#x2cc .w2{grid-column:span 2}#x2cc .w3{grid-column:span 3}#x2cc .w6{grid-column:span 6}
#x2cc .sq strong{display:block;font-size:14px;font-weight:bold}
#x2cc .sq span{display:block;color:var(--dim);font-size:12px}
#x2cc .x2row{display:flex;align-items:center;gap:8px;margin-top:6px}
#x2cc .x2row em{font-style:normal;font-weight:bold;white-space:nowrap;min-width:74px;text-align:right}
#x2cc h4{grid-column:1/-1;margin:8px 2px 2px;font:17px Kavoon,Merriweather,Georgia,serif;color:var(--dim)}
#x2cc input[type=range]{appearance:none;flex:1;min-width:0;height:18px;background:none;margin:0;cursor:pointer}
#x2cc input[type=range]::-webkit-slider-runnable-track{height:6px;background:rgba(0,0,0,.35)}
#x2cc input[type=range]::-webkit-slider-thumb{appearance:none;width:12px;height:18px;margin-top:-6px;border-radius:0;box-shadow:none;background:var(--ink)}
#x2cc input[type=range]::-moz-range-track{height:6px;background:rgba(0,0,0,.35)}
#x2cc input[type=range]::-moz-range-thumb{width:12px;height:18px;border:0;background:var(--ink)}
#x2cc input[type=text]{border-radius:0;box-shadow:none;flex:1;min-width:0;width:auto;height:30px;padding:0 8px;border:0;background:rgba(0,0,0,.3);color:var(--ink);font:14px Tahoma,Arial,sans-serif;user-select:text}
#x2cc input::placeholder{color:var(--dim);opacity:1}
#x2cc .bad{outline:2px solid #ff5a4a}
#x2cc .mini{appearance:none;border:0;height:30px;padding:0 12px;background:var(--ink);color:var(--bar);font:bold 13px Tahoma,Arial,sans-serif;cursor:pointer;white-space:nowrap}
#x2cc .mini:hover{background:#ffcf4d;color:#4a2a06}
#x2cc .icon{width:48px;height:48px;margin:-8px -4px -8px -6px;flex:none}
#x2open{position:fixed;left:8px;bottom:8px;z-index:2147483647;width:44px;height:44px;border:5px solid;border-color:#a8683f #5e3219 #5e3219 #a8683f;background:#7b4527;color:#fff1da;font:15px Kavoon,Merriweather,Georgia,serif;cursor:pointer;padding:0}
#x2open:hover{filter:brightness(1.2)}
@keyframes x2hue{to{filter:hue-rotate(360deg) saturate(1.8)}}
.x2rainbow{animation:x2hue 2.5s linear infinite;filter:hue-rotate(0) saturate(1.8)}
#game.x2flip{transform:rotate(180deg)}
@media (prefers-reduced-motion:reduce){.x2rainbow{animation-duration:12s}}
`;

function el(tag, cls, parent, text) {
	const e = document.createElement(tag);
	if (cls) e.className = cls;
	if (text !== undefined) e.textContent = text;
	if (parent) parent.appendChild(e);
	return e;
}

let panel, grid, tabs, count, binding = false;

function square(t, tag, width) {
	const s = el(tag, 'sq ' + width, grid);
	el('strong', '', s, t.name);
	if (t.info) el('span', '', s, t.info);
	return s;
}

function tile(t) {
	if (t.title) return el('h4', '', grid, t.title);

	if (t.id) {
		const s = square(t, 'div', 'w3 tog' + (on(t.id) ? ' on' : ''));
		const flip = () => {
			state.on[t.id] = !on(t.id);
			s.classList.toggle('on', on(t.id));
			s.setAttribute('aria-checked', on(t.id));
			if (t.change) t.change();
			store();
			countOn();
		};
		s.tabIndex = 0;
		s.setAttribute('role', 'switch');
		s.setAttribute('aria-checked', on(t.id));
		s.onclick = flip;
		s.onkeydown = e => { if (e.target === s && (e.key === ' ' || e.key === 'Enter')) { e.preventDefault(); flip(); } };
		if (!t.range) return;
		const row = el('div', 'x2row', s), input = el('input', '', row), label = el('em', '', row);
		const show = () => { label.textContent = t.show ? t.show(setting(t.id)) : setting(t.id) + t.unit; };
		row.onclick = e => e.stopPropagation();
		Object.assign(input, { type: 'range', min: t.range[0], max: t.range[1], step: t.range[2], value: setting(t.id) });
		input.setAttribute('aria-label', t.name);
		input.oninput = () => { state.val[t.id] = +input.value; show(); if (t.change && on(t.id)) t.change(); };
		input.onchange = store;
		return show();
	}

	if (t.input) {
		const s = square(t, 'div', 'w6'), row = el('div', 'x2row', s), input = el('input', '', row);
		input.type = 'text';
		input.value = val(t.input, t.def);
		input.setAttribute('aria-label', t.name);
		input.oninput = () => { state.val[t.input] = input.value; input.classList.toggle('bad', isNaN(amount(input.value))); store(); };
		Object.entries(t.buttons).forEach(([name, run]) => {
			el('button', 'mini', row, name).onclick = () => { const n = amount(input.value); if (!isNaN(n)) run(n); };
		});
		return;
	}

	if (t.text) {
		const s = square(t, 'div', 'w6'), row = el('div', 'x2row', s), input = el('input', '', row);
		Object.assign(input, { type: 'text', placeholder: t.hint, value: state.news, maxLength: 200 });
		input.setAttribute('aria-label', t.name);
		el('button', 'mini', row, 'Post it').onclick = () => { state.news = input.value.trim(); store(); Game.getNewTicker(true); };
		el('button', 'mini', row, 'Stop').onclick = () => { state.news = input.value = ''; store(); Game.getNewTicker(true); };
		return;
	}

	if (t.list) return buildings().forEach(b => {
		const s = el('div', 'sq w3', grid), row = el('div', 'x2row', s);
		row.style.marginTop = 0;
		const name = el('strong', '', row, b.dname);
		name.style.flex = 1;
		const input = el('input', '', row);
		input.type = 'text';
		input.style.cssText = 'flex:none;width:74px;text-align:right';
		input.value = b.amount;
		input.setAttribute('aria-label', b.dname);
		input.oninput = () => {
			const n = Math.floor(amount(input.value));
			const ok = n >= 0 && n <= 5000;
			input.classList.toggle('bad', !ok);
			if (ok) setCount(b, n);
		};
	});

	if (t.bind) {
		const s = square(t, 'button', 'w6');
		const label = el('span', '', s, state.key + '. Click to change it.');
		s.onclick = () => { binding = true; label.textContent = 'Press a key...'; };
		return;
	}

	if (t.themes) {
		el('h4', '', grid, 'Flavor');
		return Object.keys(THEMES).forEach(name => {
			const s = el('button', 'sq w3', grid), c = THEMES[name];
			el('strong', '', s, name + (state.theme === name ? ' (this one)' : ''));
			for (const k in c) s.style.setProperty('--' + k, c[k]);
			s.style.cssText += `;background:${c.bar};color:${c.ink}`;
			s.onclick = () => { state.theme = name; store(); draw(); };
		});
	}

	const s = square(t, 'button', t.small ? 'w2' : 'w3');
	if (t.lit && t.lit()) s.classList.add('on');
	let armed = !t.sure;
	s.onclick = () => {
		if (!armed) { armed = true; s.lastChild.textContent = t.sure; return; }
		t.run();
		if (t.lit) draw();
	};
}

function countOn() {
	const n = all.filter(t => on(t.id)).length;
	count.textContent = n ? n + ' on' : '';
}

function draw() {
	if (!panel) return;
	const c = THEMES[state.theme] || THEMES.Milk;
	for (const k in c) panel.style.setProperty('--' + k, c[k]);
	tabs.textContent = grid.textContent = '';
	Object.keys(TABS).forEach(name => {
		el('button', 'sq' + (name === state.tab ? ' on' : ''), tabs, name).onclick = () => { state.tab = name; store(); draw(); grid.scrollTop = 0; };
	});
	(TABS[state.tab] || TABS.Cookies).forEach(tile);
	countOn();
}

function place(x, y) {
	state.x = Math.max(0, Math.min(x, innerWidth - 640));
	state.y = Math.max(0, Math.min(y, innerHeight - 60));
	panel.style.left = state.x + 'px';
	panel.style.top = state.y + 'px';
}

function build() {
	el('style', '', document.head, CSS);
	const open = el('button', '', document.body, 'CS');
	open.id = 'x2open';
	open.title = 'Open the menu';
	open.onclick = toggle;

	panel = el('div', '', document.body);
	panel.id = 'x2cc';
	panel.style.display = 'none';
	if (panel.showPopover) panel.popover = 'manual';
	const head = el('div', 'head', panel);
	el('b', '', head, 'CookieSense');
	count = el('i', '', head);
	const close = el('button', 'mini', head, 'Close');
	close.onclick = toggle;
	el('div', 'teeth', panel);
	const body = el('div', 'body', panel);
	tabs = el('div', 'tabs', body);
	grid = el('div', 'grid', body);

	head.onpointerdown = e => {
		if (e.target === close) return;
		const dx = e.clientX - state.x, dy = e.clientY - state.y;
		head.setPointerCapture(e.pointerId);
		head.onpointermove = m => place(m.clientX - dx, m.clientY - dy);
		head.onpointerup = () => { head.onpointermove = head.onpointerup = null; store(); };
	};
	// The game listens for these on the whole page, and typing here shouldn't trigger its shortcuts.
	['click', 'mousedown', 'mouseup', 'keyup', 'touchstart', 'touchend', 'wheel'].forEach(type => panel.addEventListener(type, e => e.stopPropagation()));
	panel.addEventListener('keydown', e => { if (e.key !== state.key && !binding) e.stopPropagation(); });

	window.addEventListener('keydown', e => {
		if (binding) {
			e.preventDefault();
			binding = false;
			if (e.key !== 'Escape') state.key = e.key;
			store();
			draw();
		} else if (e.key === state.key && !(e.target.tagName === 'INPUT' && e.key.length === 1)) {
			e.preventDefault();
			toggle();
		}
	});
}

function toggle() {
	const open = panel.style.display === 'none';
	panel.style.display = open ? '' : 'none';
	// The browser's top layer, because the game puts its popups above everything else.
	if (panel.showPopover) open ? panel.showPopover() : panel.hidePopover();
	if (!open) return;
	draw();
	place(state.x === null ? (innerWidth - 640) / 2 : state.x, state.y === null ? Math.max(10, (innerHeight - 620) / 2) : state.y);
}

function start() {
	if (!localStorage.getItem(KEY + '_backup')) localStorage.setItem(KEY + '_backup', Game.WriteSave(1));
	patch();
	build();
	looks();
	refresh();
	window.X2CC = { toggle };
	// Steam loads this on every launch, so there it only opens by itself the first time.
	if (!App || !localStorage.getItem(KEY)) toggle();
	store();
}

const wait = setInterval(() => {
	if (typeof Game === 'undefined' || !Game.ready) return;
	// The CCSE mod rebuilds game functions from their source text, which breaks anything wrapped before it finishes.
	if (typeof CCSE !== 'undefined' && !CCSE.isLoaded) return;
	clearInterval(wait);
	start();
}, 200);
})();
