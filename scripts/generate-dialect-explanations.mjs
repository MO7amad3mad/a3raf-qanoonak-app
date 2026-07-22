/**
 * يملأ حقول dialectExplanation في ملفات JSON تحت src/assets/laws_data/
 * اعتماداً على officialText عبر Groq (OpenAI-compatible API). يصفّ الدارجة السودانية «البَيْضاء».
 *
 * يتطلّب: GROQ_API_KEY في البيئة أو في ملف `.env` بجذر المشروع.
 *
 * استخدام:
 *   node scripts/generate-dialect-explanations.mjs
 *   node scripts/generate-dialect-explanations.mjs --law=labor --limit=5
 *   node scripts/generate-dialect-explanations.mjs --law=personal_status --force
 *   node scripts/generate-dialect-explanations.mjs --law=cpp --delay-ms=600
 *
 * قيمة --law: all | labor | personal_status | criminal_procedure
 */
import fs from 'fs';
import path from 'path';
import { fileURLToPath } from 'url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const ROOT = path.join(__dirname, '..');
const LAWS_DIR = path.join(ROOT, 'src', 'assets', 'laws_data');

const DEFAULT_API_URL = 'https://api.groq.com/openai/v1/chat/completions';
const MAX_OFFICIAL_CHARS = 28000;

const LAW_FILES = {
  labor: 'labor_law.json',
  personal_status: 'personal_status.json',
  criminal_procedure: 'criminal_procedure_1991.json',
};

/** تعليمات النموذج (متوافقة مع طلب العميل) */
const SYSTEM_PROMPT = `
أنت تكتب فقرة قصيرة واحدة أو فقرتين كحدّ أقصى بالدارجة السودانية «البَيْضاء»: لغة شارع سودانية مهذّبة ومفهومة لكل المواطنين، بدون فصاحة ثقيلة.

إلزامات:
• ابدأ أحياناً بأحد التعبيرات (لا تستخدم نفس الجملة في كل المواد؛ نوّع): «يا زول»، «ببساطة كدة»، «المادة دي بتقول»، «المادة دي معناها»، «خلّينا نقول إنو»...
• لا تكتب عنواناً ولا «رقم مادة». اكتُب شرحاً مباشراً بلهجة المحادثة البسيطة.
• ركّز على الفائدة العملية للزول العادي في حياته اليومية: حق جديد، واجب عليه، ممنوع ليهو، خطوة لازم يعملها لو حصل كذا...
• إذا المادة إجرائية فقط وتقنية (إجراءات محكمة/نيابة/أوراق)، لخِّص المعنى المهم للمواطن في جملة أو جملتين بس لا أكثر.
• لا تنسَخ النص الرسمي؛ اشرح المعنى بكلمات بسيطة.
• لا تقدِّم استشارة نهائية ولا تأكّد لمخاصم قضائي؛ لهجة محايدة وحذرة.
• الرد بدون نقاط تقويم ولا نقاط ارقام، نص واحد متصل أو قطعتين صغيرة.
`.trim();

function loadDotEnv() {
  const p = path.join(ROOT, '.env');
  if (!fs.existsSync(p)) return;
  fs.readFileSync(p, 'utf8').split('\n').forEach((raw) => {
    const line = raw.replace(/^\ufeff/, '').trim();
    if (!line || line.startsWith('#')) return;
    const eq = line.indexOf('=');
    if (eq < 1) return;
    const k = line.slice(0, eq).trim();
    let v = line.slice(eq + 1).trim();
    if (
      (v.startsWith('"') && v.endsWith('"')) ||
      (v.startsWith("'") && v.endsWith("'"))
    ) {
      v = v.slice(1, -1);
    }
    if (!process.env[k]) process.env[k] = v;
  });
}

function parseArgs() {
  const out = {
    law: 'all',
    limit: Infinity,
    force: false,
    dryRun: false,
    delayMs: 450,
    startIndex: 0,
  };
  for (let i = 2; i < process.argv.length; i++) {
    const a = process.argv[i];
    if (a === '--force') out.force = true;
    else if (a === '--dry-run') out.dryRun = true;
    else if (a.startsWith('--law=')) out.law = a.slice(6).trim();
    else if (a.startsWith('--limit=')) out.limit = +a.slice(8) || 0;
    else if (a.startsWith('--delay-ms=')) out.delayMs = +a.slice(11) || 0;
    else if (a.startsWith('--start=')) out.startIndex = +a.slice(8) || 0;
  }
  return out;
}

function getGroqApiKey() {
  return process.env.GROQ_API_KEY?.trim();
}

function getGroqModel() {
  return process.env.GROQ_MODEL?.trim() || 'llama-3.3-70b-versatile';
}

