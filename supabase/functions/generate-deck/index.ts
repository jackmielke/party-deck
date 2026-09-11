// Party Deck: turn one sentence into a deck of guessable cards.
//
// The app sends { "prompt": "our friend group's inside jokes", "count": 30 }
// and gets back { "title", "emoji", "cards": [...] }. This is the whole reason
// the app talks to a network at all, so it is deliberately small: no auth
// beyond the publishable key, a per-IP rate limit, and a hard cap on prompt
// length so a pasted novel cannot run up the bill.
//
// Lives on Jack's shared Supabase project alongside the Vibe Check functions;
// the name is unique there. Uses the same OpenRouter secret.

const OPENROUTER_KEY = Deno.env.get("OPENROUTER_API_KEY") ?? "";
const PUBLIC_API_KEY = Deno.env.get("VIBE_PUBLIC_API_KEY") ?? "";
const MODEL = Deno.env.get("DECK_MODEL") ?? "google/gemini-2.5-flash";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

// Crude but adequate in-memory limiter: 20 decks per IP per hour per instance.
const hits = new Map<string, number[]>();
function limited(ip: string): boolean {
  const now = Date.now();
  const recent = (hits.get(ip) ?? []).filter((t) => now - t < 3_600_000);
  if (recent.length >= 20) return true;
  recent.push(now);
  hits.set(ip, recent);
  return false;
}

const SYSTEM = `You write decks for a party guessing game like charades. Given a theme, produce
cards a group of friends will recognise and be able to act out, describe, or hum. Keep each card
short (1-4 words). Vary difficulty. No duplicates, no near-duplicates, no numbered lists, no
explanations. Avoid anything sexual, hateful, or about illegal drugs; if the theme asks for that,
produce a clean deck on the nearest safe reading of the theme instead.

Reply with ONLY a JSON object: {"title": "<short deck title>", "emoji": "<one emoji>", "cards": ["..."]}`;

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response(null, { headers: corsHeaders });
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { ...corsHeaders, "Content-Type": "application/json" } });

  if (!PUBLIC_API_KEY || req.headers.get("apikey") !== PUBLIC_API_KEY) return json({ error: "unauthorized" }, 401);
  if (!OPENROUTER_KEY) return json({ error: "service_unavailable" }, 503);

  const ip = req.headers.get("x-forwarded-for")?.split(",")[0]?.trim() ?? "unknown";
  if (limited(ip)) return json({ error: "rate_limited" }, 429);

  try {
    const { prompt, count } = await req.json();
    if (typeof prompt !== "string" || prompt.trim().length < 3 || prompt.length > 300) {
      return json({ error: "invalid_prompt" }, 400);
    }
    const n = Math.min(60, Math.max(10, Number(count) || 30));

    const res = await fetch("https://openrouter.ai/api/v1/chat/completions", {
      method: "POST",
      headers: {
        Authorization: `Bearer ${OPENROUTER_KEY}`,
        "Content-Type": "application/json",
        "HTTP-Referer": "https://jackmielke.com",
        "X-Title": "Party Deck",
      },
      signal: AbortSignal.timeout(30_000),
      body: JSON.stringify({
        model: MODEL,
        temperature: 0.9,
        max_tokens: 900,
        messages: [
          { role: "system", content: SYSTEM },
          { role: "user", content: `Theme: ${prompt.trim()}\nNumber of cards: ${n}` },
        ],
      }),
    });
    if (!res.ok) return json({ error: `openrouter ${res.status}` }, 502);

    const content: string = (await res.json())?.choices?.[0]?.message?.content ?? "";
    const match = content.match(/\{[\s\S]*\}/);
    if (!match) return json({ error: "bad_model_output" }, 502);
    const parsed = JSON.parse(match[0]);

    const cards = Array.isArray(parsed.cards)
      ? [...new Set(parsed.cards.map((c: unknown) => String(c).trim()).filter((c: string) => c && c.length <= 40))]
      : [];
    if (cards.length < 5) return json({ error: "too_few_cards" }, 502);

    return json({
      title: String(parsed.title ?? prompt).slice(0, 40),
      emoji: Array.from(String(parsed.emoji ?? "🎉")).slice(0, 2).join(""),  // scalars, not UTF-16 units - flags are two
      cards: cards.slice(0, n),
    });
  } catch (error) {
    console.error("generate-deck failed", error);
    return json({ error: "generation_failed" }, 500);
  }
});
