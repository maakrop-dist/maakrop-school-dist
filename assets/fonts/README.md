# ฟอนต์เอกสารราชการ (Part 15.2e)

วางไฟล์ฟอนต์ **TH Sarabun New** (ฟอนต์มาตรฐานหนังสือราชการไทย · มติ ครม. 13 ฟอนต์แห่งชาติ) ที่โฟลเดอร์นี้:

```
assets/fonts/THSarabunNew.ttf        # Regular
assets/fonts/THSarabunNew-Bold.ttf   # Bold
```

- `lib/export/render-pdf.ts` อ่านไฟล์เหล่านี้ผ่าน `fs` (path absolute) แล้ว **subset-embed** ลง PDF → ภาษาไทยแสดงถูกต้องแน่นอนแม้เครื่องปลายทางไม่มีฟอนต์
- `next.config.ts` `outputFileTracingIncludes` รวมไฟล์เหล่านี้เข้า bundle ของ route `/api/export/**` (กัน ENOENT บน Vercel)
- DOCX (`render-docx.ts`) อ้างชื่อฟอนต์ `"TH Sarabun New"` เท่านั้น (ฝังไม่ได้) → เครื่องเปิดต้องติดตั้งฟอนต์

> ฟอนต์ตระกูล TH Sarabun เป็นฟอนต์แห่งชาติ เผยแพร่ให้ใช้และฝังในเอกสารได้โดยไม่มีค่าลิขสิทธิ์
> ตรวจ render: `npx tsx scripts/verify-doc-render.ts`
