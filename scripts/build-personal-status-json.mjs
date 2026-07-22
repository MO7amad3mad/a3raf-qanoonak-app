/**
 * يُولِّد src/assets/laws_data/personal_status.json من ملف النص الخام المستخرج.
 * يستخدم law-parse-utils.mjs للتنظيف وتوحيد العناوين والكلمات المفتاحية.
 */
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';
import { finalizeLawArticleDraft } from './law-parse-utils.mjs';

const __dirname = path.dirname(fileURLToPath(import.meta.url));

const SRC = path.join(__dirname, 'personal_status_source_meelawfirm.txt');
const OUT = path.join(__dirname, '..', 'src', 'assets', 'laws_data', 'personal_status.json');

const ARTICLE_START = /^(\d{1,3})\s*ـ\s+/u;

function isFooter(t) {
  return (
    t === 'Page updated' ||
    t === 'Google Sites' ||
    t === 'Report abuse' ||
    t.startsWith('Skip to ') ||
    t.startsWith('PURL:') ||
    /^https?:\/\//iu.test(t)
  );
}

/** سطر عنوان مادة قبل «رقمـ» غالباً ينتهي بنقطة (سطر وحده في المصدر). */
function maybePendingTitle(trimmed) {
  if (!trimmed || trimmed.length > 140) return false;
  if (/^\(|^\d/.test(trimmed)) return false;
  if (!/\.$/.test(trimmed)) return false;
  if (/^[ـ\s]+$/.test(trimmed)) return false;
  return true;
}

function peekNextNonEmpty(lines, from) {
  for (let j = from; j < lines.length; j++) {
    const t = lines[j].trim();
    if (t) return { raw: lines[j], trimmed: t, index: j };
  }
  return null;
}

function lineLooksLikeClauseOrNumbered(trimmed) {
  return /^(\(|（)/u.test(trimmed) || /^[٠-٩0-9]+[\).\s\-]/u.test(trimmed.trim());
}

/** عنوان فصل يظهر مباشرة قبل «المادة التالية». */
function pullTitleBeforeNextArticle(lines, bodyLineIndex, pendingTitleSetter) {
  const t = lines[bodyLineIndex].trim();
  if (!t) return false;
  const next = peekNextNonEmpty(lines, bodyLineIndex + 1);
  if (!next || !ARTICLE_START.test(next.trimmed)) return false;
  if (lineLooksLikeClauseOrNumbered(t)) return false;
  if (t.length > 220) return false;
  pendingTitleSetter(t.replace(/\.\s*$/, '').trim());
  return true;
}

function main() {
  const raw = fs.readFileSync(SRC, 'utf8');
  const lines = raw.split(/\r?\n/);

  let start = -1;
  for (let i = 0; i < lines.length; i++) {
    const t = lines[i].trim();
    if (/^1ـ\s+يسمى/u.test(t)) {
      start = i;
      break;
    }
  }
  if (start === -1) throw new Error('لم يُعثر على المادة 1 في الملف المصدري');

  let pendingTitle = null;
  for (let b = start - 1; b >= 0 && b >= start - 4; b--) {
    const t = lines[b].trim();
    if (!t) continue;
    if (maybePendingTitle(t)) pendingTitle = t.replace(/\.\s*$/, '').trim();
    break;
  }

  const articles = [];
  let i = start;
  while (i < lines.length) {
    const trimmed = lines[i].trim();
    if (isFooter(trimmed)) {
      i++;
      continue;
    }

    const m = trimmed.match(/^(\d{1,3})\s*ـ\s*(.*)$/u);
    if (m) {
      const articleNumber = String(parseInt(m[1], 10));
      let title =
        pendingTitle ??
        (`المادة ${articleNumber}`)
          .replace(/\s+$/, '')
          .trim();
      title = title.replace(/\.\s*$/, '').trim();
      pendingTitle = null;

      let body = m[2] ?? '';
      i++;
      while (i < lines.length) {
        const t = lines[i].trim();
        if (isFooter(t)) {
          i++;
          continue;
        }
        if (ARTICLE_START.test(t)) break;
        if (!t) {
          body += '\n';
          i++;
          continue;
        }
        const setPen = (s) => {
          pendingTitle = s;
        };
        if (pullTitleBeforeNextArticle(lines, i, setPen)) {
          i++;
          continue;
        }
        body += `\n${lines[i]}`;
        i++;
      }
      body = body.trim();

      articles.push({
        articleNumber,
        title,
        officialText: body,
        dialectExplanation: '',
      });
      continue;
    }

    if (maybePendingTitle(trimmed)) {
      pendingTitle = trimmed.replace(/\.\s*$/, '').trim();
    }
    i++;
  }

  const uniq = new Map();
  let dupDrop = 0;
  for (const a of articles) {
    if (!uniq.has(a.articleNumber)) {
      uniq.set(a.articleNumber, a);
    } else {
      dupDrop++;
    }
  }
  const articlesSorted = [...uniq.entries()]
    .sort((x, y) => +x[0] - +y[0])
    .map(([, v]) => finalizeLawArticleDraft(v));

  const doc = {
    lawKey: 'personal_status',
    lawNameAr: 'قانون الأحوال الشخصية للمسلمين لسنة ١٩٩١ م',
    versionNote:
      'استُخرج هذا النص آلياً من نص خام (Meelawfirm / مصادر إلكترونية) مع تنظيف OCR وتوحيد عناوين المواد. يجب مطابقته حرفياً بالجريدة الرسمية.',
    articles: articlesSorted,
  };

  fs.mkdirSync(path.dirname(OUT), { recursive: true });
  const jsonOut = JSON.stringify(doc, null, 2);
  fs.writeFileSync(OUT, jsonOut, 'utf8');
  JSON.parse(jsonOut);

  const nums = articlesSorted.map((a) => +a.articleNumber).sort((a, b) => a - b);
  const max = nums[nums.length - 1];
  const gaps = [];
  for (let n = 1; n <= max; n++) {
    if (!nums.includes(n)) gaps.push(n);
  }
  if (articlesSorted.length !== 411 || max !== 411 || gaps.length) {
    throw new Error(
      `personal_status: يُتوقع 411 مادة متصلة 1..411؛ عدد=${articlesSorted.length} max=${max} gaps=${JSON.stringify(gaps)}`
    );
  }
  console.log(
    JSON.stringify(
      {
        written: OUT,
        articles: articlesSorted.length,
        duplicatesSkipped: dupDrop,
        lastArticle: max,
        gaps,
      },
      null,
      2
    )
  );
}

main();
