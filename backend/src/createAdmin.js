// Production дээр анхны эзэмшигч (owner) админ үүсгэнэ. Seed ажиллуулахгүй.
// Хэрэглээ: npm run create-admin -- <email> <password> ["Нэр"]
require('./config/env');
const { sequelize, Admin } = require('./models');
const { MIN_PASSWORD } = require('./services/validate');

async function main() {
  const [email, password, name = 'Эзэмшигч'] = process.argv.slice(2);
  if (!email || !password) throw new Error('Хэрэглээ: npm run create-admin -- <email> <password> ["Нэр"]');
  if (password.length < MIN_PASSWORD || password.length > 72) throw new Error(`Нууц үг ${MIN_PASSWORD}-72 тэмдэгт байна.`);
  if (await Admin.findOne({ where: { email: email.trim().toLowerCase() } })) throw new Error(`"${email}" имэйлтэй админ аль хэдийн байна.`);
  const admin = Admin.build({ email, name, role: 'owner' });
  await admin.setPassword(password);
  await admin.save();
  console.log(`Эзэмшигч админ үүслээ: ${admin.email}`);
}

main()
  .catch((err) => {
    const noSchema = ['42P01', '42703'].includes(err.original?.code);
    console.error('Алдаа:', noSchema ? 'хүснэгтийн бүтэц бэлэн биш байна. Эхлээд npm run migrate ажиллуулна уу.' : err.message);
    process.exitCode = 1;
  })
  .finally(() => sequelize.close());
