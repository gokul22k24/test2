import crypto from 'node:crypto';
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { Router } from 'express';

const __filename = fileURLToPath(import.meta.url);
const __dirname = path.dirname(__filename);
const RELEASES_DIR = path.resolve(__dirname, '../../../releases');

function formatBytes(bytes) {
  if (!bytes || bytes <= 0) return '0 MB';
  const mb = bytes / (1024 * 1024);
  return `${mb.toFixed(1)} MB`;
}

function getLatestReleaseInfo() {
  const manifestPath = path.join(RELEASES_DIR, 'release-manifest.json');
  let manifest = {
    appName: 'TyreTrack',
    version: '1.0.0',
    buildNumber: 1,
    fileName: 'TyreTrack-v1.0.0.apk',
    releasedAt: new Date().toISOString().slice(0, 10),
    notes: 'Initial release with full telemetry, AI tyre scan, rotation, alignment, replacement estimation, and pre-trip checks.',
  };

  if (fs.existsSync(manifestPath)) {
    try {
      const raw = fs.readFileSync(manifestPath, 'utf8').replace(/^\uFEFF/, '');
      manifest = {
        ...manifest,
        ...JSON.parse(raw),
      };
    } catch {
      // keep defaults
    }
  }

  const apkPath = path.join(RELEASES_DIR, manifest.fileName);
  const exists = fs.existsSync(apkPath);
  let sizeBytes = 0;
  let sha256 = '';

  if (exists) {
    const stat = fs.statSync(apkPath);
    sizeBytes = stat.size;
    const hash = crypto.createHash('sha256');
    hash.update(fs.readFileSync(apkPath));
    sha256 = hash.digest('hex');
  }

  return {
    ...manifest,
    apkPath,
    available: exists,
    sizeBytes,
    sizeFormatted: formatBytes(sizeBytes),
    sha256,
    downloadPath: '/download/apk',
  };
}

const router = Router();

router.get('/manifest.json', (_req, res) => {
  const info = getLatestReleaseInfo();
  const { apkPath: _ignore, ...publicInfo } = info;
  res.json({ success: true, data: publicInfo });
});

router.get('/apk', (_req, res) => {
  const info = getLatestReleaseInfo();
  if (!info.available) {
    res.status(404).json({
      success: false,
      error: {
        code: 'APK_NOT_FOUND',
        message: 'Release APK has not been published to releases/ yet.',
      },
    });
    return;
  }

  res.setHeader('Content-Type', 'application/vnd.android.package-archive');
  res.setHeader(
    'Content-Disposition',
    `attachment; filename="${info.fileName}"`,
  );
  res.setHeader('Content-Length', String(info.sizeBytes));
  fs.createReadStream(info.apkPath).pipe(res);
});

