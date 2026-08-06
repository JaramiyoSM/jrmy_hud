const cfg = { modules: {}, status: {}, colors: {}, unit: 'kmh', design: 'kawaii' };
let editing = false, vehActive = false, prevCash = null, deltaTimer = null, drag = null, resize = null;

const $ = (s) => document.querySelector(s);
const $$ = (s) => document.querySelectorAll(s);
const hud = $('#hud');
const RES = (typeof GetParentResourceName !== 'undefined') ? GetParentResourceName() : 'jrmy_hud';
const DESIGNS = ['kawaii', 'bars', 'neon', 'square'];

const STATS = [...$$('.stat')].map((st) => ({ el: st, stat: st.dataset.stat, pct: st.querySelector('.pct') }));
const RANGE = [...$$('#range i')];
const rendered = {};
const lastStat = {};

function fetchNui(name, data) {
  return fetch(`https://${RES}/${name}`, {
    method: 'POST', headers: { 'Content-Type': 'application/json' }, body: JSON.stringify(data || {})
  }).catch(() => {});
}

function money(n) { return '$' + (n || 0).toLocaleString('en-US'); }

function setText(el, v) { if (el && rendered[el.id] !== v) { el.textContent = v; rendered[el.id] = v; } }

const LKEY = 'jrmy_hud_layout';
function layoutKey() { return LKEY + '_' + (cfg.design || 'kawaii'); }
function loadLayout() { try { return JSON.parse(localStorage.getItem(layoutKey()) || '{}'); } catch (e) { return {}; } }
function saveLayout(l) { try { localStorage.setItem(layoutKey(), JSON.stringify(l)); } catch (e) {} }
let layout = {};

function applyLayout() {
  $$('.widget').forEach((w) => {
    w.style.left = w.style.top = w.style.right = w.style.bottom = '';
    w.style.removeProperty('--s');
    w.classList.remove('moved');
    const p = layout[w.dataset.w];
    if (!p) return;
    if (p.x != null) {
      w.style.left = p.x + 'px'; w.style.top = p.y + 'px';
      w.style.right = 'auto'; w.style.bottom = 'auto';
      w.classList.add('moved');
    }
    if (p.s != null) w.style.setProperty('--s', p.s);
  });
}

function applyScale() {
  const gs = Math.max(0.75, Math.min(1.6, window.innerHeight / 1080));
  document.documentElement.style.setProperty('--gs', gs.toFixed(3));
}

let syncQueued = false;
function syncMinimap() {
  if (!cfg.minimap || !cfg.minimap.fit || !cfg.minimap.frame) return;
  const w = $('#w-minimap');
  if (!w || w.classList.contains('hidden')) return;
  const f = w.querySelector('.mapframe') || w;
  const r = f.getBoundingClientRect();
  const W = window.innerWidth, H = window.innerHeight;
  if (!W || !H || r.width < 4) return;
  const bw = parseFloat(getComputedStyle(f).borderTopWidth) || 0;
  fetchNui('minimap', {
    x: (r.left + bw) / W,
    y: (r.top + bw) / H,
    w: (r.width - 2 * bw) / W,
    h: (r.height - 2 * bw) / H,
  });
}
function queueSyncMinimap() { if (syncQueued) return; syncQueued = true; requestAnimationFrame(() => { syncQueued = false; syncMinimap(); }); }

function applyVehVisibility() {
  $('#w-vehicle').classList.toggle('hidden', !((cfg.modules && cfg.modules.vehicle) && (vehActive || editing)));
}

function onInit(d) {
  Object.assign(cfg, d);
  cfg.design = DESIGNS.includes(d.design) ? d.design : 'kawaii';
  hud.dataset.design = cfg.design;
  const c = d.colors || {};
  const root = document.documentElement.style;
  ['accent', 'health', 'armor', 'hunger', 'thirst', 'stamina', 'oxygen'].forEach((k) => { if (c[k]) root.setProperty('--' + k, c[k]); });
  STATS.forEach((o) => { if (c[o.stat]) o.el.style.setProperty('--c', c[o.stat]); });
  if (d.unit) setText($('#veh-unit'), d.unit === 'mph' ? 'MPH' : 'KM/H');
  if (d.locale) {
    setText($('#cash-lbl'), d.locale.cash);
    setText($('#bank-lbl'), d.locale.bank);
    setText($('#ed-title-t'), d.locale.editorTitle);
    setText($('#ed-hint-t'), d.locale.editorHint);
    setText($('#ed-save'), d.locale.save);
    setText($('#ed-reset'), d.locale.reset);
    setText($('#ed-close'), d.locale.close);
  }
  $('#w-cash').classList.toggle('hidden', !cfg.modules.money);
  $('#w-bank').classList.toggle('hidden', !cfg.modules.money);
  $('#w-info').classList.toggle('hidden', !cfg.modules.info);
  $('#w-status').classList.toggle('hidden', !cfg.modules.status);
  $('#w-voice').classList.toggle('hidden', !cfg.modules.voice);
  $('#w-minimap').classList.toggle('hidden', !(cfg.minimap && cfg.minimap.frame));
  layout = loadLayout();
  applyLayout();
  applyVehVisibility();
  requestAnimationFrame(syncMinimap);
}

