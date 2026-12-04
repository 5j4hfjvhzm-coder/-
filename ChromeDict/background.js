import { search, webUrl } from './naver.js';

const DEFAULTS = { lang: 'enko', dblclick: true, selectButton: true };
const cache = new Map(); // "lang:query" → entries (최근 100개)

async function lookup(query, lang) {
  const key = `${lang}:${query.trim().toLowerCase()}`;
  if (cache.has(key)) return cache.get(key);
  const entries = await search(query, lang);
  cache.set(key, entries);
  if (cache.size > 100) cache.delete(cache.keys().next().value);
  return entries;
}

async function addHistory(query) {
  const q = query.trim();
  if (!q) return;
  const { history = [] } = await chrome.storage.local.get('history');
  const next = [q, ...history.filter((h) => h.toLowerCase() !== q.toLowerCase())].slice(0, 30);
  await chrome.storage.local.set({ history: next });
}

chrome.runtime.onMessage.addListener((msg, _sender, sendResponse) => {
  if (msg?.type === 'lookup') {
    lookup(msg.query, msg.lang || 'enko')
      .then((entries) => {
        if (entries.length && msg.remember !== false) addHistory(msg.query);
        sendResponse({ ok: true, entries, url: webUrl(msg.query, msg.lang) });
      })
      .catch((e) => sendResponse({ ok: false, error: e.message || String(e), url: webUrl(msg.query, msg.lang) }));
    return true; // 비동기 응답
  }
  if (msg?.type === 'webUrl') {
    sendResponse({ url: webUrl(msg.query, msg.lang) });
  }
});

chrome.runtime.onInstalled.addListener(async () => {
  const current = await chrome.storage.sync.get(DEFAULTS);
  await chrome.storage.sync.set({ ...DEFAULTS, ...current });
  chrome.contextMenus.removeAll(() => {
    chrome.contextMenus.create({
      id: 'lookup',
      title: '사전에서 “%s” 찾기',
      contexts: ['selection'],
    });
  });
});

async function showInTab(tab, text, frameId) {
  try {
    await chrome.tabs.sendMessage(tab.id, { type: 'show', text }, frameId != null ? { frameId } : undefined);
  } catch {
    // 내용 스크립트가 못 들어가는 페이지(chrome://, 웹 스토어, PDF 등) → 네이버 사전 새 탭
    const { lang } = await chrome.storage.sync.get(DEFAULTS);
    chrome.tabs.create({ url: webUrl(text, lang), index: tab.index + 1 });
  }
}

chrome.contextMenus.onClicked.addListener((info, tab) => {
  if (info.menuItemId === 'lookup' && info.selectionText && tab) {
    showInTab(tab, info.selectionText, info.frameId);
  }
});

chrome.commands.onCommand.addListener(async (command, tab) => {
  if (command !== 'lookup-selection') return;
  tab = tab || (await chrome.tabs.query({ active: true, currentWindow: true }))[0];
  if (!tab) return;
  try {
    await chrome.tabs.sendMessage(tab.id, { type: 'lookupSelection' });
  } catch {
    // 선택 글자를 읽을 수 없는 페이지 → 사전 창 열기
    chrome.action.openPopup?.().catch(() => {});
  }
});
