# Maakrop Self-Hosted School Edition

## ข้อมูลสถานศึกษาผู้ติดตั้ง (กรอกหลัง Fork ก่อน Deploy บน Vercel)

> **สำคัญมากสำหรับผู้โฮสต์บน Vercel:** หลังกด **Fork** เข้าบัญชี GitHub ของโรงเรียนแล้ว ให้กดปุ่มรูปดินสอ (**Edit this file**) ที่มุมขวาบนของไฟล์ `README.md` นี้ กรอกชื่อโรงเรียนลงในช่องด้านล่าง แล้วกด **Commit changes** 1 ครั้ง เพื่อให้มีประวัติ Commit แรกเป็นชื่อบัญชี GitHub ของโรงเรียนเอง *(Vercel จะไม่อนุญาตให้ Deploy หาก Commit ล่าสุดยังเป็นชื่อผู้พัฒนาต้นทาง และหลังจากนั้นเวลาอัปเดตใหม่คุณแค่กด **Sync fork** บน GitHub ได้เลย)*

- **ชื่อสถานศึกษา:** `(กรอกชื่อโรงเรียนที่นี่)`
- **โดเมนเว็บไซต์:** `(เช่น https://maakrop.school.ac.th)`
- **วันที่เริ่มติดตั้ง:** `(เช่น 23 พ.ย. 2569)`

---

## คู่มือการติดตั้งและอัปเดต Maakrop Self-Hosted School Edition (ไม่ต้องใช้ Docker)

คู่มือนี้อธิบายวิธีติดตั้ง **Maakrop Self-Hosted School Edition** ทั้งบน **Vercel** และบน **เซิร์ฟเวอร์โรงเรียน (Windows / Linux)** โดยไม่ต้องใช้ Docker พร้อมวิธีตั้งค่าเริ่มต้นอัตโนมัติและวิธีอัปเดตเวอร์ชันใหม่โดยไม่ต้องโฮสต์ใหม่

---

## 1. ตัวแปรเริ่มต้นที่ต้องใช้ (5 ค่าหลัก)

> **หมายเหตุ:** ตัวชุดติดตั้ง Self-Hosted Release ถูกฝังโหมด `self_hosted` มาในระดับโค้ดที่ build แล้วโดยอัตโนมัติ โรงเรียนจึง **ไม่จำเป็นต้องตั้ง `MAAKROP_EDITION`** ในไฟล์ `.env` และไม่สามารถปิดโหมด Self-Hosted ผ่าน `.env` ได้

| ตัวแปร | คำอธิบาย |
| :--- | :--- |
| `DATABASE_URL` | Connection String แบบ Pooled ของ role `app_rls` (ใช้รันแอปหลักภายใต้ RLS) |
| `DATABASE_URL_SERVICE` | Connection String แบบ Pooled ของ role `maakrop_service` (ใช้กับงานระบบและ `/setup`) |
| `DATABASE_URL_UNPOOLED` | Connection String ต้นฉบับแบบ Direct/Unpooled ของ `neondb_owner` (ใช้สร้าง/อัปเดตตารางอัตโนมัติตอน Deploy) |
| `NEXT_PUBLIC_APP_URL` | URL หลักของโรงเรียน เช่น `https://maakrop.school.ac.th` หรือ URL ที่ได้จาก Vercel (ไม่มี `/` ท้าย · *ใส่ทีหลังได้หลัง Deploy ครั้งแรก แต่ต้องใส่ให้ตรงแล้วกด Redeploy ก่อนจึงจะล็อกอินได้*) |
| `MAAKROP_MASTER_KEY` | กุญแจสุ่มยาวอย่างน้อย 32 ตัวอักษร (64 hex chars · สุ่มได้ในหน้า `GUIDE.html`) ใช้เข้ารหัสคีย์ทั้งหมดในฐานข้อมูล *(ระบบสร้าง `BETTER_AUTH_SECRET` อัตโนมัติจากค่านี้)* |

> **ก่อนเริ่ม Deploy (สำคัญมาก):** ให้สร้าง role `app_rls` และ `maakrop_service` ในฐานข้อมูลก่อน โดยเปิด **Postgres database → SQL Editor → กด `+`** ใน Neon แล้ววางคำสั่งจากไฟล์ [`scripts/init-self-hosted-db-roles.sql`](scripts/init-self-hosted-db-roles.sql) (เปลี่ยนรหัสผ่าน 2 จุดแล้วกด Run) — ดูวิธีจับมือทำอย่างละเอียดพร้อมปุ่มคัดลอกใน **`GUIDE.html`** บทที่ 2!

