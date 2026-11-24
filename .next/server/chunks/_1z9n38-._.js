module.exports=[498186,e=>{"use strict";let t="hand-drawn-v1",a=["ink","riso","screen","pencil","doodle","custom"],i=["studio","cels","materials","sand","paper3d","roto"],n=/<script\b[^>]*\bid=(["'])maakrop-animation-metadata\1[^>]*>([\s\S]*?)<\/script\s*>/i,o=/^\d{1,2}:\d{1,2}$/;function r(e,t){return"string"==typeof e?e.trim().slice(0,t):""}e.s(["ANIMATION_RUNTIME",0,t,"ANIMATION_RUNTIME_PLACEHOLDER",0,"data-maakrop-animation-runtime","animationMetadataFromHtml",0,function(e){let s,l=n.exec(e);if(!l)return null;try{s=JSON.parse(l[2]??"")}catch{return null}if(!s||"object"!=typeof s)return null;let c=s;if(1!==c.version||c.runtime!==t)return null;let m=a.includes(c.style)?c.style:null,u=r(c.aspectRatio,12),d=Number(c.durationSeconds),p=r(c.visualAnchor,160),h=void 0===c.runtimeModules?[]:Array.isArray(c.runtimeModules)&&c.runtimeModules.length<=i.length&&c.runtimeModules.every(e=>"string"==typeof e&&i.includes(e))?[...new Set(c.runtimeModules)]:null;if(!m||!o.test(u)||!Number.isFinite(d)||d<.5||d>300||null===h)return null;let[w,f]=u.split(":").map(Number);return w>0&&f>0?{version:1,runtime:t,style:m,aspectRatio:u,durationSeconds:d,...p?{visualAnchor:p}:{},...h.length?{runtimeModules:h}:{}}:null},"animationMetadataScriptMatch",0,function(e){return n.exec(e)}])},398175,e=>{"use strict";let t=String.raw`
import { readFile, writeFile } from 'node:fs/promises';
import { pathToFileURL } from 'node:url';

const playwrightModule = process.env.ANIMATION_PLAYWRIGHT_MODULE || '/opt/maakrop-animation/node_modules/playwright-core/index.mjs';
const playwrightSpecifier = /^[A-Za-z]:[\\\\/]/.test(playwrightModule) ? pathToFileURL(playwrightModule).href : playwrightModule;
const { chromium } = await import(playwrightSpecifier);
const input = JSON.parse(await readFile(process.argv[2], 'utf8'));
let browser;
try {
  if (!Array.isArray(input.timesSeconds) || input.timesSeconds.length < 1 || input.timesSeconds.length > 3) throw new Error('invalid_times');
  browser = await chromium.launch({headless:true, executablePath:process.env.ANIMATION_CHROMIUM_PATH || '/opt/maakrop-animation/chromium/chrome', args:['--no-sandbox','--disable-dev-shm-usage']});
  const context = await browser.newContext({viewport:{width:1280,height:900}, serviceWorkers:'block'});
  await context.route('**/*', route => route.abort());
  const page = await context.newPage();
  page.setDefaultTimeout(6000);
  await page.setContent('<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; script-src \'unsafe-inline\'; style-src \'unsafe-inline\'; img-src data: blob:; font-src data:; frame-src about:;"><iframe sandbox="allow-scripts" style="width:1280px;height:850px;border:0"></iframe>');
  await page.locator('iframe').evaluate((node, html) => { node.srcdoc = html; }, input.html);
  const frame = await page.locator('iframe').elementHandle().then(node => node.contentFrame());
  await frame.waitForFunction(() => window.__ready === true);
  const film = await frame.evaluate(() => ({duration:window.__FILM.DUR, size:window.__size, fps:window.__fps}));
  if (![12,24].includes(film.fps)) throw new Error('invalid_runtime_fps');
  if (!Number.isFinite(film.duration) || Math.abs(film.duration-input.durationSeconds)>1/film.fps) throw new Error('duration_metadata_mismatch');
  const times = input.timesSeconds.map(Number);
  if (times.some(t => !Number.isFinite(t) || t < 0 || t > film.duration)) throw new Error('time_out_of_range');
  await frame.evaluate(({count, ratio}) => {
    const source = document.getElementById('c');
    let cols, cellW;
    if (count === 1) {
      cols = 1;
      cellW = ratio >= 1 ? 960 : Math.max(320, Math.round(960 * ratio));
    } else if (ratio >= 1) {
      cols = Math.min(2, count);
      cellW = 540;
    } else {
      cols = Math.min(3, count);
      cellW = 340;
    }
    const cellH = Math.round(cellW / ratio);
    const labelH = 24;
    const rows = Math.ceil(count / cols);
    const sheet = document.createElement('canvas');
    sheet.id = '__maakropVisualSheet';
    sheet.width = cols * cellW;
    sheet.height = rows * (cellH + labelH);
    sheet.dataset.cols = String(cols);
    sheet.dataset.cellW = String(cellW);
    sheet.dataset.cellH = String(cellH);
    sheet.dataset.labelH = String(labelH);
    sheet.hidden = true;
    document.body.appendChild(sheet);
    const g = sheet.getContext('2d');
    g.fillStyle = '#141414';
    g.fillRect(0, 0, sheet.width, sheet.height);
  }, {count:times.length, ratio:film.size.w/film.size.h});
  for (let slot=0; slot<times.length; slot++) {
    const time = times[slot];
    await frame.evaluate(t => window.__drawFrame(Math.min(window.__NDRAW-1, Math.floor(t*window.__fps))), time);
    await frame.evaluate(({slot,time}) => {
      const source = document.getElementById('c');
      const sheet = document.getElementById('__maakropVisualSheet');
      const cols = +sheet.dataset.cols, cellW = +sheet.dataset.cellW, cellH = +sheet.dataset.cellH, labelH = +sheet.dataset.labelH;
      const x = (slot % cols) * cellW, y = Math.floor(slot / cols) * (cellH + labelH);
      const g = sheet.getContext('2d');
      g.drawImage(source, x, y, cellW, cellH);
      g.fillStyle = '#141414'; g.fillRect(x, y + cellH, cellW, labelH);
      g.fillStyle = '#f2f2f2'; g.font = '14px ui-monospace, Menlo, monospace';
      g.fillText(time.toFixed(2) + 's', x + 6, y + cellH + 17);
    }, {slot,time});
  }
  const dataUrl = await frame.evaluate(() => document.getElementById('__maakropVisualSheet').toDataURL('image/webp', .82));
  const base64 = String(dataUrl).split(',')[1];
  if (!base64) throw new Error('visual_encode_failed');
  await writeFile(process.argv[3], Buffer.from(base64, 'base64'));
} finally {
  if (browser) await browser.close();
}
`;e.s(["ANIMATION_VISUAL_INSPECTION_RUNNER",0,t])},636685,e=>{"use strict";var t=e.i(498186);e.s(["animationSourceDiagnostics",0,function(e){let a=[];(0,t.animationMetadataFromHtml)(e)||a.push("invalid_animation_metadata"),/<meta\b[^>]*\bname\s*=\s*["']viewport["'][^>]*>/i.test(e)||a.push("responsive_viewport_meta_required"),1!==(e.match(/<script\b[^>]*data-maakrop-animation-runtime=(["'])hand-drawn-v1\1[^>]*>\s*<\/script\s*>/gi)??[]).length&&a.push("runtime_placeholder_must_appear_once");let i=[...e.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script\s*>/gi)].filter(e=>!/application\/json/i.test(e[1])).map(e=>e[2]).join("\n");return(/\b(?:Math\s*\.\s*random|Date\s*\.\s*now|performance\s*\.\s*now|crypto\s*\.\s*getRandomValues)\s*\(/.test(i)||/\bnew\s+Date\s*\(/.test(i))&&a.push("nondeterministic_drawing"),(/\b(?:fetch|importScripts)\s*\(/.test(i)||/\b(?:new\s+)?(?:XMLHttpRequest|WebSocket|EventSource)\s*\(/.test(i)||/\bnavigator\s*\.\s*sendBeacon\s*\(/.test(i))&&a.push("network_access_not_supported"),/<script\b[^>]*\bsrc\s*=/i.test(e)&&a.push("external_script_not_supported"),(/<(?:img|audio|video|source|iframe|link)\b[^>]*\b(?:src|href)\s*=\s*["']?(?:https?:|\/\/)/i.test(e)||/\burl\(\s*["']?(?:https?:|\/\/)/i.test(e))&&a.push("external_resource_not_supported"),/\bgrain\s*\(\s*\w+\s*,\s*[\d.]+\s*\)/.test(i)&&a.push("grain_requires_Path2D_box_count_color_alpha_seed"),/\bdotScreen\s*\(\s*\w+\s*,\s*\{/.test(i)&&a.push("dotScreen_requires_Path2D_and_box_before_options"),a},"isAnimationSource",0,function(e){return/maakrop-animation-metadata|data-maakrop-animation-runtime|\bdefineFilm\s*\(/.test(e)}])},63253,e=>{"use strict";var t=e.i(230335);function a(e){return/^[a-f0-9]{64}$/i.test(e)?e.toLowerCase():"invalid"}async function i(e){let a=(e.kind,15e5);if(!e.bytes.byteLength||e.bytes.byteLength>a)return!1;try{return await (0,t.putPrivateObject)(e.key,e.bytes,"image/webp"),!0}catch{return!1}}async function n(e){let a=await (0,t.getPrivateObject)(e);return!a||a.bytes.byteLength<1||a.bytes.byteLength>15e5||a.contentType&&"image/webp"!==a.contentType?null:{bytes:a.bytes,mediaType:"image/webp"}}e.s(["animationContactSheetKey",0,function(e){return`ai-animation-evidence/${e.accountId}/${e.documentId}/v${e.version}/${a(e.sourceHash)}/contact.webp`},"animationTargetedSheetKey",0,function(e){let t=e.timesSeconds.map(e=>Math.round(1e3*e)).join("-");return`ai-animation-evidence/${e.accountId}/${e.documentId}/v${e.version}/${a(e.sourceHash)}/frames-${t}.webp`},"readAnimationVisualEvidence",0,n,"storeAnimationVisualEvidence",0,i])},978772,e=>{"use strict";var t=e.i(666680),a=e.i(547239),i=e.i(498186),n=e.i(636685),o=e.i(398175),r=e.i(63253);async function s(s){let l,c=Date.now();if((0,n.animationSourceDiagnostics)(s.source).length)throw Error("animation_source_invalid");let m=process.env.MAAKROP_ANIMATION_SANDBOX_IMAGE?.trim();if(!m)throw Error("animation_validator_not_configured");let u=(0,i.animationMetadataFromHtml)(s.source);if(!u)throw Error("invalid_animation_metadata");let d=[...new Set(s.timesSeconds.map(e=>Math.round(100*e)/100))];if(d.length<1||d.length>3||d.some(e=>!Number.isFinite(e)||e<0||e>u.durationSeconds))throw Error("invalid_visual_times");let p=(0,t.createHash)("sha256").update(s.source).digest("hex"),h=(0,r.animationTargetedSheetKey)({accountId:s.accountId,documentId:s.documentId,version:s.version,sourceHash:p,timesSeconds:d}),{Sandbox:w}=await e.A(754154),f=0;try{await s.beforeSandbox(),f=Date.now(),l=await w.create({image:m,timeout:6e4,resources:{vcpus:1},persistent:!1,networkPolicy:"deny-all"}),await s.onSandboxCreated(l.name);let e=await l.runCommand({cmd:"cat",args:["/opt/maakrop-animation/environment-version"],timeoutMs:5e3});if(0!==e.exitCode||"part86-validator-v1"!==(await e.stdout()).trim())throw Error("environment_mismatch");await l.writeFiles([{path:"/tmp/animation-visual.mjs",content:Buffer.from(o.ANIMATION_VISUAL_INSPECTION_RUNNER)},{path:"/tmp/animation-visual-input.json",content:Buffer.from(JSON.stringify({html:(0,a.composeAnimationHtml)(s.source,{mode:"preview"}).html,durationSeconds:u.durationSeconds,aspectRatio:u.aspectRatio,timesSeconds:d}))}]);let t=await l.runCommand({cmd:"node",args:["/tmp/animation-visual.mjs","/tmp/animation-visual-input.json","/tmp/animation-visual.webp"],timeoutMs:35e3});if(0!==t.exitCode)throw Error("visual_renderer_failed");let i=await l.readFileToBuffer({path:"/tmp/animation-visual.webp"});if(!i||i.byteLength<1||i.byteLength>15e5)throw Error("invalid_visual_output");if(!await (0,r.storeAnimationVisualEvidence)({key:h,bytes:i,kind:"targeted_frames"}))throw Error("visual_storage_failed");return{storageKey:h,mediaType:"image/webp",byteLength:i.byteLength,timesSeconds:d,durationMs:Date.now()-c}}finally{if(l){await l.stop().catch(()=>void 0);try{await s.onUsage(Date.now()-f)}catch{throw Object.assign(Error("visual_inspection_metering_failed"),{code:"visual_inspection_metering_failed"})}}}}e.s(["renderAnimationVisualFrames",0,s])},754154,e=>{e.v(t=>Promise.all(["server/chunks/[root-of-the-server]__0-2mcaw._.js","server/chunks/[root-of-the-server]__1ilgptn._.js","server/chunks/node_modules_@vercel_sandbox_dist_index_0cfe152.js"].map(t=>e.l(t))).then(()=>t(361369)))}];