// E2E тестэд жинхэнэ backend-ийг өөрийн сан, порт, зургийн хавтастай асаана.
// nandin_delivery-д хэзээ ч хүрэхгүй: nandin_delivery_e2e-ээс өөр санд ажиллахгүй.
// Postgres-ийн хэрэглэгч, нууц үгийг backend/.env-ээс уншина.
const crypto = require("crypto");
const fs = require("fs");
const os = require("os");
const path = require("path");

const DB = "nandin_delivery_e2e";
process.env.DB_NAME = DB;
process.env.PORT = "4301";
process.env.CORS_ORIGIN = "http://localhost:3301";
process.env.TRUST_PROXY = "0";
process.env.NODE_ENV = "test";
process.env.QPAY_MODE = "mock";
process.env.SMS_MODE = "mock";
process.env.UPLOAD_DIR = path.join(os.tmpdir(), "nandin-e2e-uploads");
process.env.JWT_SECRET = crypto.randomBytes(32).toString("hex");

const backend = path.join(__dirname, "..", "..", "backend", "src");
const createDatabase = require(path.join(backend, "createDb"));
const db = require(path.join(backend, "models"));
const migrate = require(path.join(backend, "migrate"));
const seed = require(path.join(backend, "seed"));

const need = (name) => {
  const v = process.env[name];
  if (!v) throw new Error(`${name} is not set (playwright.config.ts sets it)`);
  return v;
};

(async () => {
  if (db.sequelize.config.database !== DB) throw new Error(`E2E backend only runs on ${DB}`);
  fs.rmSync(process.env.UPLOAD_DIR, { recursive: true, force: true });
  await createDatabase(DB);
  await migrate({ force: true });
  await db.sequelize.transaction((t) => seed(t, { admin: false }));
  for (const [email, name, role, password] of [
    ["owner@e2e.mn", "Тест Эзэмшигч", "owner", need("E2E_ADMIN_PASSWORD")],
    ["staff@e2e.mn", "Тест Ажилтан", "staff", need("E2E_STAFF_PASSWORD")],
  ]) {
    const a = db.Admin.build({ email, name, role });
    await a.setPassword(password);
    await a.save();
  }
  // Тест хэдэн цагт ч ажиллах ёстой: ажлын цагийг бүтэн өдөр болгоно
  await db.Setting.update({ openHour: 0, closeHour: 24 }, { where: { id: 1 } });
  require(path.join(backend, "index.js"));
})().catch((err) => {
  console.error("E2E backend failed to start:", err.message);
  process.exit(1);
});
