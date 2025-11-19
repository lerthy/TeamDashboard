import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import { execSync } from 'child_process';
import routes from './routes/index.js';
import { errorHandler } from './middleware/errorHandler.js';
import { requestLogger } from './middleware/logger.js';
import prisma from './config/database.js';
import redisClient from './config/redis.js';

// Load environment variables
dotenv.config();

// Run database migrations on startup if enabled
if (process.env.RUN_MIGRATIONS_ON_STARTUP === 'true') {
  try {
    console.log('Running database migrations...');
    execSync('npx prisma migrate deploy', { stdio: 'inherit' });
    console.log('Database migrations completed successfully');
  } catch (error) {
    console.error('Failed to run database migrations:', error);
    process.exit(1);
  }
}

const app = express();
const PORT = process.env.PORT || 5002;

// Initialize Redis connection in background (non-blocking)
// Server will start immediately, Redis will connect asynchronously
const initializeRedis = async () => {
  try {
    // Give Redis a moment to connect, but don't block server startup
    setTimeout(async () => {
      try {
        await redisClient.ping();
        console.log('Redis connection verified');
      } catch (error) {
        console.warn('Redis connection not available, continuing without cache:', error.message);
      }
    }, 1000);
  } catch (error) {
    console.warn('Redis initialization error:', error.message);
  }
};

// CORS configuration
// Support multiple origins (comma-separated) or single origin
const getCorsOrigin = () => {
  const corsOrigin = process.env.CORS_ORIGIN;
  
  if (!corsOrigin || corsOrigin.trim() === '') {
    return 'http://localhost:5001';
  }
  
  // If comma-separated, return array of origins
  if (corsOrigin.includes(',')) {
    return corsOrigin.split(',').map(origin => origin.trim());
  }
  
  return corsOrigin.trim();
};

const corsOrigin = getCorsOrigin();
console.log('CORS Origin configured:', corsOrigin);

// Middleware
app.use(cors({
  origin: corsOrigin,
  credentials: true,
  methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(requestLogger);

// Routes
app.use('/api', routes);

// Root endpoint
app.get('/', (req, res) => {
  res.json({
    message: 'Team Project Dashboard API',
    version: '1.0.0',
    health: '/api/health',
  });
});

// Health check endpoint (also at root level for Docker)
app.get('/health', (req, res) => {
  res.send('API OK');
});

// 404 handler
app.use((req, res) => {
  res.status(404).json({ message: 'Route not found' });
});

// Error handler
app.use(errorHandler);

// Graceful shutdown
const shutdown = async () => {
  console.log('Shutting down gracefully...');
  await prisma.$disconnect();
  try {
    await redisClient.quit();
  } catch (err) {
    console.error('Error closing Redis connection:', err);
  }
  process.exit(0);
};

process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);

// Start server immediately (don't wait for Redis)
// Redis will connect in the background
app.listen(PORT, () => {
  console.log(`Server is running on port ${PORT}`);
  console.log(`Environment: ${process.env.NODE_ENV || 'development'}`);
  console.log(`Health check: http://localhost:${PORT}/health`);
  
  // Initialize Redis connection in background (non-blocking)
  initializeRedis();
});