function showDelta(diff) {
  const el = $('#cash-delta');
  el.textContent = (diff > 0 ? '+' : '') + money(diff).replace('$-', '-$');
  el.classList.toggle('minus', diff < 0);
  el.classList.add('show');
  clearTimeout(deltaTimer);
  deltaTimer = setTimeout(() => el.classList.remove('show'), 2200);
}

function onStatus(d) {
  hud.classList.toggle('hidden', !!d.hide);
  const stats = { health: d.health, armor: d.armor, hunger: d.hunger, thirst: d.thirst, stamina: d.stamina, oxygen: d.oxygen };
  STATS.forEach((o) => {
    const val = stats[o.stat];
    const show = cfg.status[o.stat] && val !== undefined && val !== null;
    const disp = show ? '' : 'none';
    if (o.el.style.display !== disp) o.el.style.display = disp;
    if (show && lastStat[o.stat] !== val) {
      lastStat[o.stat] = val;
      o.el.style.setProperty('--v', (val / 100).toFixed(3));
      o.pct.textContent = Math.round(val);
      o.el.classList.toggle('low', val <= 20);
    }
  });
  const talking = !!d.talking;
  if (rendered._talk !== talking) { rendered._talk = talking; $('#mic').classList.toggle('talking', talking); }
  const rng = d.range || 0;
  if (rendered._rng !== rng) { rendered._rng = rng; RANGE.forEach((it, i) => it.classList.toggle('on', i < rng)); }

  if (typeof d.cash === 'number') {
    setText($('#cash-amt'), money(d.cash));
    if (prevCash !== null && d.cash !== prevCash) showDelta(d.cash - prevCash);
    prevCash = d.cash;
  }
  if (typeof d.bank === 'number') setText($('#bank-amt'), money(d.bank));
  if (d.id != null) setText($('#info-id'), '#' + d.id);
  if (d.job !== undefined) {
    setText($('#info-job'), d.job || '-');
    setText($('#info-grade'), d.grade || '');
    const disp = d.job ? 'flex' : 'none';
    const jc = $('#chip-job');
    if (jc.style.display !== disp) jc.style.display = disp;
  }
  if (d.time != null) setText($('#info-time'), d.time);
}

function onVehicle(d) {
  vehActive = !!d.active;
  applyVehVisibility();
  if (!d.active) return;
  const spd = d.speed || 0;
  setText($('#veh-speed'), spd);
  setText($('#veh-gear'), d.gear === 0 ? 'R' : (d.gear || 'N'));
  const maxS = cfg.unit === 'mph' ? 150 : 240;
  $('.gauge2').style.setProperty('--v', Math.max(0, Math.min(spd / maxS, 1)).toFixed(3));
  $('#veh-fuel').style.transform = 'scaleX(' + ((d.fuel || 0) / 100).toFixed(3) + ')';
  $('#veh-belt').classList.toggle('off', !d.seatbelt);
  $('#veh-lights').classList.toggle('on', !!d.lights);
  $('#veh-eng').classList.toggle('on', (d.engine == null ? 100 : d.engine) <= 50);
  $('#veh-signal').classList.toggle('on', !!(d.signalL || d.signalR));
}

function onEditor(d) {
  editing = !!d.open;
  hud.classList.toggle('editing', editing);
  $('#editor').classList.toggle('hidden', !editing);
  if (!editing) { if (drag) { drag.el.classList.remove('drag'); drag = null; } resize = null; }
  applyVehVisibility();
}

function onVisible(d) {
  if (d.show) { hud.style.display = 'block'; requestAnimationFrame(() => hud.classList.add('ready')); }
  else { hud.classList.remove('ready'); hud.style.display = 'none'; }
}

