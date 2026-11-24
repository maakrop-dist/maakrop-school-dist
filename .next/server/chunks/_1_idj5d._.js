module.exports=[498186,e=>{"use strict";let t="hand-drawn-v1",a=["ink","riso","screen","pencil","doodle","custom"],i=["studio","cels","materials","sand","paper3d","roto"],n=/<script\b[^>]*\bid=(["'])maakrop-animation-metadata\1[^>]*>([\s\S]*?)<\/script\s*>/i,s=/^\d{1,2}:\d{1,2}$/;function o(e,t){return"string"==typeof e?e.trim().slice(0,t):""}e.s(["ANIMATION_RUNTIME",0,t,"ANIMATION_RUNTIME_PLACEHOLDER",0,"data-maakrop-animation-runtime","animationMetadataFromHtml",0,function(e){let r,c=n.exec(e);if(!c)return null;try{r=JSON.parse(c[2]??"")}catch{return null}if(!r||"object"!=typeof r)return null;let l=r;if(1!==l.version||l.runtime!==t)return null;let m=a.includes(l.style)?l.style:null,d=o(l.aspectRatio,12),u=Number(l.durationSeconds),p=o(l.visualAnchor,160),h=void 0===l.runtimeModules?[]:Array.isArray(l.runtimeModules)&&l.runtimeModules.length<=i.length&&l.runtimeModules.every(e=>"string"==typeof e&&i.includes(e))?[...new Set(l.runtimeModules)]:null;if(!m||!s.test(d)||!Number.isFinite(u)||u<.5||u>300||null===h)return null;let[f,w]=d.split(":").map(Number);return f>0&&w>0?{version:1,runtime:t,style:m,aspectRatio:d,durationSeconds:u,...p?{visualAnchor:p}:{},...h.length?{runtimeModules:h}:{}}:null},"animationMetadataScriptMatch",0,function(e){return n.exec(e)}])},380498,e=>{"use strict";let t=String.raw`
import { readFile, writeFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { pathToFileURL } from 'node:url';
const playwrightModule = process.env.ANIMATION_PLAYWRIGHT_MODULE || '/opt/maakrop-animation/node_modules/playwright-core/index.mjs';
const playwrightSpecifier = /^[A-Za-z]:[\\/]/.test(playwrightModule) ? pathToFileURL(playwrightModule).href : playwrightModule;
const { chromium } = await import(playwrightSpecifier);
const input = JSON.parse(await readFile(process.argv[2], 'utf8'));
const diagnostics = [];
const frames = [];
const pixelRanges = [];
let browser;
try {
  browser = await chromium.launch({headless: true, executablePath: process.env.ANIMATION_CHROMIUM_PATH || '/opt/maakrop-animation/chromium/chrome', args: ['--no-sandbox', '--disable-dev-shm-usage']});
  const context = await browser.newContext({viewport: {width: 1280, height: 900}, serviceWorkers: 'block'});
  await context.route('**/*', route => route.abort());
  const page = await context.newPage();
  page.setDefaultTimeout(6000);
  page.on('pageerror', error => diagnostics.push(String(error.message).slice(0, 300)));
  // Exact same opaque-origin sandbox boundary as the product preview.
  await page.setContent('<meta http-equiv="Content-Security-Policy" content="default-src \'none\'; script-src \'unsafe-inline\'; style-src \'unsafe-inline\'; img-src data: blob:; font-src data:; frame-src about:;"><iframe sandbox="allow-scripts" style="width:1280px;height:850px;border:0"></iframe>');
  await page.evaluate(() => { window.__states=[]; window.__runtimeErrors=[]; addEventListener('message', e => { if(e.source===document.querySelector('iframe').contentWindow && e.data?.channel==='maakrop-animation-v1') { window.__states.push(e.data); if(e.data.type==='runtime-error') window.__runtimeErrors.push(e.data.message); } }); });
  await page.locator('iframe').evaluate((node, html) => { node.srcdoc = html; }, input.html);
  const frame = await page.locator('iframe').elementHandle().then(node => node.contentFrame());
  await frame.waitForFunction(() => window.__ready === true);
  const film = await frame.evaluate(() => ({duration: window.__FILM.DUR, durations: window.__FILM.timeline.map(s => s.dur), size: window.__size, fps: window.__fps}));
  if (![12, 24].includes(film.fps)) throw new Error('invalid_runtime_fps');
  if (!Number.isFinite(film.duration) || Math.abs(film.duration - input.durationSeconds) > 1/film.fps) diagnostics.push('duration_metadata_mismatch');
  if (!film.durations.length || film.durations.some(d => !Number.isFinite(d) || d <= 0)) throw new Error('invalid_timeline');
  const [aw, ah] = input.aspectRatio.split(':').map(Number);
  if (Math.abs(film.size.w / film.size.h - aw / ah) > 0.01) diagnostics.push('aspect_ratio_mismatch');

  // Intrinsic canvas pixels are not layout. A standalone artifact must remain
  // contained at both a narrow phone viewport and a desktop preview.
  const checkCanvasFit = async (width, height, label) => {
    await page.locator('iframe').evaluate((node, size) => {
      node.style.width = size.width + 'px';
      node.style.height = size.height + 'px';
    }, {width, height});
    await frame.evaluate(() => new Promise(resolve => requestAnimationFrame(() => resolve())));
    const fit = await frame.evaluate(() => {
      const canvas = document.getElementById('c');
      if (!(canvas instanceof HTMLCanvasElement)) return false;
      const rect = canvas.getBoundingClientRect();
      return (
        rect.width > 1 &&
        rect.height > 1 &&
        rect.left >= -1 &&
        rect.top >= -1 &&
        rect.right <= innerWidth + 1 &&
        rect.bottom <= innerHeight + 1
      );
    });
    if (!fit) diagnostics.push('responsive_canvas_overflow_' + label);
  };
  await checkCanvasFit(390, 844, 'mobile');
  await checkCanvasFit(1280, 850, 'desktop');
  // Two interior samples per scene, plus start/end; total bounded at 24.
  // Do not claim complete scene coverage when a film exceeds this budget.
  const candidates = [];
  let offset = 0;
  for (const duration of film.durations) {
    if (film.durations.length <= 11) candidates.push(offset + duration * .25, offset + duration * .75);
    else candidates.push(offset + duration * .5);
    offset += duration;
  }
  const selected = candidates.length <= 22 ? candidates : Array.from({length:22}, (_, i) => candidates[Math.round(i*(candidates.length-1)/21)]);
  const times = [0, ...selected, Math.max(0, offset - 1/film.fps)];
  const contactCount = Math.min(8, times.length);
  const contactIndexes = Array.from({length:contactCount}, (_, i) => Math.round(i*(times.length-1)/Math.max(1, contactCount-1)));
  const contactSlots = new Map(contactIndexes.map((sampleIndex, slot) => [sampleIndex, slot]));
  await frame.evaluate(({count, ratio}) => {
    const cols = Math.min(4, count), cellW = 300, cellH = Math.round(cellW / ratio), labelH = 22;
    const rows = Math.ceil(count / cols), sheet = document.createElement('canvas');
    sheet.id = '__maakropValidationContact'; sheet.hidden = true;
    sheet.width = cols * cellW; sheet.height = rows * (cellH + labelH);
    sheet.dataset.cols = String(cols); sheet.dataset.cellW = String(cellW); sheet.dataset.cellH = String(cellH); sheet.dataset.labelH = String(labelH);
    document.body.appendChild(sheet);
    const g = sheet.getContext('2d'); g.fillStyle = '#141414'; g.fillRect(0,0,sheet.width,sheet.height);
  }, {count:contactCount, ratio:film.size.w/film.size.h});
  for (let sampleIndex=0; sampleIndex<times.length; sampleIndex++) {
    const time = times[sampleIndex];
    await frame.evaluate(t => { window.__drawFrame(Math.min(window.__NDRAW - 1, Math.floor(t * window.__fps))); }, time);
    const bytes = await frame.locator('#c').screenshot({timeout: 6000});
    frames.push(createHash('sha256').update(bytes).digest('hex'));
    const pixels = await frame.evaluate(() => {
    const canvas = document.getElementById('c');
    const small = document.createElement('canvas'); small.width = 32; small.height = 32;
    const ctx = small.getContext('2d'); ctx.drawImage(canvas, 0, 0, 32, 32);
    const data = ctx.getImageData(0,0,32,32).data;
    const min=[255,255,255], max=[0,0,0];
    for(let i=0;i<data.length;i+=4) for(let ch=0;ch<3;ch++) { const alpha=data[i+3]/255; const value=data[i+ch]*alpha+255*(1-alpha); min[ch]=Math.min(min[ch],value); max[ch]=Math.max(max[ch],value); }
    return Math.max(...max.map((value,ch)=>value-min[ch]));
    });
    pixelRanges.push(pixels);
    const contactSlot = contactSlots.get(sampleIndex);
    if (contactSlot !== undefined) {
      await frame.evaluate(({slot,time}) => {
        const source = document.getElementById('c'), sheet = document.getElementById('__maakropValidationContact');
        const cols = +sheet.dataset.cols, cellW = +sheet.dataset.cellW, cellH = +sheet.dataset.cellH, labelH = +sheet.dataset.labelH;
        const x = (slot % cols) * cellW, y = Math.floor(slot / cols) * (cellH + labelH), g = sheet.getContext('2d');
        g.drawImage(source, x, y, cellW, cellH);
        g.fillStyle = '#141414'; g.fillRect(x, y + cellH, cellW, labelH);
        g.fillStyle = '#f2f2f2'; g.font = '13px ui-monospace, Menlo, monospace';
        g.fillText(time.toFixed(2) + 's', x + 5, y + cellH + 16);
      }, {slot:contactSlot,time});
    }
  }
  if (process.argv[4]) {
    const dataUrl = await frame.evaluate(() => document.getElementById('__maakropValidationContact').toDataURL('image/webp', .78));
    const base64 = String(dataUrl).split(',')[1];
    if (base64) await writeFile(process.argv[4], Buffer.from(base64, 'base64'));
  }
  if (new Set(frames).size < 2) diagnostics.push('no_visible_motion');
  if (pixelRanges.every(range => range < 2)) diagnostics.push('near_blank_frames');
  if (film.durations.length <= 11) for(let scene=0;scene<film.durations.length;scene++) {
    const first = 1 + scene * 2;
    const second = first + 1;
    if (pixelRanges[first] < 2 && pixelRanges[second] < 2) diagnostics.push('near_blank_scene_' + (scene+1));
    else if (frames[first] === frames[second]) diagnostics.push('no_visible_motion_scene_' + (scene+1));
  }
  // Repeat both the opening and an interior sampled frame after seeking: random or accumulated
  // state must not change geometry merely because another frame was rendered first.
  const repeatIndexes = [...new Set([0, Math.floor(times.length / 2)])];
  for (const sampleIndex of repeatIndexes) {
    const sampleTime = times[sampleIndex];
    await frame.evaluate(t => window.__drawFrame(Math.min(window.__NDRAW - 1, Math.floor(t * window.__fps))), sampleTime);
    const repeated = createHash('sha256').update(await frame.locator('#c').screenshot()).digest('hex');
    if (repeated !== frames[sampleIndex]) diagnostics.push(sampleIndex === 0 ? 'nondeterministic_replay' : 'nondeterministic_seek');
  }
  // Drive the actual parent/iframe bridge, never a substitute player.
  await page.evaluate(() => { window.__states=[]; });
  const command = async (command, time) => page.locator('iframe').evaluate((node, data) => node.contentWindow.postMessage({channel:'maakrop-animation-v1', ...data}, '*'), {command,time});
  await command('renderAt',Math.min(1,film.duration/2));
  await page.waitForFunction(t => window.__states.some(s => s.type==='state' && !s.playing && Math.abs(s.currentTime-t)<.09), Math.min(1,film.duration/2));
  await command('seek',0);
  await command('play');
  await page.waitForFunction(() => window.__states.some(s => s.type==='state' && s.playing && s.currentTime > 0));
  await command('pause');
  await page.evaluate(() => { window.__states=[]; });
  await command('replay');
  await page.waitForFunction(() => window.__states.some(s => s.type==='state' && s.playing && s.currentTime < .5));
  await command('pause');
  await page.waitForFunction(() => window.__states.at(-1)?.playing === false);
  const runtimeErrors = await page.evaluate(() => window.__runtimeErrors);
  diagnostics.push(...runtimeErrors);
} catch (error) {
  diagnostics.push(String(error.message || error).slice(0,300));
} finally {
  if (browser) await browser.close();
}
await writeFile(process.argv[3], JSON.stringify({status: diagnostics.length ? 'failed' : 'passed', diagnostics: diagnostics.slice(0,8), sampledFrames:frames.length}));
`;e.s(["ANIMATION_VALIDATION_RUNNER",0,t])},549735,e=>{"use strict";var t=e.i(666680),a=e.i(547239),i=e.i(498186),n=e.i(636685),s=e.i(380498),o=e.i(63253);async function r(r){let c,l=Date.now(),m={status:"failed",documentId:r.documentId,version:r.version,sourceHash:(0,t.createHash)("sha256").update(r.source).digest("hex"),diagnostics:(0,n.animationSourceDiagnostics)(r.source),sampledFrames:0,durationMs:0};if(m.diagnostics.length)return m;let d=process.env.MAAKROP_ANIMATION_SANDBOX_IMAGE?.trim();if(!d)return{...m,status:"unavailable",diagnostics:["animation_validator_not_configured"]};let u=(0,i.animationMetadataFromHtml)(r.source),{Sandbox:p}=await e.A(754154),h=0;try{await r.beforeSandbox(),h=Date.now(),c=await p.create({image:d,timeout:6e4,resources:{vcpus:1},persistent:!1,networkPolicy:"deny-all"}),await r.onSandboxCreated(c.name);let e=await c.runCommand({cmd:"cat",args:["/opt/maakrop-animation/environment-version"],timeoutMs:5e3});if(0!==e.exitCode||"part86-validator-v1"!==(await e.stdout()).trim())throw Error("environment_mismatch");await c.writeFiles([{path:"/tmp/animation-validator.mjs",content:Buffer.from(s.ANIMATION_VALIDATION_RUNNER)},{path:"/tmp/animation-input.json",content:Buffer.from(JSON.stringify({html:(0,a.composeAnimationHtml)(r.source,{mode:"preview"}).html,durationSeconds:u.durationSeconds,aspectRatio:u.aspectRatio}))}]);let t=await c.runCommand({cmd:"node",args:["/tmp/animation-validator.mjs","/tmp/animation-input.json","/tmp/animation-result.json","/tmp/animation-contact.webp"],timeoutMs:45e3});if(0!==t.exitCode)throw Error("validator_process_failed");let i=await c.readFileToBuffer({path:"/tmp/animation-result.json"});if(!i||i.byteLength>16e3)throw Error("invalid_validator_result");let n=JSON.parse(i.toString("utf8"));if(!n||"object"!=typeof n||!("status"in n)||!("diagnostics"in n)||!("sampledFrames"in n)||!["passed","failed"].includes(String(n.status))||!Array.isArray(n.diagnostics)||!n.diagnostics.every(e=>"string"==typeof e)||!Number.isInteger(n.sampledFrames)||"number"!=typeof n.sampledFrames||n.sampledFrames<0||n.sampledFrames>24||"passed"===n.status&&(n.diagnostics.length>0||n.sampledFrames<4))throw Error("invalid_validator_result");m.status="passed"===n.status?"passed":"failed",m.diagnostics=n.diagnostics.slice(0,8).map(e=>String(e).slice(0,300)),m.sampledFrames=n.sampledFrames,m.contactSheetFrames=Math.min(8,n.sampledFrames);let l=await c.readFileToBuffer({path:"/tmp/animation-contact.webp"});if(l){let e=(0,o.animationContactSheetKey)({accountId:r.accountId,documentId:r.documentId,version:r.version,sourceHash:m.sourceHash});m.contactSheetStored=await (0,o.storeAnimationVisualEvidence)({key:e,bytes:l,kind:"contact_sheet"})}else m.contactSheetStored=!1}catch(t){let e;m.status="unavailable",m.diagnostics=["environment_mismatch"===(e=t instanceof Error?t.message:String(t??""))?"animation_validator_environment_mismatch":"validator_process_failed"===e?"animation_validator_process_failed":"invalid_validator_result"===e?"animation_validator_invalid_result":"animation_validator_unavailable"]}finally{if(c){await c.stop().catch(()=>void 0);try{await r.onUsage(Date.now()-h)}catch{m.status="unavailable",m.diagnostics=["animation_validation_metering_failed"]}}m.durationMs=Date.now()-l}return m}e.s(["validateAnimation",0,r])},636685,e=>{"use strict";var t=e.i(498186);e.s(["animationSourceDiagnostics",0,function(e){let a=[];(0,t.animationMetadataFromHtml)(e)||a.push("invalid_animation_metadata"),/<meta\b[^>]*\bname\s*=\s*["']viewport["'][^>]*>/i.test(e)||a.push("responsive_viewport_meta_required"),1!==(e.match(/<script\b[^>]*data-maakrop-animation-runtime=(["'])hand-drawn-v1\1[^>]*>\s*<\/script\s*>/gi)??[]).length&&a.push("runtime_placeholder_must_appear_once");let i=[...e.matchAll(/<script\b([^>]*)>([\s\S]*?)<\/script\s*>/gi)].filter(e=>!/application\/json/i.test(e[1])).map(e=>e[2]).join("\n");return(/\b(?:Math\s*\.\s*random|Date\s*\.\s*now|performance\s*\.\s*now|crypto\s*\.\s*getRandomValues)\s*\(/.test(i)||/\bnew\s+Date\s*\(/.test(i))&&a.push("nondeterministic_drawing"),(/\b(?:fetch|importScripts)\s*\(/.test(i)||/\b(?:new\s+)?(?:XMLHttpRequest|WebSocket|EventSource)\s*\(/.test(i)||/\bnavigator\s*\.\s*sendBeacon\s*\(/.test(i))&&a.push("network_access_not_supported"),/<script\b[^>]*\bsrc\s*=/i.test(e)&&a.push("external_script_not_supported"),(/<(?:img|audio|video|source|iframe|link)\b[^>]*\b(?:src|href)\s*=\s*["']?(?:https?:|\/\/)/i.test(e)||/\burl\(\s*["']?(?:https?:|\/\/)/i.test(e))&&a.push("external_resource_not_supported"),/\bgrain\s*\(\s*\w+\s*,\s*[\d.]+\s*\)/.test(i)&&a.push("grain_requires_Path2D_box_count_color_alpha_seed"),/\bdotScreen\s*\(\s*\w+\s*,\s*\{/.test(i)&&a.push("dotScreen_requires_Path2D_and_box_before_options"),a},"isAnimationSource",0,function(e){return/maakrop-animation-metadata|data-maakrop-animation-runtime|\bdefineFilm\s*\(/.test(e)}])},63253,e=>{"use strict";var t=e.i(230335);function a(e){return/^[a-f0-9]{64}$/i.test(e)?e.toLowerCase():"invalid"}async function i(e){let a=(e.kind,15e5);if(!e.bytes.byteLength||e.bytes.byteLength>a)return!1;try{return await (0,t.putPrivateObject)(e.key,e.bytes,"image/webp"),!0}catch{return!1}}async function n(e){let a=await (0,t.getPrivateObject)(e);return!a||a.bytes.byteLength<1||a.bytes.byteLength>15e5||a.contentType&&"image/webp"!==a.contentType?null:{bytes:a.bytes,mediaType:"image/webp"}}e.s(["animationContactSheetKey",0,function(e){return`ai-animation-evidence/${e.accountId}/${e.documentId}/v${e.version}/${a(e.sourceHash)}/contact.webp`},"animationTargetedSheetKey",0,function(e){let t=e.timesSeconds.map(e=>Math.round(1e3*e)).join("-");return`ai-animation-evidence/${e.accountId}/${e.documentId}/v${e.version}/${a(e.sourceHash)}/frames-${t}.webp`},"readAnimationVisualEvidence",0,n,"storeAnimationVisualEvidence",0,i])},754154,e=>{e.v(t=>Promise.all(["server/chunks/[root-of-the-server]__0-2mcaw._.js","server/chunks/[root-of-the-server]__1ilgptn._.js","server/chunks/node_modules_@vercel_sandbox_dist_index_0cfe152.js"].map(t=>e.l(t))).then(()=>t(361369)))}];