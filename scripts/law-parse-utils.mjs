/**
 * أدوات مشتركة: تنظيف OCR، توحيد أحرف، عناوين، وكلمات مفتاحية للبحث.
 */

const ALEF_VARIANTS = /[\u0622\u0623\u0625\u0671]/g; // آ أ إ ٱ → ا للبحث في الكلمات المفتاحية

/** ھ (هاء أردو/فارسية شائعة في الـ OCR) → ه */
export function normalizeHehVariants(s) {
  if (!s) return '';
  return s.replace(/\u06C1/g, '\u0647');
}

/** توحيد ألف المواد للكلمات المفتاحية فقط */
export function normalizeKeywordAlefs(token) {
  if (!token) return '';
  let t = token.replace(ALEF_VARIANTS, '\u0627');
  t = t.replace(/\u0627\u0627+/g, '\u0627');
  return t;
}

/** إزالة علامات OCR شائعة من العنوان والمتن */
export function cleanOcrArtifacts(s) {
  if (!s) return '';
  let t = normalizeHehVariants(String(s)).replace(/\r\n/g, '\n');

  t = t
    .replace(/\u0640{2,}/g, '')
    .replace(/\u0640/g, '');

  const lines = t.split('\n').map((line) => {
    let L = line;
    L = L.replace(/\s+[\.\uff0e]\s*\*+\s*$/u, '');
    L = L.replace(/\s*\.\*\s*$/u, '');
    L = L.replace(/\s*\*{1,6}\s*$/u, '');
    L = L.replace(/^\*{1,6}\s*$/u, '');
    return L.trimEnd();
  });
  t = lines.join('\n');

  t = t.replace(/^[_\-\s]{4,}$/gm, '');
  t = t.replace(/\*{2,}/g, '');
  t = t.replace(/\s+[\.…]\*\s*/gu, '.');

  t = t
    .split('\n')
    .map((L) => L.replace(/[ \t]{2,}/g, ' ').trimEnd())
    .join('\n');

  return t.trim();
}

export function sanitizeTitleTail(title) {
  return title.replace(/\s*[\*_]{1,5}\s*$/u, '').replace(/\s*\.\*\s*$/u, '').trim();
}

/**
 * عنوان المادة بدون بادئة «المادة 28 …» أو «28: …»
 */
export function extractTitleOnly(title, articleNumber) {
  let t = sanitizeTitleTail(cleanOcrArtifacts(title));
  t = normalizeHehVariants(t);
  t = t.replace(/^المادة\s*\d+[أبتثجحخدذرزسشصضطظعغفقكلمنهوي]?\s*/u, '');
  t = t.replace(/^[:.;،٫\uFF1A\u061B\-–]+\s*/u, '');
  if (articleNumber) {
    const esc = articleNumber.replace(/[.*+?^${}()|[\]\\]/g, '\\$&');
    t = t.replace(new RegExp(`^${esc}\\s*[:.;،\\uFF1A\u061B\\-–]+\\s*`, 'u'), '');
  }
  t = sanitizeTitleTail(t.trim());
  if (!t)
    return `مادة ${articleNumber || ''}`.trim() || 'بدون عنوان';
  return t;
}

export function buildKeywordsFromTitle(titleForSearch) {
  const parts = titleForSearch.split(/[\s،؛.:/]+/).filter((w) => w.length >= 3);
  const seen = new Set();
  const out = [];
  for (const p of parts) {
    const k = normalizeKeywordAlefs(p.trim());
    if (k.length < 3) continue;
    if (!seen.has(k)) {
      seen.add(k);
      out.push(k);
    }
    if (out.length >= 10) break;
  }
  return out;
}

/** تطبيق نهائي على سجل المادة قبل الكتابة إلى JSON */
export function finalizeLawArticleDraft(a) {
  const articleNumber = a.articleNumber;
  const rawTitle = a.title ?? '';
  const rawBody = a.officialText ?? '';

  const officialText = cleanOcrArtifacts(rawBody);
  const title = extractTitleOnly(rawTitle, articleNumber);
  const keywords = buildKeywordsFromTitle(title);
  return {
    articleNumber,
    title,
    officialText,
    dialectExplanation: a.dialectExplanation ?? '',
    keywords: keywords.length ? keywords : [`مادة_${articleNumber}`],
  };
}
