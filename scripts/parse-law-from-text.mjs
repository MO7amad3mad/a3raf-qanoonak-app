/**
 * يحوّل نصاً خاماً مستخرجاً (سطر أوّل كل مادة: «رقمـ») إلى JSON للمكتبة.
 * استخدام: node scripts/parse-law-from-text.mjs labor | cpp
 *
 * المصدر المرجعي للتحقق: الجريدة الرسمية - النُسَخ المعروضة هنا نقطة انطلاق فقط.
 */
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { finalizeLawArticleDraft } from './law-parse-utils.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

/** سطر بدء المادة اختياري: الرقم ثم حرف عربي واحد ثم ربما مسافة ثم ـ */
const ARTICLE_LINE_RE_SUFFIX = /^(\d{1,3})([أبتثجحخدذرزسشصضطظعغفقكلمنهوي]?)\s*ـ\s*(.*)$/u;

function isFooter(t) {
  return (
    !t ||
    t === 'Page updated' ||
    t === 'Google Sites' ||
    t === 'Report abuse' ||
    t.startsWith('Skip to ') ||
    t.startsWith('PURL:') ||
    /^https?:\/\//iu.test(t)
  );
}

function maybePendingTitle(trimmed, maxLen = 140) {
  if (!trimmed || trimmed.length > maxLen) return false;
  if (/^\(|^\d/.test(trimmed)) return false;
  if (!/\.$/.test(trimmed)) return false;
  return true;
}

function peekNextNonEmpty(lines, from) {
  for (let j = from; j < lines.length; j++) {
    const t = lines[j].trim();
    if (t) return { trimmed: t, index: j };
  }
  return null;
}

function lineLooksLikeClauseOrNumbered(trimmed) {
  return /^(\(|（)/u.test(trimmed) || /^[٠-٩0-9]+[\).\s\-]/u.test(trimmed.trim());
}

function pullTitleBeforeNextArticle(lines, bodyLineIndex, setPendingTitle, articleLineRe) {
  const t = lines[bodyLineIndex].trim();
  if (!t) return false;
  const next = peekNextNonEmpty(lines, bodyLineIndex + 1);
  if (!next || !articleLineRe.test(next.trimmed)) return false;
  if (lineLooksLikeClauseOrNumbered(t)) return false;
  if (t.length > 220) return false;
  setPendingTitle(t.replace(/\.\s*$/, '').trim());
  return true;
}

function articleKey(base, suf) {
  const s = (suf || '').trim();
  return s ? `${+base}${s}` : String(+base);
}

/**
 * @param {{
 *   id: string;
 *   src: string;
 *   out: string;
 *   lawKey: string;
 *   lawNameAr: string;
 *   versionNote: string;
 *   startLineRe: RegExp;
 *   endAfterNumeric: number;
 *   endSuffix?: string;
 *   useArticleSuffix: boolean;
 * }} cfg
 */
function parseLaw(cfg) {
  const raw = fs.readFileSync(cfg.src, 'utf8');
  const lines = raw.split(/\r?\n/);
  const articleLineRe = cfg.useArticleSuffix
    ? ARTICLE_LINE_RE_SUFFIX
    : /^(\d{1,4})([أبتثجحخدذرزسشصضطظعغفقكلمنهوي]?)\s*ـ\s*(.*)$/u;

  let start = -1;
  for (let i = 0; i < lines.length; i++) {
    const t = lines[i].trim();
    if (cfg.startLineRe.test(t)) {
      start = i;
      break;
    }
  }
  if (start === -1) throw new Error(`[${cfg.id}] لم يُعثر على سطر البداية`);

  let pendingTitle = null;
  for (let b = start - 1; b >= 0 && b >= start - 6; b--) {
    const t = lines[b].trim();
    if (!t) continue;
    if (maybePendingTitle(t)) pendingTitle = t.replace(/\.\s*$/, '').trim();
    break;
  }

  const articles = [];
  let i = start;
  let stopAll = false;

  while (i < lines.length && !stopAll) {
    const trimmed = lines[i].trim();
    /** تذييلات صفحات وسط النص: لا تُنهي الملف بالكامل */
    if (isFooter(trimmed)) {
      i++;
      continue;
    }

    if (trimmed.match(/^الجدول رقم|^الملحق\s|^الباب\s+ال/) && articles.length >= 120) {
      const last = articles[articles.length - 1];
      if (last && +last._n >= cfg.endAfterNumeric) break;
    }

    const m = trimmed.match(articleLineRe);
    if (m) {
      const base = m[1];
      const suf = cfg.useArticleSuffix ? m[2] || '' : '';
      let rest = cfg.useArticleSuffix ? m[3] ?? '' : m[3] ?? '';

      /** قانون العمل: تجاهل نسخة الجدول لـ«1ـ اسم صاحب المصنع» التي تكون بعد المواد الرئيسية */
      if (cfg.id === 'labor' && +base === 1 && /\bاسم صاحب المصنع\b/u.test(trimmed)) {
        break;
      }

      const articleNumber = articleKey(base, suf);

      let title =
        pendingTitle ??
        (`المادة ${articleNumber}`).trim();
      title = title.replace(/\.\s*$/, '').trim();
      pendingTitle = null;

      let body = rest;
      i++;

      while (i < lines.length) {
        const t = lines[i].trim();
        if (isFooter(t)) {
          i++;
          continue;
        }
        const nextArticle = lines[i].trim().match(articleLineRe);
        if (nextArticle) break;

        if (!t) {
          body += '\n';
          i++;
          continue;
        }
        const setPen = (s) => {
          pendingTitle = s;
        };
        if (pullTitleBeforeNextArticle(lines, i, setPen, articleLineRe)) {
          i++;
          continue;
        }
        /** إيقاف عند جداول الملحق لقانون العمل */
        if (
          cfg.id === 'labor' &&
          /^الجدول رقم/u.test(lines[i]) &&
          +articleNumber >= 120
        ) {
          break;
        }

        body += `\n${lines[i]}`;
        i++;
      }
      body = body.trim();

      const kwSource = `${title}`;
      const kw = [...new Set(kwSource.split(/[\s،؛.]+/).filter((w) => w.length >= 3))].slice(0, 10);

      articles.push({
        articleNumber,
        _n: +base,
        title,
        officialText: body,
        dialectExplanation: '',
        keywords: kw.length ? kw : [`مادة_${articleNumber}`],
      });

      const done =
        +base === cfg.endAfterNumeric &&
        (cfg.endSuffix === undefined || (cfg.endSuffix || '') === (suf || ''));
      if (done) {
        stopAll = true;
        break;
      }
      continue;
    }

    if (maybePendingTitle(trimmed)) {
      pendingTitle = trimmed.replace(/\.\s*$/, '').trim();
    }
    i++;
  }

  for (const a of articles) delete a._n;

  const uniq = new Map();
  let dupDrop = 0;
  for (const a of articles) {
    if (!uniq.has(a.articleNumber)) {
      uniq.set(a.articleNumber, a);
    } else {
      dupDrop++;
    }
  }

  function sortKey(numStr) {
    const mm = String(numStr).match(/^(\d+)(.*)$/u);
    if (!mm) return [0, numStr];
    return [+mm[1], mm[2] || ''];
  }
  const articlesSorted = [...uniq.values()]
    .sort((a, b) => {
      const ka = sortKey(a.articleNumber);
      const kb = sortKey(b.articleNumber);
      if (ka[0] !== kb[0]) return ka[0] - kb[0];
      return String(ka[1]).localeCompare(String(kb[1]), 'ar');
    })
    .map((a) => finalizeLawArticleDraft(a));

  if (cfg.id === 'labor') {
    if (articlesSorted.length !== 127 || articlesSorted[articlesSorted.length - 1]?.articleNumber !== '127') {
      throw new Error(
        `[labor] يُتوقع 127 مادة تنتهي عند 127؛ الناتج: ${articlesSorted.length}، آخر مادة: ${articlesSorted[articlesSorted.length - 1]?.articleNumber}`
      );
    }
    const n39 = articlesSorted.find((x) => x.articleNumber === '39');
    if (!n39) throw new Error('[labor] المادة 39 مفقودة');
  }

  if (cfg.id === 'cpp') {
    const last = articlesSorted[articlesSorted.length - 1]?.articleNumber;
    if (last !== '213') {
      throw new Error(`[cpp] يُتوقع أن تنتهي المواد عند 213؛ آخر مادة: ${last}`);
    }
  }

  const jsonDoc = {
    lawKey: cfg.lawKey,
    lawNameAr: cfg.lawNameAr,
    versionNote: cfg.versionNote,
    articles: articlesSorted,
  };

  fs.mkdirSync(path.dirname(cfg.out), { recursive: true });
  const jsonStr = JSON.stringify(jsonDoc, null, 2);
  fs.writeFileSync(cfg.out, jsonStr, 'utf8');
  JSON.parse(jsonStr);

  const nums = articlesSorted.map((a) => a.articleNumber);
  console.log(
    JSON.stringify(
      {
        id: cfg.id,
        written: cfg.out,
        articles: articlesSorted.length,
        duplicatesSkipped: dupDrop,
        lastArticle: nums[nums.length - 1],
      },
      null,
      2
    )
  );
}

const OUT_DIR = path.join(__dirname, '..', 'src', 'assets', 'laws_data');

const CONFIGS = {
  labor: {
    id: 'labor',
    src: path.join(__dirname, 'source_labor_act_1997_ar.txt'),
    out: path.join(OUT_DIR, 'labor_law.json'),
    lawKey: 'labor',
    lawNameAr: 'قانون العمل السوداني لسنة ١٩٩٧ م',
    versionNote:
      'استُخرج آلياً من نص خام مع تنظيف OCR (إزالة ھ→ه، كشيدة، وعلامات .* و** وغيرها في العناوين والمتون) ثم التوحيد في العناوين والكلمات المفتاحية. يُراجع بالجريدة الرسمية.',
    /** ھ أو ه وأحياناً فارغة قبل الفاصلة */
    startLineRe: /^1ـ\s+يسم[uى].*قانون العمل/u,
    endAfterNumeric: 127,
    endSuffix: '',
    useArticleSuffix: false,
  },
  cpp: {
    id: 'cpp',
    src: path.join(__dirname, 'source_criminal_procedure_1991_ar.txt'),
    out: path.join(OUT_DIR, 'criminal_procedure_1991.json'),
    lawKey: 'criminal_procedure',
    lawNameAr: 'قانون الإجراءات الجنائية السوداني لسنة ١٩٩١ م',
    versionNote:
      'استُخرج آلياً من نص خام مع تنظيف OCR ومواد فرعية بصيغة 129أ، 188أ. يُراجع بالجريدة الرسمية.',
    startLineRe:
      /^1ـ\s+يسمى هذا القانون.*?الإجراءات الجنائية.*?1991/u,
    endAfterNumeric: 213,
    endSuffix: '',
    useArticleSuffix: true,
  },
};

const which = process.argv[2];
if (!which || !CONFIGS[which]) {
  console.error('الاستخدام: node scripts/parse-law-from-text.mjs <labor|cpp>');
  process.exit(1);
}
parseLaw(CONFIGS[which]);
