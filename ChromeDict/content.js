// 페이지 위 사전 말풍선: 더블클릭 / 드래그 후 📖 버튼 / 우클릭 메뉴 / Alt+Shift+S
(function () {
  if (window.__quickDictLoaded) return;
  window.__quickDictLoaded = true;

  const { renderEntries, el } = globalThis.QuickDictRender;
  const settings = { lang: 'enko', dblclick: true, selectButton: true };
  chrome.storage.sync.get(settings, (s) => Object.assign(settings, s));
  chrome.storage.onChanged.addListener((changes, area) => {
    if (area !== 'sync') return;
    for (const [k, { newValue }] of Object.entries(changes)) if (k in settings) settings[k] = newValue;
  });

  const MAX_LEN = 60;
  let host = null, root = null, bubble = null, pill = null;
  let lastRect = null, currentQuery = '', currentLang = settings.lang, requestId = 0;

  const CSS = `
    :host { all: initial; }
    * { box-sizing: border-box; }
    .wrap { position: fixed; z-index: 2147483647; font: 14px/1.5 -apple-system, "Segoe UI", "Apple SD Gothic Neo", "Malgun Gothic", sans-serif; color: #1d1d1f; }
    .pill { width: 30px; height: 30px; border-radius: 50%; border: none; background: #03c75a; color: #fff; font-size: 15px; cursor: pointer; box-shadow: 0 2px 8px rgba(0,0,0,.25); display: flex; align-items: center; justify-content: center; padding: 0; }
    .pill:hover { background: #02b351; }
    .bubble { width: 340px; max-height: 380px; display: flex; flex-direction: column; background: #fff; border: 1px solid #ddd; border-radius: 12px; box-shadow: 0 8px 28px rgba(0,0,0,.22); overflow: hidden; }
    .bar { display: flex; align-items: center; gap: 6px; padding: 8px 10px; border-bottom: 1px solid #eee; background: #f7f8f9; }
    .q { flex: 1; font-weight: 700; overflow: hidden; text-overflow: ellipsis; white-space: nowrap; }
    .seg { display: flex; border: 1px solid #ccc; border-radius: 6px; overflow: hidden; }
    .seg button { border: none; background: #fff; font: inherit; font-size: 12px; padding: 2px 8px; cursor: pointer; color: #555; }
    .seg button.on { background: #03c75a; color: #fff; }
    .x { border: none; background: none; font-size: 18px; line-height: 1; cursor: pointer; color: #888; padding: 0 2px; }
    .body { overflow-y: auto; padding: 4px 12px 8px; }
    .msg { color: #666; padding: 10px 0; }
    .foot { border-top: 1px solid #eee; padding: 6px 12px; font-size: 12px; text-align: right; }
    .foot a { color: #03a14b; text-decoration: none; }
    .qd-entry { padding: 8px 0; border-bottom: 1px solid #f0f0f0; }
    .qd-entry:last-child { border-bottom: none; }
    .qd-head { display: flex; align-items: baseline; flex-wrap: wrap; gap: 6px; }
    .qd-word { font-weight: 700; font-size: 15px; color: #0a5; }
    .qd-word sup { font-size: 10px; color: #888; }
    .qd-phon { color: #777; font-size: 12px; }
    .qd-speak { border: none; background: none; cursor: pointer; padding: 0; font-size: 13px; }
    .qd-star { border: none; background: none; cursor: pointer; padding: 0 2px; font-size: 16px; line-height: 1; color: #bbb; margin-left: auto; }
    .qd-star.on { color: #f5b301; }
    .qd-means { margin: 4px 0 0; padding-left: 20px; }
    .qd-means li { margin: 1px 0; }
    .qd-pos { color: #fff; background: #8a94a6; border-radius: 4px; font-size: 11px; padding: 0 4px; }
    .qd-src, .qd-empty { color: #999; font-size: 11px; margin-top: 2px; }
    @media (prefers-color-scheme: dark) {
      .wrap { color: #eee; }
      .bubble { background: #232427; border-color: #3a3b3f; }
      .bar { background: #2c2d31; border-color: #3a3b3f; }
      .seg { border-color: #555; } .seg button { background: #2c2d31; color: #ccc; }
      .seg button.on { background: #03c75a; color: #fff; }
      .foot, .qd-entry { border-color: #3a3b3f; }
      .msg, .qd-phon { color: #aaa; }
      .qd-word { color: #3ddc84; }
    }`;

  function ensureHost() {
    if (host && host.isConnected) return;
    host = document.createElement('quick-dict-root');
    root = host.attachShadow({ mode: 'closed' });
    const style = document.createElement('style');
    style.textContent = CSS;
    root.append(style);
    (document.body || document.documentElement).append(host);
  }

  function place(node, rect, w, h) {
    const vw = window.innerWidth, vh = window.innerHeight, gap = 8;
    let left = rect ? rect.left : (vw - w) / 2;
    let top = rect ? rect.bottom + gap : 60;
    if (rect && top + h > vh - gap && rect.top - gap - h > gap) top = rect.top - gap - h;
    left = Math.max(gap, Math.min(left, vw - w - gap));
    top = Math.max(gap, Math.min(top, vh - h - gap));
    node.style.left = `${left}px`;
    node.style.top = `${top}px`;
  }

  function hidePill() { pill?.remove(); pill = null; }
  function hideAll() { hidePill(); bubble?.remove(); bubble = null; requestId++; }

  function selectionInfo() {
    const sel = window.getSelection();
    const text = (sel?.toString() || '').replace(/\s+/g, ' ').trim();
    if (!text || !sel.rangeCount) return null;
    const range = sel.getRangeAt(0);
    const r = range.getBoundingClientRect();
    const rect = r.width || r.height ? r : null;
    return { text, rect, example: sentenceAround(range, text) };
  }

  // 선택한 단어가 들어 있는 문장 (단어장 예문으로 저장)
  function sentenceAround(range, word) {
    let node = range.commonAncestorContainer;
    if (node.nodeType !== 1) node = node.parentElement;
    const block = node?.closest('p, li, td, th, dd, dt, blockquote, h1, h2, h3, h4, h5, h6, div, article, section') || node;
    const full = (block?.innerText || block?.textContent || '').replace(/\s+/g, ' ').trim();
    if (!full || full.length > 5000) return '';
    const w = word.toLowerCase();
    const sentences = full.match(/[^.!?。？！]+[.!?。？！]*["”’)]*/g) || [full];
    const hit = sentences.map((x) => x.trim()).find((x) => x.toLowerCase().includes(w));
    if (!hit || hit.length > 300 || hit.toLowerCase() === w) return '';
    return hit;
  }

  const looksLikeWord = (t) => t.length > 0 && t.length <= MAX_LEN && /[A-Za-z가-힣]/.test(t);
  // 앞뒤 문장부호 정리: “Hello,” → Hello
  const tidy = (t) => t.replace(/^[^\p{L}\p{N}]+|[^\p{L}\p{N}]+$/gu, '');

  function isEditable(node) {
    for (let n = node; n; n = n.parentNode) {
      if (n.nodeType !== 1) continue;
      if (n.isContentEditable || /^(INPUT|TEXTAREA|SELECT)$/.test(n.tagName)) return true;
    }
    return false;
  }

  function showPill(rect, text, example) {
    ensureHost();
    hidePill();
    pill = el('div', 'wrap');
    const b = el('button', 'pill', '📖');
    b.title = `“${text}” 뜻 보기`;
    b.addEventListener('mousedown', (e) => e.preventDefault()); // 선택 유지
    b.addEventListener('click', (e) => { e.stopPropagation(); hidePill(); showBubble(text, rect, example); });
    pill.append(b);
    root.append(pill);
    const r = rect || { left: 0, right: 0, top: 0, bottom: 0 };
    place(pill, { left: r.right - 15, top: r.top, bottom: r.bottom }, 30, 30);
  }

  function showBubble(text, rect, example = '') {
    ensureHost();
    hideAll();
    currentQuery = tidy(text) || text;
    currentLang = settings.lang || 'enko';
    lastRect = rect;

    bubble = el('div', 'wrap');
    const box = el('div', 'bubble');
    const bar = el('div', 'bar');
    const q = el('div', 'q', currentQuery);
    q.title = currentQuery;
    const seg = el('div', 'seg');
    const langs = { enko: '영한', koko: '국어' };
    const segButtons = {};
    for (const [k, label] of Object.entries(langs)) {
      const btn = el('button', k === currentLang ? 'on' : '', label);
      btn.addEventListener('click', () => {
        currentLang = k;
        for (const [kk, bb] of Object.entries(segButtons)) bb.className = kk === k ? 'on' : '';
        load();
      });
      segButtons[k] = btn;
      seg.append(btn);
    }
    const x = el('button', 'x', '×');
    x.title = '닫기 (Esc)';
    x.addEventListener('click', hideAll);
    bar.append(q, seg, x);

    const body = el('div', 'body');
    const foot = el('div', 'foot');
    const link = el('a', null, '네이버 사전에서 자세히 보기 ↗');
    link.target = '_blank';
    link.rel = 'noopener noreferrer';
    foot.append(link);
    box.append(bar, body, foot);
    bubble.append(box);
    root.append(bubble);
    place(bubble, rect, 340, 200);

    function load() {
      const id = ++requestId;
      body.replaceChildren(el('div', 'msg', '찾는 중…'));
      chrome.runtime.sendMessage({ type: 'lookup', query: currentQuery, lang: currentLang }, (res) => {
        if (id !== requestId || !bubble) return;
        if (chrome.runtime.lastError || !res) {
          body.replaceChildren(el('div', 'msg', '확장 프로그램이 업데이트됐어요. 페이지를 새로고침해 주세요.'));
          return;
        }
        link.href = res.url;
        if (!res.ok) body.replaceChildren(el('div', 'msg', res.error));
        else if (!res.entries.length) body.replaceChildren(el('div', 'msg', '검색 결과가 없어요.'));
        else renderEntries(body, res.entries, {
          maxEntries: 4, maxMeans: 4, lang: currentLang, example,
          sourceUrl: location.href, sourceTitle: document.title,
        });
        place(bubble, lastRect, 340, box.offsetHeight);
      });
    }
    load();
  }

  const inside = (e) => host && e.composedPath().includes(host);

  document.addEventListener('mousedown', (e) => { if (!inside(e)) hideAll(); }, true);
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') hideAll(); }, true);
  window.addEventListener('scroll', hidePill, { passive: true, capture: true });

  document.addEventListener('dblclick', (e) => {
    if (!settings.dblclick || inside(e) || isEditable(e.target)) return;
    setTimeout(() => {
      const info = selectionInfo();
      if (info && looksLikeWord(info.text)) showBubble(info.text, info.rect, info.example);
    }, 0);
  }, true);

  document.addEventListener('mouseup', (e) => {
    if (e.button !== 0 || inside(e) || isEditable(e.target)) return;
    if (e.detail >= 2 && settings.dblclick) return; // 더블클릭은 위에서 처리
    if (!settings.selectButton) return;
    setTimeout(() => {
      const info = selectionInfo();
      if (info && looksLikeWord(info.text)) showPill(info.rect, info.text, info.example);
      else hidePill();
    }, 0);
  }, true);

  chrome.runtime.onMessage.addListener((msg) => {
    if (msg?.type === 'show' && msg.text) {
      const info = selectionInfo();
      showBubble(msg.text, info?.rect || null, info?.example || '');
    } else if (msg?.type === 'lookupSelection') {
      const info = selectionInfo();
      // 선택이 있는 프레임만 반응 (all_frames 이라 여러 프레임에 전달됨)
      if (info && info.text.length <= 200) showBubble(info.text, info.rect, info.example);
    }
  });
})();
