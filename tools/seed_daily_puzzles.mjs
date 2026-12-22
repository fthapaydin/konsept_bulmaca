#!/usr/bin/env node
/**
 * Kareli (fatalsoft.kbulmaca) — Firebase Firestore `daily_puzzles/{YYYY-MM-DD}` Yükleyici.
 *
 * Sıfır ek npm paketi gerektirir (Node 20+ yerleşik crypto + fetch kullanır).
 *
 * Kullanım:
 *   1) Firebase Console -> Proje Ayarları -> Hizmet Hesapları -> "Yeni özel anahtar oluştur"
 *      ile indirdiğiniz JSON anahtarını güvenli bir yere kaydedin (ASLA Git'e eklemeyin!).
 *   2) Çalıştırın:
 *      node tools/seed_daily_puzzles.mjs --key C:\yol\ekare-kbulmaca-adminsdk.json
 *   veya:
 *      $env:GOOGLE_APPLICATION_CREDENTIALS="C:\yol\ekare-kbulmaca-adminsdk.json"
 *      node tools/seed_daily_puzzles.mjs
 *
 *   Test için (yazmadan kontrol):
 *      node tools/seed_daily_puzzles.mjs --dry-run
 */

import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = path.dirname(fileURLToPath(import.meta.url));
const PROJECT_ID = 'ekare-kbulmaca';
const DEFAULT_DATA = path.join(__dirname, 'firebase_daily_puzzles.json');

function parseArgs(argv) {
  const args = { key: process.env.GOOGLE_APPLICATION_CREDENTIALS || '', data: DEFAULT_DATA, dryRun: false };
  for (let i = 2; i < argv.length; i++) {
    if (argv[i] === '--key' && argv[i + 1]) args.key = argv[++i];
    else if (argv[i] === '--data' && argv[i + 1]) args.data = argv[++i];
    else if (argv[i] === '--dry-run') args.dryRun = true;
  }
  return args;
}

function toFirestoreValue(val) {
  if (val === null || val === undefined) return { nullValue: null };
  if (typeof val === 'boolean') return { booleanValue: val };
  if (typeof val === 'number') {
    return Number.isInteger(val) ? { integerValue: String(val) } : { doubleValue: val };
  }
  if (typeof val === 'string') return { stringValue: val };
  if (Array.isArray(val)) {
    if (val.some(Array.isArray)) {
      throw new Error('Firestore içinde iç içe diziler kullanılamaz.');
    }
    return { arrayValue: { values: val.map(toFirestoreValue) } };
  }
  if (typeof val === 'object') {
    const fields = {};
    for (const [k, v] of Object.entries(val)) {
      fields[k] = toFirestoreValue(v);
    }
    return { mapValue: { fields } };
  }
  throw new Error(`Desteklenmeyen değer türü: ${typeof val}`);
}

function base64Url(input) {
  return Buffer.from(input)
    .toString('base64')
    .replace(/=/g, '')
    .replace(/\+/g, '-')
    .replace(/\//g, '_');
}

async function getAccessToken(sa) {
  const now = Math.floor(Date.now() / 1000);
  const header = base64Url(JSON.stringify({ alg: 'RS256', typ: 'JWT' }));
  const claim = base64Url(JSON.stringify({
    iss: sa.client_email,
    scope: 'https://www.googleapis.com/auth/datastore',
    aud: sa.token_uri || 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 3600,
  }));
  const unsigned = `${header}.${claim}`;
  const signer = crypto.createSign('RSA-SHA256');
  signer.update(unsigned);
  const sig = signer.sign(sa.private_key, 'base64')
    .replace(/=/g, '')
    .replace(/\+/g, '-')
    .replace(/\//g, '_');

  const res = await fetch(sa.token_uri || 'https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion: `${unsigned}.${sig}`,
    }),
  });
  if (!res.ok) {
    throw new Error(`OAuth token alınamadı (${res.status}): ${await res.text()}`);
  }
  const json = await res.json();
  return json.access_token;
}

function buildDocument(dateKey, puzzle) {
  // Firestore, [ [satır, sütun] ] şeklindeki iç içe dizileri kabul etmez.
  const revealed = (puzzle.revealed ?? []).map((cell) => {
    const [row, col] = Array.isArray(cell) ? cell : [cell.row, cell.col];
    if (!Number.isInteger(row) || !Number.isInteger(col) ||
        row < 0 || col < 0 || row >= puzzle.rows || col >= puzzle.cols) {
      throw new Error(`${dateKey} için geçersiz açık kare`);
    }
    return { row, col };
  });
  return {
    fields: toFirestoreValue({
      dateKey,
      title: puzzle.title,
      difficulty: puzzle.difficulty,
      source: 'kareli_daily_editorial',
      publishedAt: new Date().toISOString(),
      puzzle: { ...puzzle, revealed },
    }).mapValue.fields,
  };
}

async function main() {
  const args = parseArgs(process.argv);
  if (!fs.existsSync(args.data)) {
    throw new Error(`Günlük bulmaca dosyası bulunamadı: ${args.data}\nÖnce 'python tools/generate_firebase_dailies.py' çalıştırın.`);
  }

  const puzzlesByDate = JSON.parse(fs.readFileSync(args.data, 'utf8'));
  const dates = Object.keys(puzzlesByDate).sort();
  console.log(`Hazır günlük bulmaca sayısı: ${dates.length} (${dates[0]} .. ${dates[dates.length - 1]})`);

  if (!dates.length) throw new Error('Günlük bulmaca dosyası boş.');
  const documents = new Map(dates.map(dateKey =>
    [dateKey, buildDocument(dateKey, puzzlesByDate[dateKey])]));
  if (args.dryRun) {
    console.log(`[DRY-RUN OK] ${documents.size} belge Firestore biçimine dönüştürüldü.`);
    return;
  }

  if (!args.key || !fs.existsSync(args.key)) {
    console.error(
      'Hizmet Hesabı JSON anahtarı bulunamadı.\n' +
      'Firebase Console -> Proje Ayarları -> Hizmet Hesapları -> "Yeni özel anahtar oluştur" ile indirip:\n' +
      '  node tools/seed_daily_puzzles.mjs --key C:\\yol\\serviceAccountKey.json\n' +
      'komutuyla tüm günlük bulmacaları canlı Firestore\'a yükleyebilirsiniz.'
    );
    process.exit(1);
  }

  const sa = JSON.parse(fs.readFileSync(args.key, 'utf8'));
  const projectId = sa.project_id || PROJECT_ID;
  const token = await getAccessToken(sa);

  let ok = 0;
  for (const dateKey of dates) {
    const url = `https://firestore.googleapis.com/v1/projects/${projectId}/databases/(default)/documents/daily_puzzles/${encodeURIComponent(dateKey)}`;
    const body = documents.get(dateKey);

    const res = await fetch(url, {
      method: 'PATCH',
      headers: {
        Authorization: `Bearer ${token}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify(body),
    });
    if (!res.ok) {
      throw new Error(`${dateKey} yazılamadı (${res.status}): ${await res.text()}`);
    }
    ok++;
  }
  console.log(`[OK] ${ok}/${dates.length} günlük bulmaca Firebase Firestore (${projectId}/daily_puzzles) üzerine başarıyla yüklendi!`);
}

main().catch((err) => {
  console.error(err.message || err);
  process.exit(1);
});
