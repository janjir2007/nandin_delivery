// Mongolia MO SMS phone verification — https://api.verify.mn (food/back-ийн verifyMn-тэй ижил урсгал)
const crypto = require('crypto');
const { ApiError } = require('./errors');

const VERIFY_MN_BASE = 'https://api.verify.mn';
const pendingSessions = new Map();

function isMock() {
  const mode = (process.env.VERIFY_MN_MODE || '').trim().toLowerCase();
  if (mode === 'live') return false;
  if (mode === 'mock') return true;
  return !(process.env.VERIFY_MN_API_KEY || '').trim();
}

function apiKey() {
  const key = (process.env.VERIFY_MN_API_KEY || '').trim();
  if (!key) {
    throw new ApiError(503, 'Утас баталгаажуулах үйлчилгээ тохируулагдаагүй байна (VERIFY_MN_API_KEY).');
  }
  return key;
}

function sixDigitCode() {
  return String(crypto.randomInt(100000, 1000000));
}

async function readJson(res) {
  const text = await res.text();
  if (!text) return {};
  try {
    return JSON.parse(text);
  } catch {
    return { message: text };
  }
}

async function createVerifyMnSession(phone) {
  if (isMock()) {
    const sessionId = `mock-${crypto.randomUUID()}`;
    const text = sixDigitCode();
    return {
      sessionId,
      phone,
      shortcode: '144773',
      text,
      smsUri: `sms:144773?body=${encodeURIComponent(text)}`,
      displayInstruction: null,
      expiresAt: new Date(Date.now() + 5 * 60 * 1000).toISOString(),
      mock: true,
    };
  }

  const normalized = phone;
  const key = apiKey();
  let lastError = null;

  for (let attempt = 0; attempt < 5; attempt += 1) {
    const text = sixDigitCode();
    let res;
    try {
      res = await fetch(`${VERIFY_MN_BASE}/sessions`, {
        method: 'POST',
        headers: { 'Content-Type': 'application/json', Authorization: `Bearer ${key}` },
        body: JSON.stringify({
          phone: normalized,
          text,
          // verify.mn: responseSms — зөвхөн ASCII (англи үсэг, тоо, тэмдэгт)
          responseSms: 'NandinMeat: Verification received. Thank you.',
        }),
      });
    } catch (cause) {
      console.error('verify.mn fetch алдаа:', cause);
      throw new ApiError(503, 'Verify.mn-тэй холбогдож чадсангүй. Интернэт эсвэл API түлхүүрээ шалгана уу.');
    }
    const body = await readJson(res);

    if (res.ok) {
      if (!body.sessionId) {
        throw new ApiError(503, 'Verify.mn-ээс буруу хариу ирлээ (sessionId байхгүй).');
      }
      return {
        sessionId: body.sessionId,
        phone: body.phone || normalized,
        shortcode: body.shortcode || '144773',
        text: body.text || text,
        smsUri: body.smsUri || `sms:144773?body=${encodeURIComponent(body.text || text)}`,
        displayInstruction: body.displayInstruction,
        expiresAt: body.expiresAt,
      };
    }
    if (res.status === 409) {
      lastError = new ApiError(409, body.message || 'Идэвхтэй SESSION байна, шинэ код үүсгэж байна');
      continue;
    }
    if (res.status === 401) {
      throw new ApiError(503, 'VERIFY_MN_API_KEY буруу эсвэл хүчингүй байна.');
    }
    const msg = body.message || 'Verify.mn session үүсгэж чадсангүй';
    throw new ApiError(res.status >= 400 && res.status < 500 ? res.status : 503, msg);
  }
  throw lastError || new ApiError(409, 'Идэвхтэй SESSION байна. Хэсэг хүлээгээд дахин оролдоно уу');
}

async function getVerifyMnSession(sessionId) {
  if (isMock() && String(sessionId).startsWith('mock-')) {
    if (!pendingSessions.has(sessionId)) throw new ApiError(404, 'SESSION олдсонгүй');
    return { sessionStatus: 'VERIFIED', verifiedAt: new Date().toISOString() };
  }

  let res;
  try {
    res = await fetch(`${VERIFY_MN_BASE}/sessions/${encodeURIComponent(sessionId)}`);
  } catch (cause) {
    console.error('verify.mn fetch алдаа:', cause);
    throw new ApiError(503, 'Verify.mn-тэй холбогдож чадсангүй.');
  }
  const body = await readJson(res);
  if (res.status === 404) throw new ApiError(404, 'SESSION олдсонгүй');
  if (!res.ok) {
    throw new ApiError(res.status >= 400 ? res.status : 500, body.message || 'verify.mn статус авахад алдаа гарлаа');
  }
  return body;
}

function rememberVerifySession(sessionId, meta) {
  pendingSessions.set(sessionId, { ...meta, consumed: false, createdAt: Date.now() });
}

function getRememberedSession(sessionId) {
  return pendingSessions.get(sessionId) || null;
}

function consumeVerifySession(sessionId) {
  const session = pendingSessions.get(sessionId);
  if (!session) return null;
  session.consumed = true;
  pendingSessions.set(sessionId, session);
  return session;
}

function pruneVerifySessions() {
  const now = Date.now();
  for (const [id, session] of pendingSessions) {
    if (now - session.createdAt > 15 * 60 * 1000) pendingSessions.delete(id);
  }
}

module.exports = {
  isMock,
  createVerifyMnSession,
  getVerifyMnSession,
  rememberVerifySession,
  getRememberedSession,
  consumeVerifySession,
  pruneVerifySessions,
};