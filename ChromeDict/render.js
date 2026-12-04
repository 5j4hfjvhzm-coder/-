// 사전 결과를 그리는 공통 코드 (팝업·사이드 패널·페이지 말풍선이 같이 씀)
(function () {
  const el = (tag, cls, text) => {
    const n = document.createElement(tag);
    if (cls) n.className = cls;
    if (text != null) n.textContent = text;
    return n;
  };

  function speak(text) {
    if (!('speechSynthesis' in window)) return;
    speechSynthesis.cancel();
    const u = new SpeechSynthesisUtterance(text);
    u.lang = /[가-힣]/.test(text) ? 'ko-KR' : 'en-US';
    u.rate = 0.9;
    speechSynthesis.speak(u);
  }

  /**
   * @param {HTMLElement} box
   * @param {Array} entries naver.js 의 결과
   * @param {{maxEntries?: number, maxMeans?: number}} opts
   */
  function renderEntries(box, entries, opts = {}) {
    const { maxEntries = 20, maxMeans = 10 } = opts;
    box.replaceChildren();
    for (const e of entries.slice(0, maxEntries)) {
      const item = el('div', 'qd-entry');
      const head = el('div', 'qd-head');
      const w = el('span', 'qd-word', e.word);
      if (e.superscript) w.append(el('sup', null, e.superscript));
      head.append(w);
      if (/[A-Za-z]/.test(e.word)) {
        const btn = el('button', 'qd-speak', '🔊');
        btn.type = 'button';
        btn.title = '발음 듣기';
        btn.addEventListener('click', (ev) => { ev.stopPropagation(); speak(e.word); });
        head.append(btn);
      }
      if (e.phonetic) head.append(el('span', 'qd-phon', e.phonetic));
      item.append(head);

      const list = el('ol', 'qd-means');
      let count = 0;
      for (const g of e.groups) {
        for (const m of g.means) {
          if (count >= maxMeans) break;
          const li = el('li');
          if (g.pos) li.append(el('span', 'qd-pos', g.pos), ' ');
          li.append(m);
          list.append(li);
          count++;
        }
      }
      if (count) item.append(list);
      else item.append(el('div', 'qd-empty', '뜻 정보가 없어요.'));
      if (e.source) item.append(el('div', 'qd-src', e.source));
      box.append(item);
    }
  }

  globalThis.QuickDictRender = { renderEntries, speak, el };
})();
