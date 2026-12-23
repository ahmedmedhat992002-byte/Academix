// Academix chatbot proxy: Gemini Flash-Lite via Supabase Edge Function.
// The Gemini key lives ONLY in the GEMINI_API_KEY secret on Supabase.
// Never put the key in the app, the repo, or the landing page.

const MODEL = "gemini-3.5-flash-lite";
const MAX_MESSAGE_CHARS = 1000;
const MAX_TOOL_INPUT_CHARS = 2500;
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

const ALLOWED_TOOLS = new Set([
  "success_indicator",
  "final_calculator",
  "lecture_quiz",
  "stumbling_rescue",
  "prerequisites",
  "project_breaker",
  "study_style",
  "academic_petition",
]);

function toolSystemPrompt(tool: string, context: string): string {
  const baseRules = [
    "أنت محرك التحليل الأكاديمي الذكي في تطبيق Academix.",
    "التزم بهوية Academix فقط ولا تذكر أي اسم جامعة أو جهة أخرى.",
    "استخدم فقط البيانات الحقيقية الموجودة في السياق ومدخلات الطالب. لا تخترع أبداً درجات أو مواعيد امتحانات أو مقررات غير موجودة.",
    "إذا كانت هناك بيانات ناقصة، اذكر بوضوح ما هو ناقص دون تخمين.",
    "أجب بصيغة JSON صالحة فقط بدون أي نص إضافي أو علامات Markdown.",
  ];

  const schemas: Record<string, string> = {
    success_indicator:
      'أرجع JSON بالشكل: {"summary":"ملخص تحليلي موجز للمادة المختارة وفرص النجاح بناءً على المعدل والعبء والمتطلبات وقرب الامتحان","tips":["نصيحة عملية 1","نصيحة عملية 2","نصيحة عملية 3"]}',
    final_calculator:
      'أرجع JSON بالشكل: {"advice":"نصيحة مركزة وعملية باللغة العربية حول كيفية تحقيق الدرجة المطلوبة في امتحان الفاينال بناءً على مدخلات الطالب وموعد الامتحان إن وجد"}',
    lecture_quiz:
      'أنشئ 10 أسئلة اختيار من متعدد (MCQ) جديدة ومختلفة عن أي جولة سابقة حسب المقرر والموضوع والمستوى ورقم الجولة (runSeed). أرجع JSON بالشكل: {"questions":[{"question":"نص السؤال","options":["خيار 1","خيار 2","خيار 3","خيار 4"],"correctIndex":0,"explanation":"شرح واضح لسبب صحة الإجابة"}]}',
    stumbling_rescue:
      'حلل وضع الطالب الفعلي ومستوى الخطر وقدم خطة إنقاذ عملية مرتبطة بمواده وموعد امتحانه ومدخلاته. أرجع JSON بالشكل: {"summary":"تشخيص الحالة ومستوى الخطر","steps":[{"day":"الفترة الزمنية","title":"عنوان الخطوة","desc":"تفاصيل تنفيذية مرتبطة بالمادة"}]}',
    prerequisites:
      'حلل سلسلة المتطلبات السابقة للمقرر المستهدف مقارنة بمواد الطالب المجتازة والمسجلة حالياً وأي تقديرات منخفضة. أرجع JSON بالشكل: {"verdict":"خلاصة الجاهزية للمقرر","remediation":["خطوة علاجية أو تحضيرية 1","خطوة 2"]}',
    project_breaker:
      'قسّم المشروع إلى مراحل عملية مؤرخة بين اليوم والموعد النهائي المحدد وبما يناسب نوع المشروع وحجم الفريق. أرجع JSON بالشكل: {"milestones":[{"dateLabel":"الفترة بالتاريخ","title":"عنوان المهمة","desc":"تفاصيل المهمة وتوزيع الفريق إن وجد","hours":3}]}',
    study_style:
      'شخّص أسلوب المذاكرة الأنسب بناءً على إجابات الطالب الثلاث وطبيعة المقرر وقرب الامتحان وعبء الفصل. أرجع JSON بالشكل: {"methodTitle":"اسم الأسلوب العلمي","methodDesc":"لماذا يناسب هذا الوضع تحديداً","steps":["خطوة عملية 1","خطوة 2","خطوة 3"]}',
    academic_petition:
      'صُغ مسودة التماس أكاديمي رسمية ومهذبة باللغة العربية بناءً على نوع الالتماس والمقرر والتاريخ والسبب. لا تضع أي بيانات شخصية لم تُذكر، واستخدم [اسم الطالب] و[الرقم الأكاديمي] كعناصر نائبة عند الحاجة. أرجع JSON بالشكل: {"draft":"نص الالتماس الكامل القابل للتعديل"}',
  };

  return [
    ...baseRules,
    schemas[tool] ?? "",
    context ? `\nسياق الطالب الحقيقي:\n${context}` : "\nلا يوجد سياق طالب متاح.",
  ].join("\n");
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

  const mode = payload.mode === "tool" ? "tool" : "chat";
  const context = cleanText(payload.context, MAX_CONTEXT_CHARS);

  let systemInstruction = "";
  const contents: { role: string; parts: { text: string }[] }[] = [];
  let temperature = 0.7;
  let maxOutputTokens = 800;

  if (mode === "tool") {
    const tool = cleanText(payload.tool, 64);
    if (!ALLOWED_TOOLS.has(tool)) {
      return json({ error: "invalid_tool" }, 400);
    }
    const rawInput =
      payload.input && typeof payload.input === "object"
        ? JSON.stringify(payload.input)
        : typeof payload.input === "string"
        ? payload.input
        : "";
    const cleanedInput = cleanText(rawInput, MAX_TOOL_INPUT_CHARS);
    if (!cleanedInput) return json({ error: "empty_input" }, 400);

    systemInstruction = toolSystemPrompt(tool, context);
    contents.push({
      role: "user",
      parts: [{ text: `مدخلات الأداة (${tool}):\n${cleanedInput}` }],
    });
    if (tool === "lecture_quiz") {
      temperature = 0.9;
      maxOutputTokens = 2048;
    } else {
      temperature = 0.6;
      maxOutputTokens = 1200;
    }
  } else {
    const message = cleanText(payload.message, MAX_MESSAGE_CHARS);
    if (!message) return json({ error: "empty_message" }, 400);

    const historyRaw = Array.isArray(payload.history) ? payload.history : [];
    for (const item of historyRaw.slice(-MAX_HISTORY_MESSAGES)) {
      if (!item || typeof item !== "object") continue;
      const role = (item as Record<string, unknown>).role === "model" ? "model" : "user";
      const text = cleanText((item as Record<string, unknown>).text, MAX_HISTORY_CHARS);
      if (text) contents.push({ role, parts: [{ text }] });
    }
    // Gemini requires the last turn to be from the user.
    while (contents.length && contents[contents.length - 1].role === "model") contents.pop();
    contents.push({ role: "user", parts: [{ text: message }] });

    systemInstruction = [
      "أنت مساعد Academix الذكي داخل تطبيق أكاديمي للطلاب.",
      "رد على أي سؤال يسأله الطالب، مهما كان موضوعه، بلغة الطالب نفسها: مصري لو كتب مصري، فصحى لو كتب فصحى، وإنجليزي لو كتب إنجليزي.",
      "كن ودوداً ومختصراً وعملياً، ولا تكرر قوالب جاهزة.",
      "بيانات الطالب الحقيقية موجودة في السياق التالي؛ استخدمها بدقة عند السؤال عن مواده أو ساعاته أو امتحاناته أو حالة تسجيله، ولا تخترع أبداً مواعيد أو أرقاماً أو أسماء غير موجودة في السياق.",
      "لو معلومة أكاديمية مش موجودة في السياق، قول بصراحة إنك مش متأكد واقترح يراجع الإدارة أو المرشد.",
      "اللائحة: التخرج 130 ساعة معتمدة، أول 4 فصول مشتركة 67 ساعة، التخصص الفرعي من الفصل الخامس، مشروع التخرج بعد إتمام 85 ساعة.",
      "لا تذكر أي اسم جامعة؛ الهوية هي Academix فقط.",
      context ? `\nسياق الطالب:\n${context}` : "\nلا يوجد سياق طالب متاح في هذه الرسالة.",
    ].join("\n");
  }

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
            temperature,
            maxOutputTokens,
            ...(mode === "tool" ? { responseMimeType: "application/json" } : {}),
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
    return json({ reply, model: MODEL, mode });
  } catch {
    return json({ error: "network_error" }, 502);
  }
});
