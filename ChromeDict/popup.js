import { webUrl } from './naver.js';

const { renderEntries, el, Saved } = globalThis.QuickDictRender;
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
  showTab('search');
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
    renderEntries(results, res.entries, { lang });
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

// ---- 단어장 ----
let tab = 'search';
function showTab(name) {
  tab = name;
  $('tab-search').classList.toggle('on', name === 'search');
  $('tab-book').classList.toggle('on', name === 'book');
  $('book').hidden = name !== 'book';
  $('results').hidden = name !== 'search';
  if (name === 'book') { $('home').hidden = true; $('web').hidden = true; paintBook(); }
}
$('tab-search').addEventListener('click', () => { showTab('search'); run(); $('q').focus(); });
$('tab-book').addEventListener('click', () => showTab('book'));
$('filter').addEventListener('input', () => paintBook());

function highlight(sentence, word) {
  const box = el('div', 'bk-ex');
  const i = sentence.toLowerCase().indexOf(word.toLowerCase());
  if (i < 0) { box.textContent = sentence; return box; }
  box.append(sentence.slice(0, i), el('mark', null, sentence.slice(i, i + word.length)), sentence.slice(i + word.length));
  return box;
}

async function paintBook() {
  const all = await Saved.list();
  $('count').textContent = all.length ? all.length : '';
  if (tab !== 'book') return;
  const f = $('filter').value.trim().toLowerCase();
  const list = f ? all.filter((s) => (s.word + ' ' + s.meaning).toLowerCase().includes(f)) : all;
  $('booklist').replaceChildren(...list.map((s) => {
    const item = el('div', 'bk');
    const head = el('div', 'bk-head');
    const w = el('span', 'bk-word', s.word);
    w.title = '다시 검색';
    w.addEventListener('click', () => {
      $('q').value = s.word;
      if (s.lang && s.lang !== lang) { lang = s.lang; chrome.storage.sync.set({ lang }); paintSeg(); }
      run();
    });
    head.append(w);
    if (s.pos) head.append(el('span', 'bk-pos', s.pos));
    const del = el('button', 'bk-del', '×');
    del.type = 'button';
    del.title = '단어장에서 빼기';
    del.addEventListener('click', async () => { await Saved.remove(s.word); paintBook(); });
    head.append(del);
    item.append(head, el('div', 'bk-mean', s.meaning));
    if (s.example) item.append(highlight(s.example, s.word));
    const date = new Date(s.date).toLocaleDateString('ko-KR');
    const meta = el('div', 'bk-meta');
    meta.append(date);
    if (s.url) {
      const a = el('a', null, s.title || s.url);
      a.href = s.url; a.target = '_blank'; a.rel = 'noopener noreferrer';
      meta.append(' · ', a);
    }
    item.append(meta);
    return item;
  }));
  $('bookempty').hidden = all.length > 0;
  $('clearbook').hidden = all.length === 0;
  $('export').disabled = all.length === 0;
}

$('clearbook').addEventListener('click', async () => {
  if (!confirm('저장한 단어를 모두 지울까요?')) return;
  await Saved.clear();
  paintBook();
});

// 빈칸 단어장 앱(BlankVocab)의 CSV 가져오기와 같은 열 이름
$('export').addEventListener('click', async () => {
  const all = await Saved.list();
  const q = (v) => `"${String(v ?? '').replace(/"/g, '""')}"`;
  const rows = [['단어(W)', '의미(M)', '발음(P)', '품사(POS)', '예문(E)', '날짜(C)'].join(',')];
  for (const s of all) rows.push([s.word, s.meaning, s.phonetic, s.pos, s.example, s.date.slice(0, 10)].map(q).join(','));
  const url = 'data:text/csv;charset=utf-8,' + encodeURIComponent('\ufeff' + rows.join('\r\n'));
  await chrome.downloads.download({ url, filename: `wordbook-${new Date().toISOString().slice(0, 10)}.csv` });
});

chrome.storage.onChanged.addListener((c, area) => { if (area === 'local' && c.saved) paintBook(); });

paintSeg();
run();
paintBook();
$('q').focus();
