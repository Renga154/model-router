#!/usr/bin/env node
// Consult a third-party model (Kimi / Qwen / DeepSeek, etc.) via OpenRouter. Zero dependencies (Node 18+).
//
// Usage:
//   echo "question or code" | node consult.mjs --model moonshotai/kimi-k2.7-code
//   node consult.mjs --model qwen/qwen3-coder-next "What are the weaknesses of this design?"
//   node consult.mjs --models kimi          # search available model IDs (no API key needed)
//
// BYOK: set OPENROUTER_API_KEY in your environment. Without it, the script performs a
// dry-run (prints the request that would be sent) and exits successfully.

const API_BASE = "https://openrouter.ai/api/v1";
const DEFAULT_MODEL = process.env.MODEL_ROUTER_CONSULT_MODEL || "moonshotai/kimi-k2.7-code";
const DEFAULT_SYSTEM =
  "You are a senior software engineer giving a concise second opinion. " +
  "Answer in the same language as the question. Be direct about risks and disagreements.";

function parseArgs(argv) {
  const args = { rest: [] };
  for (let i = 0; i < argv.length; i++) {
    const a = argv[i];
    if (a === "--model") args.model = argv[++i];
    else if (a === "--models") args.modelsFilter = argv[++i] ?? "";
    else if (a === "--system") args.system = argv[++i];
    else if (a === "--max-tokens") args.maxTokens = Number(argv[++i]);
    else if (a === "--dry-run") args.dryRun = true;
    else if (a === "--help" || a === "-h") args.help = true;
    else args.rest.push(a);
  }
  return args;
}

async function readStdin() {
  if (process.stdin.isTTY) return "";
  let data = "";
  for await (const chunk of process.stdin) data += chunk;
  return data.trim();
}

async function listModels(filter) {
  const res = await fetch(`${API_BASE}/models`);
  if (!res.ok) throw new Error(`OpenRouter /models failed: ${res.status}`);
  const { data } = await res.json();
  const q = filter.toLowerCase();
  const hits = data
    .filter((m) => m.id.toLowerCase().includes(q) || (m.name || "").toLowerCase().includes(q))
    .sort((a, b) => (b.created || 0) - (a.created || 0));
  if (hits.length === 0) {
    console.log(`no models matching "${filter}"`);
    return;
  }
  for (const m of hits.slice(0, 20)) {
    console.log(`${m.id}\t(ctx ${m.context_length ?? "?"})`);
  }
}

async function main() {
  const args = parseArgs(process.argv.slice(2));
  if (args.help) {
    console.log(
      "usage: consult.mjs [--model <id>] [--system <text>] [--max-tokens <n>] [--dry-run] [prompt...]\n" +
        "       consult.mjs --models <keyword>   # search available model IDs (no key needed)\n" +
        "Prompt comes from arguments or stdin. Without OPENROUTER_API_KEY the script dry-runs.",
    );
    return;
  }
  if (args.modelsFilter !== undefined) {
    await listModels(args.modelsFilter);
    return;
  }

  const prompt = [args.rest.join(" "), await readStdin()].filter(Boolean).join("\n\n");
  if (!prompt) {
    console.error("error: no prompt (pass as arguments or stdin). --help for usage.");
    process.exit(1);
  }

  const model = args.model || DEFAULT_MODEL;
  const body = {
    model,
    max_tokens: args.maxTokens || 4096,
    messages: [
      { role: "system", content: args.system || DEFAULT_SYSTEM },
      { role: "user", content: prompt },
    ],
  };

  const apiKey = process.env.OPENROUTER_API_KEY;
  if (!apiKey || args.dryRun) {
    console.log("--- dry-run (OPENROUTER_API_KEY not set, or --dry-run given) ---");
    console.log(`POST ${API_BASE}/chat/completions`);
    console.log(JSON.stringify(body, null, 2));
    console.log("--- To send for real, bring your own key: export OPENROUTER_API_KEY=sk-or-... ---");
    return;
  }

  const res = await fetch(`${API_BASE}/chat/completions`, {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
      "X-Title": "model-router-consult",
    },
    body: JSON.stringify(body),
  });
  if (!res.ok) {
    const text = await res.text();
    console.error(`error: OpenRouter ${res.status}: ${text.slice(0, 500)}`);
    process.exit(1);
  }
  const json = await res.json();
  const msg = json.choices?.[0]?.message ?? {};
  // Reasoning models may exhaust max_tokens before emitting content (the partial output lands in `reasoning`).
  const content =
    msg.content ||
    (msg.reasoning
      ? `[note: max_tokens was reached before final content was produced. Increase --max-tokens. Partial reasoning follows]\n${msg.reasoning}`
      : null);
  if (!content) {
    console.error(`error: empty response: ${JSON.stringify(json).slice(0, 500)}`);
    process.exit(1);
  }
  console.log(content);
  if (json.usage) {
    console.error(
      `[${json.model || model}] prompt=${json.usage.prompt_tokens} completion=${json.usage.completion_tokens} tokens`,
    );
  }
}

main().catch((e) => {
  console.error(`error: ${e.message}`);
  process.exit(1);
});
