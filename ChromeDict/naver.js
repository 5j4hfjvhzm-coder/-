// 네이버 사전 검색 (비공식 API) — WatchDict/Shared/NaverDict.swift 와 같은 방식.
// https://github.com/seia-soto/naverDict 가 쓰는 dict.naver.com/api3/{언어}/search 엔드포인트.

export const LANGS = {
  enko: { label: '영한', host: 'en.dict.naver.com' },
  koko: { label: '국어', host: 'ko.dict.naver.com' },
};

export function webUrl(query, lang = 'enko') {
  const host = (LANGS[lang] || LANGS.enko).host;
  return `https://${host}/#/search?query=${encodeURIComponent(query.trim())}`;
}

export async function search(query, lang = 'enko') {
  const q = (query || '').trim();
  if (!q) return [];
  if (!LANGS[lang]) lang = 'enko';
  let lastError = new Error('사전 결과를 읽지 못했어요.');
  // 언어별 도메인 → 실패하면 dict.naver.com 으로 한 번 더
  for (const host of [LANGS[lang].host, 'dict.naver.com']) {
    try {
      return await request(q, lang, host);
    } catch (e) {
      lastError = e;
    }
  }
  throw lastError;
}

async function request(query, lang, host) {
  const params = new URLSearchParams({ query, m: 'pc', range: 'word' });
  const url = `https://${host}/api3/${lang}/search?${params}`;
  const ctrl = new AbortController();
  const timer = setTimeout(() => ctrl.abort(), 10000);
  try {
    const res = await fetch(url, {
      signal: ctrl.signal,
      credentials: 'omit',
      headers: { Accept: 'application/json, text/plain, */*' },
    });
    if (!res.ok) throw new Error(`사전 서버 응답 오류 (${res.status})`);
    return parse(await res.json());
  } catch (e) {
    if (e.name === 'AbortError') throw new Error('사전 서버가 응답하지 않아요.');
    if (e instanceof TypeError) throw new Error('인터넷 연결을 확인해 주세요.');
    throw e;
  } finally {
    clearTimeout(timer);
  }
}

export function parse(root) {
  const listMap = root?.searchResultMap?.searchResultListMap;
  if (!listMap) throw new Error('사전 결과를 읽지 못했어요.');
  const items = listMap.WORD?.items;
  if (!Array.isArray(items)) return [];
  return items.map(entryFrom).filter(Boolean);
}

function entryFrom(item) {
  const word = clean(item.expEntry);
  if (!word) return null;

  let phonetic = null;
  if (Array.isArray(item.searchPhoneticSymbolList)) {
    const parts = item.searchPhoneticSymbolList
      .map((s) => {
        const value = clean(s.symbolValue ?? s.phoneticSymbol);
        if (!value) return null;
        const type = clean(s.symbolType);
        return type ? `${type} [${value}]` : `[${value}]`;
      })
      .filter(Boolean);
    if (parts.length) phonetic = parts.slice(0, 2).join('  ');
  }

  const groups = [];
  for (const c of item.meansCollector || []) {
    const pos = [clean(c.partOfSpeech), clean(c.partOfSpeech2)].find(Boolean) || null;
    let means;
    if (Array.isArray(c.means)) means = c.means.map((m) => clean(m.value)).filter(Boolean);
    else means = clean(c.value) ? [clean(c.value)] : [];
    if (means.length) groups.push({ pos, means });
  }

  return {
    word,
    superscript: clean(item.expEntrySuperscript) || null,
    phonetic,
    source: clean(item.sourceDictnameKO) || null,
    groups,
  };
}

const NAMED = { '&nbsp;': ' ', '&lt;': '<', '&gt;': '>', '&quot;': '"', '&#39;': "'", '&apos;': "'", '&middot;': '·' };

// HTML 태그를 지우고 엔티티를 풀어 한 줄 텍스트로 만든다.
export function clean(html) {
  if (typeof html !== 'string' || !html) return '';
  let s = html.replace(/<[^>]+>/g, '');
  for (const [k, v] of Object.entries(NAMED)) s = s.split(k).join(v);
  s = s.replace(/&#(x?)([0-9a-fA-F]+);/g, (m, x, n) => {
    const code = parseInt(n, x ? 16 : 10);
    try { return String.fromCodePoint(code); } catch { return m; }
  });
  s = s.replace(/&amp;/g, '&');
  return s.replace(/\s+/g, ' ').trim();
}
