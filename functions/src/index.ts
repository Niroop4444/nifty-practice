import { onCall, HttpsError } from "firebase-functions/v2/https";
import { defineSecret } from "firebase-functions/params";
import { initializeApp } from "firebase-admin/app";
import { getFirestore, FieldValue } from "firebase-admin/firestore";
import Anthropic from "@anthropic-ai/sdk";
import { z } from "zod";
import { systemPrompt, buildUserMessage } from "./prompt";

initializeApp();

const anthropicApiKey = defineSecret("ANTHROPIC_API_KEY");
const MODEL = "claude-sonnet-5-6";
const DAILY_LIMIT_PER_USER = 10;

const tradeSchema = z.object({
  side: z.enum(["buy", "sell"]),
  lots: z.number().int().min(1).max(100),
  entryPrice: z.number().finite(),
  exitPrice: z.number().finite(),
  exitReason: z.enum(["stop", "target", "manual", "sessionEnd"]),
  reason: z.string().min(1).max(120),
  pnlPoints: z.number().finite(),
  leg: z.enum(["callBuy", "callSell", "putBuy", "putSell"]).optional(),
});

const daySchema = z.object({
  date: z.string().regex(/^\d{4}-\d{2}-\d{2}$/),
  completed: z.boolean(),
  // Defaults to nifty so requests from builds that predate the market field still work.
  market: z.enum(["nifty", "bitcoin"]).default("nifty"),
  trades: z.array(tradeSchema).max(50),
});

/** Counts requests per user per UTC day. Throws once the limit is reached. */
async function enforceDailyLimit(uid: string): Promise<void> {
  const day = new Date().toISOString().slice(0, 10);
  const ref = getFirestore().collection("analysisUsage").doc(`${uid}_${day}`);
  await getFirestore().runTransaction(async (tx) => {
    const snap = await tx.get(ref);
    const count = snap.exists ? (snap.get("count") as number) : 0;
    if (count >= DAILY_LIMIT_PER_USER) {
      throw new HttpsError(
        "resource-exhausted",
        "You have reached today's analysis limit. Try again tomorrow.",
      );
    }
    tx.set(
      ref,
      { count: count + 1, updatedAt: FieldValue.serverTimestamp() },
      { merge: true },
    );
  });
}

export const analyzePractice = onCall(
  {
    region: "asia-south1",
    secrets: [anthropicApiKey],
    enforceAppCheck: true,
    maxInstances: 5,
    timeoutSeconds: 60,
    memory: "256MiB",
  },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Sign in before asking for analysis.");
    }

    const parsed = daySchema.safeParse(request.data);
    if (!parsed.success) {
      throw new HttpsError("invalid-argument", "The practice day data is not valid.");
    }

    await enforceDailyLimit(request.auth.uid);

    const client = new Anthropic({ apiKey: anthropicApiKey.value() });
    const message = await client.messages.create({
      model: MODEL,
      max_tokens: 800,
      system: systemPrompt(parsed.data.market),
      messages: [{ role: "user", content: buildUserMessage(parsed.data) }],
    });

    const analysis = message.content
      .flatMap((block) => (block.type === "text" ? [block.text] : []))
      .join("\n")
      .trim();

    if (analysis.length === 0) {
      throw new HttpsError("internal", "No analysis was returned. Try again.");
    }
    return { analysis };
  },
);