> **คีย์บริการภายนอกอื่น ๆ (Storage S3/R2, Resend Email, AI Gemini/OpenAI/Anthropic, Google OAuth, Ably, Mapbox):**
> ไม่จำเป็นต้องกรอกใน `.env` — สามารถใส่ เปิด–ปิด และดูวิธีขอคีย์ทีละขั้นตอนได้จากหน้า **`/setup`** หลังเปิดเว็บ (และกลับมาแก้ไขภายหลังได้ทุกเมื่อโดย System Admin)

---

## 2. วิธีติดตั้งแบบที่ 1 — โฮสต์บนเซิร์ฟเวอร์โรงเรียน (Windows / Linux / macOS / ARM64 หรือ Docker)

**สิ่งที่ต้องมี:** Node.js 20+ (หรือ Docker) และ PostgreSQL 15+ (หรือ Neon / Supabase)

### แบบไม่ใช้ Docker (Node.js โดยตรง):
1. Clone หรือดาวน์โหลด Repository ชุดติดตั้งลงในโฟลเดอร์ (เช่น `C:\maakrop` หรือ `/opt/maakrop`)
2. (กรณีฐานข้อมูล Postgres ใหม่) รัน `scripts/init-self-hosted-db-roles.sql` เพื่อสร้าง role `app_rls` และ `maakrop_service`
3. รันตัวช่วยตั้งค่าเริ่มต้น (ระบบจะดาวน์โหลดและตรวจสอบลายเซ็น Ed25519 + SHA-256 ของชุดรันไทม์พร้อม `node_modules` และปรับ native binary ให้ตรงกับ OS/CPU ของเครื่องโดยอัตโนมัติ — ไม่ต้องรัน `npm install` เอง):
   ```bash
   npm run setup
   ```
   สคริปต์จะสร้างไฟล์ `.env`, สุ่ม `MAAKROP_MASTER_KEY` และ `MAAKROP_SETUP_TOKEN` และรัน Database Migration ให้โดยอัตโนมัติ
4. เริ่มรันเซิร์ฟเวอร์:
   ```bash
   npm start
   # หรือรันถาวรด้วย PM2:
   pm2 start server.js --name maakrop
   ```

### แบบใช้ Docker / Coolify / Railway / Render / Fly.io:
- Repository มี **`Dockerfile`** และ **`docker-compose.yml`** พร้อมใช้งานทันที (รองรับทั้ง `linux/amd64` และ `linux/arm64`) — เพียงวางไฟล์ `.env` แล้วรัน `docker compose up -d --build` หรือเชื่อมต่อ Repo บน Railway / Render / Coolify ได้เลย

5. เปิดเบราว์เซอร์ไปที่หน้าเว็บโรงเรียน (`https://your-school-domain` หรือ `http://localhost:3000`) — **ระบบจะพาเข้าสู่หน้าตั้งค่าเริ่มต้นให้อัตโนมัติทันที** → ยอมรับเงื่อนไข → วาง **License Key** ที่ได้รับจากทีมงาน → ตั้งค่าโรงเรียน หน้าแรก บัญชีแอดมินคนแรก และคีย์ที่ต้องการ (สามารถเลือก **Local Disk Storage** เพื่อเก็บไฟล์บนเครื่องโรงเรียนได้ทันทีโดยไม่ต้องสมัคร S3)

---

## 3. วิธีติดตั้งแบบที่ 2 — โฮสต์บน Vercel (แนะนำสำหรับโรงเรียนที่ไม่มีเครื่องเซิร์ฟเวอร์)

1. กด **Fork** Repository ชุดติดตั้ง (`maakrop-school-dist`) เข้าสู่บัญชี GitHub ของโรงเรียน *(แนะนำให้ตั้งเป็น Private หรือจะใช้เป็น Public Fork ก็ปลอดภัยเพราะระบบต้องใช้ License Key ที่ลงนาม Ed25519 จึงจะติดตั้งและใช้งานได้)*
2. **สร้าง Commit แรกในชื่อบัญชีโรงเรียน (สำคัญมาก):** เปิดไฟล์ `README.md` ใน Repo ที่เพิ่ง Fork → กดปุ่มรูปดินสอ (**Edit this file**) → กรอก **ชื่อสถานศึกษา** ลงในแบบฟอร์มด้านบนสุดของไฟล์ → กด **Commit changes** *(ป้องกัน Vercel บล็อกการ Deploy เนื่องจาก Commit ล่าสุดไม่ใช่ชื่อเจ้าของบัญชี GitHub)*
3. Import โปรเจกต์ที่ Fork ไว้เข้า Vercel *(ข้อดีของ Fork: เมื่อมีอัปเดตใหม่ แค่กดปุ่ม **Sync fork** บน GitHub → Vercel จะ Deploy อัปเดตให้อัตโนมัติ)*
4. เชื่อมฐานข้อมูล PostgreSQL (เช่น Neon หรือ Supabase)
5. ตั้งค่า Environment Variables 4 ค่าหลักใน Vercel (`DATABASE_URL`, `DATABASE_URL_SERVICE`, `NEXT_PUBLIC_APP_URL`, `MAAKROP_MASTER_KEY`) *(ชุด Release ล็อกโหมด `self_hosted` ในตัวแล้ว ไม่ต้องใส่ `MAAKROP_EDITION`)*
6. กดปุ่ม **Deploy** ได้เลย — **Vercel จะรันสร้างตารางฐานข้อมูลให้อัตโนมัติระหว่าง Deploy** (ไม่ต้องรันคำสั่งใด ๆ บนเครื่องโรงเรียนเอง!)
7. หลัง Deploy เสร็จ แค่เปิดหน้าเว็บโรงเรียน (`https://your-school-domain`) — **ระบบจะพาเข้าสู่หน้าตั้งค่าเริ่มต้นให้อัตโนมัติ** (แนะนำตั้ง **Cloudflare R2** ฟรี 10 GB หรือ **AWS S3** ซึ่งเป็นระบบเดียวกับ Maakrop Cloud สำหรับเก็บรูปนักเรียนและไฟล์)