$$('.widget').forEach((w) => {
  w.addEventListener('mousedown', (e) => {
    if (!editing) return;
    if (e.target.classList.contains('rz')) {
      const cur = parseFloat(getComputedStyle(w).getPropertyValue('--s')) || 1;
      resize = { el: w, x: e.clientX, y: e.clientY, base: cur };
    } else {
      const r = w.getBoundingClientRect();
      drag = { el: w, dx: e.clientX - r.left, dy: e.clientY - r.top, w: r.width, h: r.height };
      w.classList.add('drag');
    }
    e.preventDefault();
  });
});
window.addEventListener('mousemove', (e) => {
  if (drag) {
    let x = e.clientX - drag.dx, y = e.clientY - drag.dy;
    x = Math.max(0, Math.min(x, window.innerWidth - drag.w));
    y = Math.max(0, Math.min(y, window.innerHeight - drag.h));
    drag.el.style.left = x + 'px'; drag.el.style.top = y + 'px';
    drag.el.style.right = 'auto'; drag.el.style.bottom = 'auto';
    drag.el.classList.add('moved');
  } else if (resize) {
    const dd = ((e.clientX - resize.x) + (e.clientY - resize.y)) / 2;
    const s = Math.max(0.5, Math.min(2, resize.base + dd / 160));
    resize.el.style.setProperty('--s', s.toFixed(3));
  }
  if ((drag && drag.el.id === 'w-minimap') || (resize && resize.el.id === 'w-minimap')) queueSyncMinimap();
});
window.addEventListener('mouseup', () => {
  const wasMap = (drag && drag.el.id === 'w-minimap') || (resize && resize.el.id === 'w-minimap');
  if (drag) { drag.el.classList.remove('drag'); drag = null; } resize = null;
  if (wasMap) syncMinimap();
});

function closeEditor() { fetchNui('closeEditor'); onEditor({ open: false }); }

$('#ed-save').onclick = () => {
  const l = {};
  $$('.widget').forEach((w) => {
    const o = {};
    if (w.classList.contains('moved')) { o.x = parseInt(w.style.left) || 0; o.y = parseInt(w.style.top) || 0; }
    const s = parseFloat(w.style.getPropertyValue('--s'));
    if (s && s !== 1) o.s = s;
    if (Object.keys(o).length) l[w.dataset.w] = o;
  });
  layout = l;
  saveLayout(l);
  closeEditor();
  syncMinimap();
};
$('#ed-reset').onclick = () => {
  layout = {};
  applyLayout();
  syncMinimap();
};
$('#ed-close').onclick = closeEditor;
window.addEventListener('keydown', (e) => { if (e.key === 'Escape' && editing) closeEditor(); });
window.addEventListener('resize', applyScale);
window.addEventListener('resize', queueSyncMinimap);
applyScale();

window.addEventListener('message', (e) => {
  const m = e.data || {};
  if (m.action === 'init') onInit(m.data);
  else if (m.action === 'status') onStatus(m.data);
  else if (m.action === 'vehicle') onVehicle(m.data);
  else if (m.action === 'editor') onEditor(m.data);
  else if (m.action === 'visible') onVisible(m.data);
});

if (typeof GetParentResourceName === 'undefined') {
  const dz = new URLSearchParams(location.search).get('design') || 'kawaii';
  onInit({
    design: dz,
    colors: { accent: '#d9738f', health: '#ff8fab', armor: '#a3b0e0', hunger: '#f4b06a', thirst: '#77c9e6', stamina: '#f4d778', oxygen: '#8fe0c6' },
    modules: { status: true, voice: true, money: true, info: true, vehicle: true },
    status: { health: true, armor: true, hunger: true, thirst: true, stamina: true, oxygen: false },
    minimap: { frame: true, hideBars: true },
    unit: 'kmh',
    locale: { cash: 'Cash', bank: 'Bank', editorTitle: 'HUD editor', editorHint: 'Drag to move, drag the pink corner to resize, then Save.', save: 'Save', reset: 'Reset', close: 'Close' }
  });
  onStatus({ health: 82, armor: 55, hunger: 70, thirst: 40, stamina: 90, oxygen: null, talking: true, range: 2, cash: 12480, bank: 184205, id: 42, job: 'Police', grade: 'Officer', time: '14:32', hide: false });
  onVehicle({ active: true, speed: 78, gear: 4, fuel: 62, seatbelt: false, lights: true, engine: 88, signalL: false, signalR: true });
  onVisible({ show: true });
}
