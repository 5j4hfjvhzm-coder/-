import { webUrl } from './naver.js';

const { renderEntries, el } = globalThis.QuickDictRender;
const $ = (id) => document.getElementById(id);
const isPanel = new URLSearchParams(location.search).has('panel');
if (isPanel) document.body.classList.add('panel');

const settings = await chrome.storage.sync.get({ lang: 'enko', dblclick: true, selectButton: true });
let lang = settings.lang;
let requestId = 0;
let timer = null;

function paintSeg() {
  for (const b of $('seg').querySelectorAll('button')) b.classList.toggle('on', b.dataset.lang === lang);
}

async function paintHistory() {
  const { history = [] } = await chrome.storage.local.get('history');
  const box = $('history');
  box.replaceChildren(...history.map((h) => {
    const b = el('button', null, h);
    b.type = 'button';
    b.addEventListener('click', () => { $('q').value = h; run(); });
    return b;
  }));
  $('nohistory').hidden = history.length > 0;
  $('clear').hidden = history.length === 0;
}

function run() {
  clearTimeout(timer);
  const query = $('q').value.trim();
  const results = $('results');
  const web = $('web');
  if (!query) {
    requestId++;
    results.replaceChildren();
    $('home').hidden = false;
    web.hidden = true;
    paintHistory();
    return;
  }
  $('home').hidden = true;
  web.hidden = false;
  web.href = webUrl(query, lang);
  const id = ++requestId;
  results.replaceChildren(el('div', 'msg', '찾는 중…'));
  chrome.runtime.sendMessage({ type: 'lookup', query, lang }, (res) => {
    if (id !== requestId) return;
    if (!res) return results.replaceChildren(el('div', 'msg', '사전을 불러오지 못했어요.'));
    if (!res.ok) return results.replaceChildren(el('div', 'msg', res.error));
    if (!res.entries.length) return results.replaceChildren(el('div', 'msg', `“${query}” 검색 결과가 없어요.`));
    renderEntries(results, res.entries);
    $('main').scrollTop = 0;
  });
}

$('form').addEventListener('submit', (e) => { e.preventDefault(); run(); });
$('q').addEventListener('input', () => { clearTimeout(timer); timer = setTimeout(run, 350); });
$('q').addEventListener('keydown', (e) => {
  if (e.key === 'Escape' && $('q').value) { e.preventDefault(); $('q').value = ''; run(); }
});

$('seg').addEventListener('click', (e) => {
  const b = e.target.closest('button');
  if (!b) return;
  lang = b.dataset.lang;
  chrome.storage.sync.set({ lang });
  paintSeg();
  run();
  $('q').focus();
});

$('clear').addEventListener('click', async () => {
  await chrome.storage.local.set({ history: [] });
  paintHistory();
});

$('gear').addEventListener('click', () => { $('settings').hidden = !$('settings').hidden; });
$('opt-dbl').checked = settings.dblclick;
$('opt-sel').checked = settings.selectButton;
$('opt-dbl').addEventListener('change', (e) => chrome.storage.sync.set({ dblclick: e.target.checked }));
$('opt-sel').addEventListener('change', (e) => chrome.storage.sync.set({ selectButton: e.target.checked }));
$('shortcuts').addEventListener('click', (e) => {
  e.preventDefault();
  chrome.tabs.create({ url: 'chrome://extensions/shortcuts' });
});

$('panel').addEventListener('click', async () => {
  try {
    const win = await chrome.windows.getCurrent();
    await chrome.sidePanel.open({ windowId: win.id });
    window.close();
  } catch {
    $('panel').textContent = '이 Chrome에서는 지원 안 돼요';
  }
});

// 다른 곳(사이드 패널 ↔ 팝업)에서 언어를 바꾸면 따라가기
chrome.storage.onChanged.addListener((c, area) => {
  if (area === 'sync' && c.lang && c.lang.newValue !== lang) { lang = c.lang.newValue; paintSeg(); run(); }
});

paintSeg();
run();
$('q').focus();
