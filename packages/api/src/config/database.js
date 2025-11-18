import { PrismaClient } from '@prisma/client';

// Construct DATABASE_URL from components if not provided
if (!process.env.DATABASE_URL) {
  const dbHost = process.env.DB_HOST;
  const dbPort = process.env.DB_PORT || '5432';
  const dbName = process.env.DB_NAME;
  const dbUsername = process.env.DB_USERNAME;
  const dbPassword = process.env.DB_PASSWORD;

  if (dbHost && dbName && dbUsername && dbPassword) {
    // URL encode the password to handle special characters
    const encodedPassword = encodeURIComponent(dbPassword);
    process.env.DATABASE_URL = `postgresql://${dbUsername}:${encodedPassword}@${dbHost}:${dbPort}/${dbName}`;
  }
}

const prisma = new PrismaClient({
  log: process.env.NODE_ENV === 'development' ? ['query', 'error', 'warn'] : ['error'],
});

export default prisma;

