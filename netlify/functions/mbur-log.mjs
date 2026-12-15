
import { getStore } from "@netlify/blobs";

const STORE_NAME = "mbur-bot-logs";
const ALLOWED_CATEGORIES = new Set(["pagi", "malam"]);

function jsonResponse(data, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: {
      "Content-Type": "application/json; charset=utf-8",
      "Cache-Control": "no-store",
    },
  });
}

function isValidDate(value) {
  if (typeof value !== "string" ||
      !/^\d{4}-\d{2}-\d{2}$/.test(value)) {
    return false;
  }

  try {
    return new Date(`${value}T00:00:00.000Z`)
      .toISOString()
      .slice(0, 10) === value;
  } catch {
    return false;
  }
}

function getLogStore() {
  // Gunakan region Singapura dan pertahankan region
  // yang sama untuk semua operasi pada store ini.
  return getStore(STORE_NAME, {
    region: "ap-southeast-1",
  });
}

export default async function handler(req) {
  try {
    // GET: membaca catatan yang akan ditampilkan di website.
    if (req.method === "GET") {
      const url = new URL(req.url);
      const date = url.searchParams.get("date");
      const category = url.searchParams.get("category");

      if (!isValidDate(date) ||
          !ALLOWED_CATEGORIES.has(category)) {
        return jsonResponse({
          ok: false,
          error: "Tanggal atau kategori tidak valid.",
        }, 400);
      }

      const key = `logs/${date}/${category}.json`;
      const log = await getLogStore().get(key, {
        type: "json",
      });

      return jsonResponse({
        ok: true,
        log: log ?? null,
      });
    }

    // POST: hanya K12 dengan token rahasia yang boleh menulis.
    if (req.method === "POST") {
      const expectedToken = process.env.MBUR_BOT_TOKEN;

      if (!expectedToken) {
        console.error("MBUR_BOT_TOKEN belum dikonfigurasi.");
        return jsonResponse({
          ok: false,
          error: "Konfigurasi server belum lengkap.",
        }, 500);
      }

      const authorization =
        req.headers.get("authorization") || "";

      const match = /^Bearer\s+(.+)$/i.exec(authorization);
      const suppliedToken = match?.[1]?.trim();

      if (!suppliedToken || suppliedToken !== expectedToken) {
        return jsonResponse({
          ok: false,
          error: "Akses ditolak.",
        }, 401);
      }

      let body;

      try {
        body = await req.json();
      } catch {
        return jsonResponse({
          ok: false,
          error: "Format JSON tidak valid.",
        }, 400);
      }

      if (!body ||
          typeof body !== "object" ||
          Array.isArray(body)) {
        return jsonResponse({
          ok: false,
          error: "Data harus berupa objek JSON.",
        }, 400);
      }

      const { date, category, title, content } = body;

      if (!isValidDate(date) ||
          !ALLOWED_CATEGORIES.has(category)) {
        return jsonResponse({
          ok: false,
          error: "Tanggal atau kategori tidak valid.",
        }, 400);
      }

      if (typeof title !== "string" ||
          !title.trim() ||
          title.trim().length > 200 ||
          typeof content !== "string" ||
          !content.trim() ||
          content.length > 50000) {
        return jsonResponse({
          ok: false,
          error: "Judul atau isi catatan tidak valid.",
        }, 400);
      }

      const log = {
        date,
        category,
        title: title.trim(),
        content: content.trim(),
        updatedAt: new Date().toISOString(),
      };

      const key = `logs/${date}/${category}.json`;

      await getLogStore().setJSON(key, log);

      return jsonResponse({
        ok: true,
        message: "Catatan berhasil disimpan.",
        date,
        category,
      });
    }

    return jsonResponse({
      ok: false,
      error: "Metode tidak didukung.",
    }, 405);
  } catch (error) {
    console.error("mbur-log error:", error);

    return jsonResponse({
      ok: false,
      error: "Terjadi kesalahan pada server.",
    }, 500);
  }
}