---

## 4. การกลับมาตั้งค่าและจัดการคีย์ภายหลัง (`/admin/system` และ `/setup`)

- หลังตั้งค่าครั้งแรกเสร็จแล้ว หน้าตั้งค่าจะถูกล็อกไม่ให้บุคคลทั่วไปเข้าถึง เฉพาะผู้ดูแลระบบ (`platform_admin`) ที่ล็อกอินแล้วเท่านั้นที่สามารถกลับมาแก้ไขได้ที่เมนู **ผู้ดูแลระบบ (`/admin/system`)** หรือหน้า **`/setup`** เพื่อ:
  - ใส่หรือเปลี่ยนคีย์บริการเสริม (Storage, Email, AI, Google OAuth, Ably, Mapbox) พร้อมคู่มือวิธีขอคีย์
  - **เปิด–ปิดการใช้งานแต่ละคีย์ได้ทันที** โดยไม่ต้องลบคีย์ที่บันทึกไว้
  - เปลี่ยนหน้าแรกของโรงเรียน (`login_only` / `school_template` / `custom_html`) และเปิด–ปิดการสมัครสมาชิกเอง
  - แก้ไขและเผยแพร่นโยบาย PDPA / เงื่อนไขการใช้งาน / คุกกี้ของโรงเรียนได้ที่ **`/admin/legal`**
  - ตรวจสอบหน้า **ความโปร่งใสข้อมูล (Privacy Log)** เพื่อยืนยันว่าผู้พัฒนาไม่ได้เข้าถึงข้อมูลฐานข้อมูลของโรงเรียน

---

## 5. วิธีอัปเดตเวอร์ชันในอนาคตโดยไม่ต้องโฮสต์ใหม่

- **บน Vercel (แนะนำแบบ Fork):** เปิดหน้า Fork ของโรงเรียนบน GitHub → กด **Sync fork → Update branch** → Vercel จะ Deploy เวอร์ชันใหม่ทับโดเมนเดิมอัตโนมัติ (ข้อมูลในฐานข้อมูลและไฟล์ใน R2/S3 อยู่ครบ 100%)
- **บนเซิร์ฟเวอร์โรงเรียน (Node.js):** ดึงโค้ดเวอร์ชันล่าสุดแล้วรันคำสั่งเดียว:
  ```bash
  git pull
  npm run update
  pm2 reload maakrop
  ```
  *(หรือกรณีเซิร์ฟเวอร์ออฟไลน์ รัน `node scripts/update-self-hosted.mjs --from ./maakrop-release-vX.Y.Z`)*
  ไฟล์ `.env`, โฟลเดอร์ `storage/` และฐานข้อมูลเดิมจะถูกเก็บไว้ครบถ้วน 100%

---

## 6. คู่มือฉบับเต็มและช่องทางติดต่อฝ่ายสนับสนุน

- เปิดไฟล์ **`GUIDE.html`** ในโฟลเดอร์นี้ด้วยเบราว์เซอร์เพื่ออ่านคู่มือภาพประกอบฉบับเต็ม (6 บท ตั้งแต่ติดตั้ง ตั้งค่า คีย์บริการเสริม 9 บริการ การเริ่มใช้งานสำหรับงานทะเบียน ไปจนถึงวิธีแก้ปัญหา)
- ศูนย์ช่วยเหลือออนไลน์: https://maakrop.com/help
- ฝ่ายสนับสนุน: `support@maakrop.com`
