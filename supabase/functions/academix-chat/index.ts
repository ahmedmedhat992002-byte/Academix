// Academix chatbot proxy: Gemini Flash-Lite via Supabase Edge Function.
// The Gemini key lives ONLY in the GEMINI_API_KEY secret on Supabase.
// Never put the key in the app, the repo, or the landing page.

const MODEL = "gemini-3.5-flash-lite";
const MAX_MESSAGE_CHARS = 1000;
const MAX_HISTORY_MESSAGES = 8;
const MAX_HISTORY_CHARS = 600;
const MAX_CONTEXT_CHARS = 4000;
// Free tier is roughly 500 requests/day for the whole project, so keep
// per-user usage modest. In-memory counters are approximate (per isolate)
// and reset on cold start; they are a guardrail, not billing.
const PER_USER_PER_MINUTE = 10;
const PER_USER_PER_DAY = 80;

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, "Content-Type": "application/json" },
  });
}

type Bucket = { minuteStart: number; minuteCount: number; dayStart: number; dayCount: number };
const buckets = new Map<string, Bucket>();

function rateLimited(userId: string): boolean {
  const now = Date.now();
  const dayStart = new Date(now).setUTCHours(0, 0, 0, 0);
  let b = buckets.get(userId);
  if (!b) {
    b = { minuteStart: now, minuteCount: 0, dayStart, dayCount: 0 };
    buckets.set(userId, b);
  }
  if (now - b.minuteStart >= 60_000) {
    b.minuteStart = now;
    b.minuteCount = 0;
  }
  if (b.dayStart !== dayStart) {
    b.dayStart = dayStart;
    b.dayCount = 0;
  }
  if (b.minuteCount >= PER_USER_PER_MINUTE || b.dayCount >= PER_USER_PER_DAY) {
    return true;
  }
  b.minuteCount += 1;
  b.dayCount += 1;
  return false;
}

async function verifyUser(req: Request): Promise<string | null> {
  const auth = req.headers.get("Authorization") ?? "";
  if (!auth.startsWith("Bearer ")) return null;
  const supabaseUrl = Deno.env.get("SUPABASE_URL");
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
  if (!supabaseUrl || !anonKey) return null;
  try {
    const res = await fetch(`${supabaseUrl}/auth/v1/user`, {
      headers: { Authorization: auth, apikey: anonKey },
    });
    if (!res.ok) return null;
    const user = await res.json();
    return typeof user?.id === "string" ? user.id : null;
  } catch {
    return null;
  }
}

function cleanText(value: unknown, max: number): string {
  if (typeof value !== "string") return "";
  return value.trim().slice(0, max);
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: corsHeaders });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  const userId = await verifyUser(req);
  if (!userId) return json({ error: "unauthorized" }, 401);
  if (rateLimited(userId)) return json({ error: "rate_limited" }, 429);

  const apiKey = Deno.env.get("GEMINI_API_KEY");
  if (!apiKey) return json({ error: "gemini_not_configured" }, 503);

  let payload: Record<string, unknown>;
  try {
    payload = await req.json();
  } catch {
    return json({ error: "bad_json" }, 400);
  }

  const message = cleanText(payload.message, MAX_MESSAGE_CHARS);
  if (!message) return json({ error: "empty_message" }, 400);
  const context = cleanText(payload.context, MAX_CONTEXT_CHARS);

  const historyRaw = Array.isArray(payload.history) ? payload.history : [];
  const contents: { role: string; parts: { text: string }[] }[] = [];
  for (const item of historyRaw.slice(-MAX_HISTORY_MESSAGES)) {
    if (!item || typeof item !== "object") continue;
    const role = (item as Record<string, unknown>).role === "model" ? "model" : "user";
    const text = cleanText((item as Record<string, unknown>).text, MAX_HISTORY_CHARS);
    if (text) contents.push({ role, parts: [{ text }] });
  }
  // Gemini requires the last turn to be from the user.
  while (contents.length && contents[contents.length - 1].role === "model") contents.pop();
  contents.push({ role: "user", parts: [{ text: message }] });

  const systemInstruction = [
    "أنت مساعد Academix الذكي داخل تطبيق أكاديمي للطلاب.",
    "رد على أي سؤال يسأله الطالب، مهما كان موضوعه، بلغة الطالب نفسها: مصري لو كتب مصري، فصحى لو كتب فصحى، وإنجليزي لو كتب إنجليزي.",
    "كن ودوداً ومختصراً وعملياً، ولا تكرر قوالب جاهزة.",
    "بيانات الطالب الحقيقية موجودة في السياق التالي؛ استخدمها بدقة عند السؤال عن مواده أو ساعاته أو امتحاناته أو حالة تسجيله، ولا تخترع أبداً مواعيد أو أرقاماً أو أسماء غير موجودة في السياق.",
    "لو معلومة أكاديمية مش موجودة في السياق، قول بصراحة إنك مش متأكد واقترح يراجع الإدارة أو المرشد.",
    "اللائحة: التخرج 130 ساعة معتمدة، أول 4 فصول مشتركة 67 ساعة، التخصص الفرعي من الفصل الخامس، مشروع التخرج بعد إتمام 85 ساعة.",
    "لا تذكر أي اسم جامعة؛ الهوية هي Academix فقط.",
    context ? `\nسياق الطالب:\n${context}` : "\nلا يوجد سياق طالب متاح في هذه الرسالة.",
  ].join("\n");

  try {
    const res = await fetch(
      `https://generativelanguage.googleapis.com/v1beta/models/${MODEL}:generateContent`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "x-goog-api-key": apiKey,
        },
        body: JSON.stringify({
          systemInstruction: { parts: [{ text: systemInstruction }] },
          contents,
          generationConfig: {
            temperature: 0.7,
            maxOutputTokens: 800,
          },
        }),
      },
    );

    if (res.status === 429) return json({ error: "quota_exceeded" }, 429);
    if (!res.ok) return json({ error: "gemini_error", status: res.status }, 502);

    const data = await res.json();
    const parts = data?.candidates?.[0]?.content?.parts ?? [];
    const reply = parts
      .map((p: Record<string, unknown>) => (typeof p.text === "string" ? p.text : ""))
      .join("")
      .trim();
    if (!reply) return json({ error: "empty_reply" }, 502);
    return json({ reply, model: MODEL });
  } catch {
    return json({ error: "network_error" }, 502);
  }
});
