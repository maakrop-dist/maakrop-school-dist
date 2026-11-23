/*
 * maakrop — service worker (hand-rolled, Part 21.1)
 * --------------------------------------------------------------------------
 * เขียนเองเป็น vanilla JS (ไม่ใช้ Serwist/next-pwa) เพื่อคง Turbopack ไว้
 * — bundler ไม่ยุ่งกับไฟล์ใน public/ เลย
 *
 * กลยุทธ์:
 *   - navigation (เปิดหน้า)  → network-first → ถ้าออฟไลน์ใช้หน้าที่ cache ไว้ → fallback /offline
 *   - static asset           → stale-while-revalidate (เร็ว + อัปเดตเงียบ ๆ เบื้องหลัง)
 *   - อื่น ๆ (API / RSC data) → ปล่อยผ่าน network ปกติ (offline-data เป็นงานของ 21.2 ฝั่ง client)
 *
 * ⚠️ bump CACHE_VERSION เมื่อแก้ไฟล์นี้ เพื่อให้ activate ล้าง cache เก่า
 */
const CACHE_VERSION = "v5";
const CACHE = `maakrop-${CACHE_VERSION}`;
const OFFLINE_URL = "/offline";
const EXAM_SHELL_CACHE = "classflow-exam-shell-v1";
const EXAM_SHELL = "/exam/offline";
const EXAM_SHELL_CONCURRENCY = 6;
const PRECACHE = [OFFLINE_URL, "/icons/icon-192.png"];
function isExamBrandAsset(path) {
  const url = new URL(path, self.location.origin);
  return (
    url.origin === self.location.origin &&
    (["/brand/maakrop-icon.png", "/brand/maakrop-wordmark.svg", "/brand/maakrop-wordmark-white.svg"].includes(
      url.pathname,
    ) ||
      (url.pathname === "/_next/image" &&
        url.searchParams.get("url") === "/brand/maakrop-icon.png" &&
        ["32", "64"].includes(url.searchParams.get("w")) &&
        url.searchParams.get("q") === "75"))
  );
}

self.addEventListener("install", (event) => {
  event.waitUntil(
    (async () => {
      const cache = await caches.open(CACHE);
      await cache.addAll(PRECACHE);
    })(),
  );
});

self.addEventListener("activate", (event) => {
  event.waitUntil(
    (async () => {
      const keys = await caches.keys();
      await Promise.all(keys.filter((k) => k.startsWith("maakrop-") && k !== CACHE).map((k) => caches.delete(k)));
      await self.clients.claim();
    })(),
  );
});

