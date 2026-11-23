#!/usr/bin/env node
/**
 * Part 98 — Idempotent Self-Hosted PostgreSQL Migration Runner (No Docker Required)
 * -----------------------------------------------------------------------------
 * Works identically on Vercel (`buildCommand`) and School Node.js Servers.
 * Reads `drizzle/meta/_journal.json`, tracks applied tags in `drizzle.__drizzle_migrations`,
 * and executes each pending SQL migration inside a transaction.
 *
 * Env: `DATABASE_URL_UNPOOLED` (preferred for DDL) or `DATABASE_URL_SERVICE` or `DATABASE_URL`.
 */
import { createHash } from "node:crypto";
import { readFileSync, existsSync } from "node:fs";
import { join, resolve } from "node:path";
import pg from "pg";

const { Client } = pg;

const rootDir = resolve(process.cwd());
const drizzleDir = join(rootDir, "drizzle");
const journalPath = join(drizzleDir, "meta", "_journal.json");
const isOptional = process.argv.includes("--optional");
const MIGRATION_ADVISORY_LOCK_KEY = 88981109;

const connectionString = (
  process.env.DATABASE_URL_UNPOOLED ||
  process.env.DATABASE_URL_SERVICE ||
  process.env.DATABASE_URL ||
  ""
).trim();

if (!connectionString) {
  if (isOptional) {
    console.log("[migrate] DATABASE_URL is not set yet — skipping auto-migration (will run automatically when /setup opens).");
    process.exit(0);
  }
  console.error("[migrate] Missing DATABASE_URL / DATABASE_URL_UNPOOLED.");
  process.exit(1);
}

if (!existsSync(journalPath)) {
  console.error(`[migrate] Drizzle journal not found at ${journalPath}`);
  process.exit(1);
}

const journal = JSON.parse(readFileSync(journalPath, "utf8"));
const entries = Array.isArray(journal.entries) ? journal.entries : [];

const client = new Client({ connectionString });
await client.connect();

try {
  await client.query(`SELECT pg_advisory_lock($1)`, [MIGRATION_ADVISORY_LOCK_KEY]);
  await client.query(`CREATE SCHEMA IF NOT EXISTS "drizzle"`);
  await client.query(`
    CREATE TABLE IF NOT EXISTS "drizzle"."__drizzle_migrations" (
      id SERIAL PRIMARY KEY,
      hash text NOT NULL,
      created_at bigint
    )
  `);

  const appliedRes = await client.query(`SELECT hash FROM "drizzle"."__drizzle_migrations"`);
  const appliedHashes = new Set(appliedRes.rows.map((r) => String(r.hash)));

  let appliedCount = 0;
  for (const entry of entries) {
    const sqlPath = join(drizzleDir, `${entry.tag}.sql`);
    if (!existsSync(sqlPath)) continue;
    const sqlText = readFileSync(sqlPath, "utf8");
    const contentHash = createHash("sha256").update(sqlText).digest("hex");
    const tagHash = createHash("sha256").update(`tag:${entry.tag}`).digest("hex");
    if (appliedHashes.has(contentHash) || appliedHashes.has(tagHash)) continue;

    console.log(`[migrate] Applying ${entry.tag}...`);
    const statements = sqlText
      .split("--> statement-breakpoint")
      .map((s) => s.trim())
      .filter(Boolean);

    await client.query("BEGIN");
    try {
      for (const stmt of statements) {
        await client.query(stmt);
      }
      await client.query(`INSERT INTO "drizzle"."__drizzle_migrations" (hash, created_at) VALUES ($1, $2)`, [
        tagHash,
        Number(entry.when) || Date.now(),
      ]);
      await client.query("COMMIT");
      appliedHashes.add(tagHash);
      appliedHashes.add(contentHash);
      appliedCount++;
    } catch (err) {
      await client.query("ROLLBACK");
      console.error(`[migrate] Failed on ${entry.tag}:`, err instanceof Error ? err.message : String(err));
      process.exit(1);
    }
  }

  console.log(`[migrate] Complete — ${appliedCount} new migration(s) applied (${appliedHashes.size} total).`);
} finally {
  await client.query(`SELECT pg_advisory_unlock($1)`, [MIGRATION_ADVISORY_LOCK_KEY]).catch(() => {});
  await client.end();
}
