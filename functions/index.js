const { onRequest } = require("firebase-functions/v2/https");
const { defineSecret } = require("firebase-functions/params");
const admin = require("firebase-admin");

admin.initializeApp();
const geminiApiKey = defineSecret("GEMINI_API_KEY");

// Simple per-instance sliding window rate limiter (20 requests / minute / uid)
const rateBucket = new Map();
function isRateLimited(uid) {
  const now = Date.now();
  const windowMs = 60 * 1000;
  const recent = (rateBucket.get(uid) || []).filter((t) => now - t < windowMs);
  if (recent.length >= 20) return true;
  recent.push(now);
  rateBucket.set(uid, recent);
  return false;
}

/**
 * Secure MindMesh Gemini AI Proxy Endpoint.
 * - Verifies Firebase Auth ID token
 * - Enforces per-user rate limiting
 * - Keeps GEMINI_API_KEY strictly on the server via Firebase Secret Manager
 * - Supports all 7 MindMesh AI Studio modes (general, generate, improve, project, challenge, copilot, builder)
 */
exports.mindmeshAi = onRequest(
  {
    cors: true,
    secrets: [geminiApiKey],
    timeoutSeconds: 60,
    maxInstances: 10,
  },
  async (req, res) => {
    if (req.method !== "POST") {
      return res.status(405).json({ error: "Method Not Allowed. Use POST." });
    }

    const authHeader = req.headers.authorization || "";
    if (!authHeader.startsWith("Bearer ")) {
      return res.status(401).json({ error: "Missing Firebase ID token." });
    }

    let decoded;
    try {
      decoded = await admin.auth().verifyIdToken(authHeader.slice(7));
    } catch (err) {
      return res.status(401).json({ error: "Invalid or expired Firebase ID token." });
    }

    if (isRateLimited(decoded.uid)) {
      return res.status(429).json({ error: "Rate limit exceeded. Please wait a minute and retry." });
    }

    const { prompt, mode = "general", systemInstruction = "", history = [] } = req.body || {};
    if (typeof prompt !== "string" || prompt.trim().length === 0 || prompt.length > 4000) {
      return res.status(400).json({ error: "Prompt must be between 1 and 4000 characters." });
    }

    const contents = [];
    if (Array.isArray(history)) {
      for (const turn of history.slice(-14)) {
        const role = turn.role === "model" ? "model" : "user";
        const text = typeof turn.text === "string" ? turn.text.trim() : "";
        if (!text) continue;
        if (contents.length > 0 && contents[contents.length - 1].role === role) continue;
        contents.push({ role, parts: [{ text }] });
      }
    }
    if (contents.length > 0 && contents[contents.length - 1].role === "user") {
      contents.push({ role: "model", parts: [{ text: "Understood. Let us continue." }] });
    }
    contents.push({ role: "user", parts: [{ text: prompt.trim() }] });

    const apiKey = geminiApiKey.value();
    const model = "gemini-2.5-flash";
    const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${model}:generateContent?key=${encodeURIComponent(apiKey)}`;

    try {
      const upstream = await fetch(endpoint, {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({
          system_instruction: {
            parts: [{ text: systemInstruction || `You are MindMesh AI in ${mode} mode.` }],
          },
          contents,
          generationConfig: {
            temperature: mode === "challenge" ? 0.5 : 0.75,
            maxOutputTokens: 1500,
          },
        }),
      });

      const data = await upstream.json();
      if (!upstream.ok) {
        return res.status(upstream.status).json({
          error: data?.error?.message || "Upstream Gemini API error.",
        });
      }

      const reply = data?.candidates?.[0]?.content?.parts?.[0]?.text || "";
      if (!reply) {
        return res.status(502).json({ error: "Gemini returned an empty response." });
      }

      return res.status(200).json({ text: reply, model, mode });
    } catch (err) {
      return res.status(500).json({ error: `Proxy failure: ${err.message}` });
    }
  }
);
