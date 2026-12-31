#!/usr/bin/env bash
set -euo pipefail
test -f Shirone-Estudos.zip || { echo 'Upload Shirone-Estudos.zip to the estudos branch first.' >&2; exit 1; }
mkdir -p build-src
unzip -q Shirone-Estudos.zip -d build-src
mkdir -p build-src/shirone/public/online
cp estudos-portal/{index.html,portal.css,portal.js,config.js} build-src/shirone/public/online/
cd build-src/shirone
# Keep authentication pages network-only; never cache the portal shell in the classic PWA.
node --input-type=module <<'NODE'
import {readFileSync,writeFileSync} from 'node:fs';
const path='scripts/sw-template.js';
let sw=readFileSync(path,'utf8');
const needle="if (request.method !== 'GET' || url.origin !== self.location.origin) return;";
if(!sw.includes(needle))throw Error('Unexpected service worker template');
sw=sw.replace(needle,needle+"\n  if (url.pathname === '/online' || url.pathname.startsWith('/online/')) return;");
const oldNavigation = "if (path === '/index.html') return await cache.match('/index.html') || fetch(request);\n      return await cache.match(path) || fetch(request);";
if(!sw.includes(oldNavigation))throw Error('Unexpected navigation handler');
sw=sw.replace(oldNavigation, `try {
        const response = await fetch(request, { cache: 'no-cache' });
        if (response.ok || response.status < 500) return response;
      } catch { /* Offline: try the matching local shell. */ }
      return (await cache.match(path)) || new Response('Shirone indisponível. Verifique a conexão e tente novamente.', {status:503, headers:{'Content-Type':'text/plain; charset=utf-8'}});
      `);
writeFileSync(path,sw);
const build='scripts/build-sw.mjs';
let b=readFileSync(build,'utf8');
const marker="!path.startsWith('conteudo/')";
if(!b.includes(marker))throw Error('Unexpected cache builder');
b=b.replace(marker,marker+" && !path.startsWith('online/') && path !== '_headers'");
writeFileSync(build,b);
const html=readFileSync('public/online/index.html','utf8');
const js=readFileSync('public/online/portal.js','utf8');
for(const [,id] of js.matchAll(/\$\('([^']+)'\)/g)){if(!html.includes('id="'+id+'"'))throw Error('Missing portal element: '+id);}
writeFileSync('public/_headers',`/\n  Cache-Control: no-cache\n/index.html\n  Cache-Control: no-cache\n/sw.js\n  Cache-Control: no-cache\n/online/*\n  Cache-Control: no-store\n  X-Content-Type-Options: nosniff\n  Referrer-Policy: no-referrer\n  X-Frame-Options: DENY\n  Content-Security-Policy: default-src 'self'; script-src 'self' https://cdn.jsdelivr.net; style-src 'self'; connect-src 'self' https://hajejrvengbxurqegsqk.supabase.co wss://hajejrvengbxurqegsqk.supabase.co; img-src 'self' data:; object-src 'none'; base-uri 'self'; frame-ancestors 'none'; form-action 'self'\n`);
NODE
node --check public/online/portal.js
npm ci --no-audit --no-fund
npm run build

# Unify visual identity with shirone.com.br (red/paper/ink, SH monogram)
cp ../../favicon.svg dist/favicon.svg 2>/dev/null || cp ../favicon.svg dist/favicon.svg || true
node --input-type=module <<'NODE2'
import {readdirSync,readFileSync,writeFileSync,statSync} from 'node:fs';
import {join} from 'node:path';
const walk=d=>readdirSync(d).flatMap(f=>{const p=join(d,f);return statSync(p).isDirectory()?walk(p):[p]});
for(const p of walk('dist')){
  if(!/\.(html|css|js|json|webmanifest|svg)$/.test(p)) continue;
  let t=readFileSync(p,'utf8'); const o=t;
  t=t.replace(/#a51d2d/gi,'#b32438').replace(/#8b0000/gi,'#b32438').replace(/#faf7f1/gi,'#f5f2ed').replace(/#fff9f5/gi,'#f5f2ed');
  if(p.endsWith('index.html')&&p==='dist/index.html'){
    t=t.replace(/<link[^>]*rel="icon"[^>]*>/,'<link rel="icon" type="image/svg+xml" href="/favicon.svg">');
    t=t.replace(/content="#b32438"/,'content="#b32438"');
  }
  if(t!==o) writeFileSync(p,t);
}
NODE2