router.get('/', (_req, res) => {
  const info = getLatestReleaseInfo();
  res.setHeader('Content-Type', 'text/html; charset=utf-8');
  res.send(`<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Download ${info.appName} v${info.version} for Android</title>
  <style>
    :root {
      --navy-950: #060D1A;
      --navy-900: #0B162C;
      --navy-800: #132342;
      --green-500: #10B981;
      --green-600: #059669;
      --slate-600: #475569;
      --slate-200: #E2E8F0;
    }
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", Roboto, sans-serif;
      background: radial-gradient(circle at top, var(--navy-800), var(--navy-950));
      color: #FFFFFF;
      min-height: 100vh;
      padding: 24px 16px 40px;
      display: flex;
      justify-content: center;
    }
    .container { width: 100%; max-width: 520px; }
    .hero {
      text-align: center;
      margin-bottom: 20px;
    }
    .logo {
      width: 76px;
      height: 76px;
      margin: 0 auto 14px;
      border-radius: 20px;
      background: var(--navy-900);
      border: 2px solid rgba(16, 185, 129, 0.45);
      display: flex;
      align-items: center;
      justify-content: center;
      box-shadow: 0 12px 28px rgba(0, 0, 0, 0.35);
    }
    .hero h1 { font-size: 28px; font-weight: 800; letter-spacing: -0.5px; }
    .hero p { color: #94A3B8; font-size: 14px; margin-top: 6px; }
    .card {
      background: #FFFFFF;
      color: #0F172A;
      border-radius: 18px;
      padding: 20px;
      margin-bottom: 16px;
      box-shadow: 0 14px 30px rgba(0, 0, 0, 0.28);
    }
    .meta-grid {
      display: grid;
      grid-template-columns: repeat(3, 1fr);
      gap: 10px;
      margin-bottom: 18px;
      text-align: center;
    }
    .meta-item {
      background: #F8FAFC;
      border: 1px solid var(--slate-200);
      border-radius: 12px;
      padding: 10px 6px;
    }
    .meta-label { font-size: 11px; color: var(--slate-600); text-transform: uppercase; }
    .meta-value { font-size: 14px; font-weight: 700; margin-top: 3px; color: var(--navy-900); }
    .btn {
      width: 100%;
      display: inline-flex;
      align-items: center;
      justify-content: center;
      gap: 8px;
      background: var(--green-500);
      color: #FFFFFF;
      border: none;
      border-radius: 14px;
      padding: 15px 18px;
      font-size: 16px;
      font-weight: 700;
      cursor: pointer;
      text-decoration: none;
      transition: background 0.2s ease;
    }
    .btn:hover, .btn:active { background: var(--green-600); }
    .btn[disabled] { opacity: 0.7; cursor: wait; }
    .progress-wrap {
      display: none;
      margin-top: 14px;
    }
    .progress-bar {
      width: 100%;
      height: 10px;
      background: var(--slate-200);
      border-radius: 999px;
      overflow: hidden;
    }
    .progress-fill {
      height: 100%;
      width: 0%;
      background: var(--green-500);
      transition: width 0.15s linear;
    }
    .progress-text {
      font-size: 12px;
      color: var(--slate-600);
      margin-top: 6px;
      text-align: center;
    }
    h2 { font-size: 16px; margin-bottom: 12px; color: var(--navy-900); }
    ol { padding-left: 18px; color: var(--slate-600); font-size: 14px; line-height: 1.65; }
    li + li { margin-top: 6px; }
    .sha {
      margin-top: 12px;
      font-size: 11px;
      color: #64748B;
      word-break: break-all;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="hero">
      <div class="logo">
        <svg width="42" height="42" viewBox="0 0 24 24" fill="none" stroke="#10B981" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <circle cx="12" cy="12" r="9"></circle>
          <circle cx="12" cy="12" r="3"></circle>
          <path d="M12 3v6M12 15v6M3 12h6M15 12h6"></path>
        </svg>
      </div>
      <h1>${info.appName}</h1>
      <p>Smart Tyre Health Monitoring for Android</p>
    </div>

    <div class="card">
      <div class="meta-grid">
        <div class="meta-item">
          <div class="meta-label">Version</div>
          <div class="meta-value">v${info.version} (${info.buildNumber})</div>
        </div>
        <div class="meta-item">
          <div class="meta-label">File Size</div>
          <div class="meta-value">${info.sizeFormatted}</div>
        </div>
        <div class="meta-item">
          <div class="meta-label">Released</div>
          <div class="meta-value">${info.releasedAt}</div>
        </div>
      </div>

      ${
        info.available
          ? `<button id="dlBtn" class="btn" type="button">Download APK (${info.sizeFormatted})</button>
             <div id="progressWrap" class="progress-wrap">
               <div class="progress-bar"><div id="progressFill" class="progress-fill"></div></div>
               <div id="progressText" class="progress-text">Starting download...</div>
             </div>
             <p class="sha">SHA-256: ${info.sha256}</p>`
          : `<p style="color:#B91C1C;font-weight:600;text-align:center;">Release APK is currently being built.</p>`
      }
    </div>

    <div class="card">
      <h2>Android Installation Instructions</h2>
      <ol>
        <li>Tap <strong>Download APK</strong> above to save <code>${info.fileName}</code> to your Android phone.</li>
        <li>Open the downloaded file from your browser downloads or notification shade.</li>
        <li>If prompted, tap <strong>Settings</strong> and enable <strong>Allow from this source</strong>.</li>
        <li>Tap <strong>Install</strong>, then open <strong>TyreTrack</strong> and sign in.</li>
      </ol>
    </div>
  </div>

  <script>
    const btn = document.getElementById('dlBtn');
    const wrap = document.getElementById('progressWrap');
    const fill = document.getElementById('progressFill');
    const text = document.getElementById('progressText');

    if (btn) {
      btn.addEventListener('click', async () => {
        btn.disabled = true;
        wrap.style.display = 'block';
        try {
          const resp = await fetch('${info.downloadPath}');
          if (!resp.ok || !resp.body) {
            window.location.href = '${info.downloadPath}';
            return;
          }
          const total = Number(resp.headers.get('Content-Length') || 0);
          const reader = resp.body.getReader();
          const chunks = [];
          let received = 0;
          while (true) {
            const { done, value } = await reader.read();
            if (done) break;
            chunks.push(value);
            received += value.length;
            if (total > 0) {
              const pct = Math.min(100, Math.round((received / total) * 100));
              fill.style.width = pct + '%';
              text.textContent = 'Downloading ' + pct + '% (' + (received / 1048576).toFixed(1) + ' MB)';
            }
          }
          const blob = new Blob(chunks, { type: 'application/vnd.android.package-archive' });
          const url = URL.createObjectURL(blob);
          const a = document.createElement('a');
          a.href = url;
          a.download = '${info.fileName}';
          document.body.appendChild(a);
          a.click();
          a.remove();
          URL.revokeObjectURL(url);
          fill.style.width = '100%';
          text.textContent = 'Download complete! Open ${info.fileName} to install.';
        } catch (err) {
          window.location.href = '${info.downloadPath}';
        } finally {
          btn.disabled = false;
        }
      });
    }
  </script>
</body>
</html>`);
});

export default router;
