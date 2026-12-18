const { port, jwtSecret } = require('./config/env');

if (!jwtSecret) {
  console.error('JWT_SECRET тохируулаагүй байна. backend/.env файлаа шалгана уу.');
  process.exit(1);
}

const problems = require('./config/checks').productionProblems();
if (problems.length) {
  console.error(`Сервер асахгүй:\n  ${problems.join('\n  ')}`);
  process.exit(1);
}

const sequelize = require('./config/database');
const app = require('./app');

async function start() {
  await sequelize.authenticate();
  const server = app.listen(port, (err) => {
    if (err) {
      console.error('Сервер асаж чадсангүй:', err.message);
      process.exit(1);
    }
    console.log(`NandinMeat API: http://localhost:${port}`);
  });
  const stop = () => server.close(() => sequelize.close().then(() => process.exit(0)));
  process.on('SIGTERM', stop);
  process.on('SIGINT', stop);
}

start().catch((err) => {
  console.error('Өгөгдлийн сантай холбогдож чадсангүй:', err.message);
  process.exit(1);
});
