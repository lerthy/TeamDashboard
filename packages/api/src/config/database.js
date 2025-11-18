// CRITICAL: Construct DATABASE_URL BEFORE importing PrismaClient
// Prisma validates the schema when PrismaClient is imported, so DATABASE_URL must exist
// In ES modules, imports are hoisted, so we must construct DATABASE_URL in a way that
// executes before the PrismaClient import is processed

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
    console.log('DATABASE_URL constructed from components');
  } else {
    console.error('Missing database configuration:', {
      dbHost: !!dbHost,
      dbName: !!dbName,
      dbUsername: !!dbUsername,
      dbPassword: !!dbPassword,
    });
    throw new Error('DATABASE_URL is required. Provide either DATABASE_URL or all of: DB_HOST, DB_NAME, DB_USERNAME, DB_PASSWORD');
  }
}

// Import PrismaClient after DATABASE_URL is set
// Note: In ES modules, imports are hoisted, but the code above runs during module initialization
// before the PrismaClient constructor is called
import { PrismaClient } from '@prisma/client';

const prisma = new PrismaClient({
  log: process.env.NODE_ENV === 'development' ? ['query', 'error', 'warn'] : ['error'],
});

export default prisma;