// รับสัญญาณจาก client ให้สลับไป SW ใหม่ทันที (ปุ่ม "อัปเดต")
self.addEventListener("message", (event) => {
  if (event.data === "SKIP_WAITING") self.skipWaiting();
  if (event.data?.type === "PREPARE_EXAM_SHELL" && event.ports[0])
    event.waitUntil(
      (async () => {
        try {
          const cache = await caches.open(EXAM_SHELL_CACHE);
          const response = await fetch(EXAM_SHELL, { cache: "no-store" });
          if (!response.ok) throw new Error("shell unavailable");
          const html = await response.clone().text();
          const manifestResponse = await fetch("/exam-shell-assets.json", { cache: "no-store" });
          if (!manifestResponse.ok) throw new Error("manifest unavailable");
          const manifest = await manifestResponse.clone().json();
          if (manifest.version !== 1 || !Array.isArray(manifest.assets) || !manifest.buildId)
            throw new Error("manifest unavailable");
          const paths = new Set(manifest.assets);
          // HTML references must also belong to this build's complete manifest (detect deploy races).
          for (const match of html.matchAll(/\/_next\/static\/[^"'\s<>\\]+/g)) {
            const path = new URL(match[0], self.location.origin).pathname;
            if (!paths.has(path)) throw new Error("shell build changed");
          }
          if (!paths.size) throw new Error("shell assets unavailable");
          for (const path of paths)
            if (
              typeof path !== "string" ||
              (!path.startsWith("/_next/static/") && !isExamBrandAsset(path)) ||
              path.includes("..")
            )
              throw new Error("invalid asset");
          // Build files are content-hashed, so a cached copy is still right: only a first visit downloads the
          // whole shell, and it does so a few files at a time instead of one by one.
          const ensure = async (path) => {
            const immutable = new URL(path, self.location.origin).pathname.startsWith("/_next/static/");
            const cached = immutable ? await cache.match(path) : undefined;
            if (cached) return cached;
            // Hundreds of files over school Wi-Fi: one dropped request retries instead of failing the whole shell.
            let asset = null;
            for (let attempt = 0; attempt < 3 && !asset?.ok; attempt++) {
              if (attempt) await new Promise((resolve) => setTimeout(resolve, 500 * attempt));
              asset = await fetch(path, { cache: "no-store" }).catch(() => null);
            }
            if (!asset?.ok) throw new Error("asset unavailable");
            await cache.put(path, asset.clone());
            return asset;
          };
          const queue = [...paths];
          const fonts = new Set();
          // Progress for the page's small "offline n%" status; only whole-percent changes are posted.
          let done = 0;
          let reported = -1;
          const report = () => {
            const percent = Math.floor((done * 100) / (paths.size + fonts.size));
            if (percent === reported) return;
            reported = percent;
            event.ports[0].postMessage({ progress: percent });
          };
          const download = async () => {
            for (let path = queue.shift(); path !== undefined; path = queue.shift()) {
              const asset = await ensure(path);
              done++;
              report();
              if (!path.endsWith(".css")) continue;
              const css = await asset.text();
              for (const match of css.matchAll(/url\(["']?([^"')]+)["']?\)/g)) {
                const url = new URL(match[1], new URL(path, self.location.origin));
                if (url.origin !== self.location.origin || !url.pathname.startsWith("/_next/static/")) continue;
                fonts.add(url.pathname);
              }
            }
          };
          await Promise.all(Array.from({ length: EXAM_SHELL_CONCURRENCY }, download));
          for (const font of fonts) if (!paths.has(font)) queue.push(font);
          await Promise.all(Array.from({ length: EXAM_SHELL_CONCURRENCY }, download));
          await cache.put(EXAM_SHELL, response);
          await cache.put("/exam-shell-assets.json", manifestResponse);
          // A closed attempt can recover through the latest v1 shell. Keep older chunks while another
          // exam document may still be executing them; prune them on a later safe preparation.
          const clients = await self.clients.matchAll({ type: "window", includeUncontrolled: true });
          const otherExam = clients.some(
            (client) =>
              client.id !== event.source?.id &&
              (/^\/exam\/[^/]+$/.test(new URL(client.url).pathname) ||
                /^\/portal\/exams\/[^/]+$/.test(new URL(client.url).pathname)),
          );
          if (!otherExam) {
            for (const request of await cache.keys()) {
              const path = new URL(request.url).pathname;
              if (path.startsWith("/_next/static/") && !paths.has(path) && !fonts.has(path))
                await cache.delete(request);
            }
          }
          event.ports[0].postMessage({ ok: true });
        } catch {
          event.ports[0].postMessage({ ok: false });
        }
      })(),
    );
});

function isStaticAsset(url) {
  return (
    isExamBrandAsset(url.href) ||
    url.pathname.startsWith("/_next/static/") ||
    url.pathname.startsWith("/icons/") ||
    /\.(?:css|js|woff2?|ttf|png|jpe?g|svg|webp|avif|ico)$/.test(url.pathname)
  );
}

self.addEventListener("fetch", (event) => {
  const { request } = event;
  if (request.method !== "GET") return;

  const url = new URL(request.url);
  // อย่าแตะ cross-origin (รูป S3 presigned, ฟอนต์ Google ฯลฯ — ปล่อยให้เบราว์เซอร์จัดการ)
  if (url.origin !== self.location.origin) return;

  // เปิดหน้า: network-first → cache → หน้า offline
  // 21.2 — cache เฉพาะหน้าเช็คชื่อ (/terms/<id>/attendance...) เพื่อให้ "เปิดซ้ำตอน offline" ได้
  //        ⚠️ PDPA: หน้านี้มีรายชื่อเด็ก → ล้างตอน logout (clearOfflineData ลบ cache "maakrop-*")
  if (request.mode === "navigate") {
    const isExam = /^\/exam\/[^/]+$/.test(url.pathname) || /^\/portal\/exams\/[^/]+$/.test(url.pathname);
    const cacheable = /\/attendance(?:\/|$)/.test(url.pathname);
    event.respondWith(
      (async () => {
        try {
          const res = await fetch(request);
          // School HTML carries domain authority and must be checked online after replacement/disable.
          // Its application data uses the separately bound IndexedDB queue; never retain authenticated HTML.
          if (cacheable && res && res.ok && !res.headers.has("X-School-Domain")) {
            const cache = await caches.open(CACHE);
            cache.put(request, res.clone());
          }
          return res;
        } catch {
          const cache = await caches.open(CACHE);
          if (isExam) {
            const shell = await (await caches.open(EXAM_SHELL_CACHE)).match(EXAM_SHELL);
            if (shell) return shell;
          }
          const cached = await cache.match(request);
          return cached || (await cache.match(OFFLINE_URL)) || Response.error();
        }
      })(),
    );
    return;
  }

  // static: stale-while-revalidate
  if (isStaticAsset(url)) {
    event.respondWith(
      (async () => {
        const cache = await caches.open(CACHE);
        const cached =
          (await (await caches.open(EXAM_SHELL_CACHE)).match(request, { ignoreVary: isExamBrandAsset(url.href) })) ||
          (await cache.match(request));
        const network = fetch(request)
          .then((res) => {
            if (res && res.ok) cache.put(request, res.clone());
            return res;
          })
          .catch(() => cached);
        return cached || network;
      })(),
    );
  }
  // อื่น ๆ: ไม่ดัก (ปล่อย network ปกติ)
});
