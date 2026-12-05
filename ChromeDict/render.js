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
   * @param {{maxEntries?: number, maxMeans?: number, lang?: string, example?: string, sourceUrl?: string, sourceTitle?: string}} opts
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
      const star = el('button', 'qd-star', '☆');
      star.type = 'button';
      const paint = (on) => {
        star.textContent = on ? '★' : '☆';
        star.classList.toggle('on', on);
        star.title = on ? '단어장에서 빼기' : '단어장에 저장';
      };
      Saved.has(e.word).then(paint);
      star.addEventListener('click', async (ev) => {
        ev.stopPropagation();
        paint(await Saved.toggle(e, opts));
      });
      head.append(star);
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

  // ---- 단어장 (chrome.storage.local 'saved') ----
  const key = (w) => w.trim().toLowerCase();
  const Saved = {
    async list() {
      const { saved = [] } = await chrome.storage.local.get('saved');
      return saved;
    },
    async has(word) {
      return (await Saved.list()).some((s) => key(s.word) === key(word));
    },
    async remove(word) {
      const list = (await Saved.list()).filter((s) => key(s.word) !== key(word));
      await chrome.storage.local.set({ saved: list });
    },
    async clear() {
      await chrome.storage.local.set({ saved: [] });
    },
    /** 저장돼 있으면 빼고, 없으면 넣는다. 넣었으면 true */
    async toggle(entry, opts = {}) {
      const list = await Saved.list();
      if (list.some((s) => key(s.word) === key(entry.word))) {
        await Saved.remove(entry.word);
        return false;
      }
      const means = [];
      for (const g of entry.groups) for (const m of g.means) if (means.length < 5) means.push(m);
      list.unshift({
        word: entry.word,
        meaning: means.join('; '),
        pos: [...new Set(entry.groups.map((g) => g.pos).filter(Boolean))].join(', '),
        phonetic: entry.phonetic || '',
        example: opts.example || '',
        lang: opts.lang || 'enko',
        url: opts.sourceUrl || '',
        title: opts.sourceTitle || '',
        date: new Date().toISOString(),
      });
      await chrome.storage.local.set({ saved: list });
      return true;
    },
  };

  globalThis.QuickDictRender = { renderEntries, speak, el, Saved };
})();