function getChatCompletionsUrl() {
  const fromEnv = process.env.GROQ_API_URL?.trim();
  if (!fromEnv) return DEFAULT_API_URL;
  if (fromEnv.endsWith('/chat/completions')) return fromEnv;
  return `${fromEnv.replace(/\/$/, '')}/chat/completions`;
}

function sleep(ms) {
  return new Promise((r) => setTimeout(r, ms));
}

async function groqExplainDialect({
  lawNameAr,
  articleNumber,
  title,
  officialText,
}) {
  let text = officialText || '';
  if (text.length > MAX_OFFICIAL_CHARS) {
    text =
      text.slice(0, MAX_OFFICIAL_CHARS) +
      '\n\n[(جزء من النص اختصر للحد الأقصى للمعالجة — اعتمد المعنى العام لهذه المادة).]';
  }

  const userMsg = `
القانون: ${lawNameAr}
رقم المادة (للمعلومة فقط — لا تذكر الرقم صراحة في جوابك للمستخدم): ${articleNumber}
عنوان المادة (مساعدة لك قد يكون فارغ أو تقني — لا تنقل عنواناً رسمياً): ${title}

النص الرسمي:
${text}

اكتُب الآن الشرح الوحيد لهذه المادة بالدارجة السودانية البَيْضاء حسب الشروط في رسالة النظام.
`.trim();

  const apiKey = getGroqApiKey();
  if (!apiKey) {
    throw new Error(
      'ضع GROQ_API_KEY في .env أو في المتغيرات ثم أعد التشغيل.'
    );
  }

  const res = await fetch(getChatCompletionsUrl(), {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${apiKey}`,
    },
    body: JSON.stringify({
      model: getGroqModel(),
      messages: [
        { role: 'system', content: SYSTEM_PROMPT },
        { role: 'user', content: userMsg },
      ],
      temperature: 0.55,
      max_tokens: 400,
    }),
  });

  const data = await res.json().catch(() => ({}));
  if (!res.ok) {
    const msg = data.error?.message ?? JSON.stringify(data);
    throw new Error(msg || `HTTP ${res.status}`);
  }
  const out = data.choices?.[0]?.message?.content?.trim();
  if (!out) throw new Error('استجابة فارغة من Groq');
  return out;
}

async function main() {
  loadDotEnv();
  const opts = parseArgs();

  const selected = opts.law === 'all'
    ? Object.keys(LAW_FILES)
    : [opts.law];
  const invalid = selected.filter((k) => !LAW_FILES[k]);
  if (invalid.length) {
    console.error('قيم غير معروفة لـ --law:', invalid.join(', '));
    process.exit(1);
  }

  if (!opts.dryRun && !getGroqApiKey()) {
    console.error(
      'مفتاح Groq غير موجود. أنشئ .env وأضف GROQ_API_KEY أو صدّر المتغير في الطرفية.'
    );
    process.exit(1);
  }

  for (const lawKey of selected) {
    const fileName = LAW_FILES[lawKey];
    const filePath = path.join(LAWS_DIR, fileName);
    const doc = JSON.parse(fs.readFileSync(filePath, 'utf8'));
    const lawNameAr = doc.lawNameAr ?? lawKey;

    let processedThisFile = 0;
    const articles = doc.articles || [];

    for (let idx = opts.startIndex; idx < articles.length; idx++) {
      if (processedThisFile >= opts.limit) break;
      const art = articles[idx];
      const hasExisting =
        typeof art.dialectExplanation === 'string' &&
        art.dialectExplanation.trim().length > 0;

      if (hasExisting && !opts.force) {
        console.log(`[skip] ${lawKey} #${art.articleNumber} — فيها شرح مسبق`);
        continue;
      }

      const label = `${lawKey} مادة ${art.articleNumber} (${idx + 1}/${articles.length})`;
      console.log(`[generate] ${label}`);

      if (opts.dryRun) {
        processedThisFile++;
        continue;
      }

      let lastErr = null;
      let explanation = '';
      for (let attempt = 1; attempt <= 3; attempt++) {
        try {
          explanation = await groqExplainDialect({
            lawNameAr,
            articleNumber: art.articleNumber,
            title: art.title ?? '',
            officialText: art.officialText ?? '',
          });
          lastErr = null;
          break;
        } catch (e) {
          lastErr = e;
          console.warn(`[محاولة ${attempt}/3] ${e.message}`);
          await sleep(800 * attempt);
        }
      }
      if (lastErr && !explanation) {
        console.error(`[خطأ حاسم] ${label}: ${lastErr.message}`);
        process.exitCode = 1;
        continue;
      }

      art.dialectExplanation = explanation;
      processedThisFile++;

      fs.writeFileSync(
        filePath,
        `${JSON.stringify(doc, null, 2)}\n`,
        'utf8'
      );
      console.log(`[saved] ${label}`);

      if (opts.delayMs > 0) await sleep(opts.delayMs);
    }
  }

  console.log(JSON.stringify({ done: true, selected }, null, 2));
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
