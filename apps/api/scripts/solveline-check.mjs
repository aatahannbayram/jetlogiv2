#!/usr/bin/env node
// Solveline canli ayar kontrolu. Bagimlilik yok, Node 18+.
//
// 1) Ortam degiskenlerini kontrol eder (degerleri ekrana basmaz).
// 2) Token'i arama BASLATMADAN dogrular (sahte kayit sorgusu).
// 3) TEST_GSM verilirse o numaraya tek bir 994 OTP sesli aramasi yapar.
//
// Kullanim (API'nin calistigi ortamda, ayni env ile):
//   node solveline-check.mjs                    # sadece kontrol, arama yok
//   node solveline-check.mjs /yol/.env          # env dosyasindan okur
//   TEST_GSM=905XXXXXXXXX node solveline-check.mjs   # + kendi numarana 994 testi
import { readFileSync } from 'node:fs';

const envFile = process.argv[2];
if (envFile) {
  for (const line of readFileSync(envFile, 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\s*(?:export\s+)?([A-Z0-9_]+)\s*=\s*(.*)$/);
    if (!m || process.env[m[1]] !== undefined) continue;
    let v = m[2].trim();
    const q = v.match(/^(['"])(.*)\1/);
    v = q ? q[2] : v.replace(/\s+#.*$/, '').trim();
    process.env[m[1]] = v;
  }
}

const E = process.env;
const EXPECT = {
  SOLVELINE_CALLER_ID: '902129458966',
  SOLVELINE_FIRMA_ID: '1',
  SOLVELINE_IVR_OTP_DEST: '994',
  SOLVELINE_IVR_APPOINTMENT_DEST: '993',
  SMS_PROVIDER: 'solveline',
  MASKED_CALL_PROVIDER: 'solveline',
};
const SECRETS = ['SOLVELINE_CALL_TOKEN', 'SOLVELINE_INBOUND_TOKEN', 'SOLVELINE_WEBHOOK_SECRET', 'SOLVELINE_SMS_USER', 'SOLVELINE_SMS_PASSWORD'];

let bad = 0;
const ok = (m) => console.log(`  OK    ${m}`);
const fail = (m) => { bad++; console.log(`  HATA  ${m}`); };
const warn = (m) => console.log(`  UYARI ${m}`);

console.log('1) Ortam degiskenleri');
for (const [k, want] of Object.entries(EXPECT)) {
  const v = E[k]?.trim();
  if (!v) {
    if (k === 'SOLVELINE_CALLER_ID') fail(`${k} bos (kod varsayilani ${want}, yine de acik yazin)`);
    else if (k.endsWith('_DEST') || k.endsWith('_PROVIDER')) warn(`${k} bos, varsayilan ${want} kullanilir`);
    else fail(`${k} bos, beklenen ${want}`);
  } else if (v !== want) (k.endsWith('_PROVIDER') ? warn : fail)(`${k}=${v}, beklenen ${want}`);
  else ok(`${k}=${v}`);
}
for (const k of SECRETS) {
  const raw = E[k];
  if (!raw?.trim()) { (k === 'SOLVELINE_CALL_TOKEN' ? fail : warn)(`${k} bos`); continue; }
  if (raw !== raw.trim()) fail(`${k} basinda/sonunda bosluk var`);
  else ok(`${k} dolu (${raw.length} karakter)`);
}
const token = E.SOLVELINE_CALL_TOKEN?.trim();
if (token && token.length !== 32) warn(`SOLVELINE_CALL_TOKEN 32 karakter bekleniyordu, ${token.length}`);
if (!E.SOLVELINE_CALL_WEBHOOK_URL?.trim()) warn('SOLVELINE_CALL_WEBHOOK_URL bos: arama biter ama sonuc webhook ile gelmez');

const base = (E.SOLVELINE_CALL_BASE_URL?.trim() || 'https://capi.ncvav.com').replace(/\/$/, '');
const day = new Intl.DateTimeFormat('en-CA', { timeZone: 'Europe/Istanbul' }).format(new Date());

async function post(path, tok, body) {
  const res = await fetch(`${base}${path}`, {
    method: 'POST',
    headers: { token: tok, 'Content-Type': 'application/json' },
    body: JSON.stringify(body),
    signal: AbortSignal.timeout(20000),
  });
  return { status: res.status, text: (await res.text()).slice(0, 400) };
}

console.log(`\n2) Token dogrulama (${base}, arama yok)`);
if (token) {
  try {
    const probe = { startdate: day, enddate: day, uniqueid: '0000000000.0', recordingfile: '' };
    const real = await post('/reports/getrecording', token, probe);
    const fake = await post('/reports/getrecording', 'yanlis-token-kontrol', probe);
    console.log(`  gelen token : HTTP ${real.status} ${real.text}`);
    console.log(`  yanlis token: HTTP ${fake.status} ${fake.text}`);
    if (/auth/i.test(real.text) || real.status === 401 || real.status === 403) fail('Token reddedildi (veya sunucu IP adresi Solveline allowlist\'inde degil)');
    else if (real.text === fake.text) fail('Gelen token yanlis tokenla ayni yaniti aldi');
    else ok('Token Solveline tarafindan kabul edildi');
  } catch (e) {
    fail(`Solveline'a ulasilamadi: ${e.message} (cikis IP allowlist / DNS / firewall)`);
  }
}

const gsm = E.TEST_GSM?.replace(/\D/g, '');
console.log('\n3) 994 OTP sesli arama testi');
if (!gsm) {
  console.log('  atlandi (TEST_GSM verilmedi)');
} else if (!/^905\d{9}$/.test(gsm)) {
  fail('TEST_GSM 905XXXXXXXXX formatinda olmali');
} else if (!token || bad) {
  fail('Yukaridaki hatalar duzelmeden arama yapilmaz');
} else {
  const firma = E.SOLVELINE_FIRMA_ID.trim();
  const body = {
    application: 'DYNAMIC',
    destination: E.SOLVELINE_IVR_OTP_DEST?.trim() || '994',
    callerid: E.SOLVELINE_CALLER_ID.trim(),
    responseurl: '',
    variable: `${firma}@tr@123456`,
    vmdetect: '0',
    caller: { 1: gsm },
  };
  try {
    const r = await post('/call/call', token, body);
    console.log(`  HTTP ${r.status} ${r.text}`);
    let info;
    try { const j = JSON.parse(r.text); info = (j.callinfo ?? j.callInfo)?.[0] ?? j.callinfo; } catch {}
    if (info?.status === '1' || info?.status === 1) ok(`Arama kuyruga alindi (uniqueid ${info.uniqueid}). Telefon caliyor olmali; arayan ${body.callerid}, kod 1-2-3-4-5-6`);
    else fail('Arama kuyruga alinmadi, yukaridaki yaniti Dijigoo ekibine iletin');
  } catch (e) {
    fail(`Arama istegi basarisiz: ${e.message}`);
  }
}

console.log(`\nSONUC: ${bad ? `${bad} hata var` : 'her sey yolunda'}`);
process.exit(bad ? 1 : 0);
