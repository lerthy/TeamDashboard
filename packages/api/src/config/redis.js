import { createClient } from 'redis';

const redisUrl = process.env.REDIS_URL || 'redis://cache:6379';

// Check if URL uses rediss:// (TLS) or if TLS is explicitly enabled
const useTLS = redisUrl.startsWith('rediss://') || process.env.REDIS_TLS === 'true';

console.log(`Redis URL: ${redisUrl.replace(/:[^:@]+@/, ':****@')} (TLS: ${useTLS})`);

const redisClient = createClient({
  url: redisUrl,
  socket: {
    tls: useTLS,
    reconnectStrategy: (retries) => {
      if (retries > 10) {
        console.error('Redis: Max reconnection attempts reached');
        return new Error('Max reconnection attempts reached');
      }
      return Math.min(retries * 100, 3000);
    },
    connectTimeout: 10000,
    // For ElastiCache with TLS, we need to accept self-signed certificates
    // ElastiCache uses self-signed certificates for encryption in transit
    rejectUnauthorized: false, // Only for ElastiCache - accepts self-signed certs
  },
});

let isConnected = false;
let connectionPromise = null;

redisClient.on('error', (err) => {
  console.error('Redis Client Error:', err);
  isConnected = false;
});

redisClient.on('connect', () => {
  console.log('Redis Client: Connecting...');
});

redisClient.on('ready', () => {
  console.log('Redis Client: Ready and connected');
  isConnected = true;
});

redisClient.on('end', () => {
  console.log('Redis Client: Connection ended');
  isConnected = false;
});

// Connect to Redis with retry logic
const connectRedis = async () => {
  if (isConnected) {
    return;
  }

  // If connection is already in progress, return that promise
  if (connectionPromise) {
    return connectionPromise;
  }

  connectionPromise = (async () => {
    const maxRetries = 5;
    let retries = 0;

    while (retries < maxRetries && !isConnected) {
    try {
        if (!redisClient.isOpen) {
      await redisClient.connect();
      isConnected = true;
          console.log('Redis Client: Successfully connected');
          connectionPromise = null;
          return;
        } else {
          isConnected = true;
          connectionPromise = null;
          return;
        }
      } catch (err) {
        retries++;
        console.error(`Redis connection attempt ${retries}/${maxRetries} failed:`, err.message);
        
        if (retries < maxRetries) {
          const delay = Math.min(1000 * retries, 5000);
          console.log(`Retrying Redis connection in ${delay}ms...`);
          await new Promise(resolve => setTimeout(resolve, delay));
        } else {
          console.error('Failed to connect to Redis after all retries');
          connectionPromise = null;
          throw err;
        }
      }
    }
  })();

  return connectionPromise;
};

// Ensure connection is established before operations
const ensureConnected = async () => {
  if (!isConnected && !redisClient.isOpen) {
    try {
      // Add timeout to prevent hanging
      const connectPromise = connectRedis();
      const timeoutPromise = new Promise((_, reject) => 
        setTimeout(() => reject(new Error('Redis connection timeout')), 5000)
      );
      await Promise.race([connectPromise, timeoutPromise]);
    } catch (err) {
      // If connection fails, don't block - operations will fail gracefully
      console.warn('Redis connection not available, operation will fail:', err.message);
      throw err;
    }
  }
};

// Wrapper methods that ensure connection with fast failure
const redisWrapper = {
  get: async (key) => {
    try {
      // Fast check - if not connected and not open, fail immediately
      if (!redisClient.isOpen && !isConnected) {
        // Try to connect with timeout, but fail fast
        try {
          await ensureConnected();
        } catch (err) {
          throw new Error('Redis not available');
        }
      }
      if (!redisClient.isOpen) {
        throw new Error('Redis not connected');
      }
      return await redisClient.get(key);
    } catch (err) {
      console.error('Redis GET error:', err.message);
      throw err;
    }
  },
  setEx: async (key, seconds, value) => {
    try {
      if (!redisClient.isOpen && !isConnected) {
        try {
          await ensureConnected();
        } catch (err) {
          throw new Error('Redis not available');
        }
      }
      if (!redisClient.isOpen) {
        throw new Error('Redis not connected');
      }
      return await redisClient.setEx(key, seconds, value);
    } catch (err) {
      console.error('Redis SETEX error:', err.message);
      throw err;
    }
  },
  del: async (key) => {
    try {
      if (!redisClient.isOpen && !isConnected) {
        try {
          await ensureConnected();
        } catch (err) {
          throw new Error('Redis not available');
        }
      }
      if (!redisClient.isOpen) {
        throw new Error('Redis not connected');
      }
      return await redisClient.del(key);
    } catch (err) {
      console.error('Redis DEL error:', err.message);
      throw err;
    }
  },
  ping: async () => {
    try {
      if (!redisClient.isOpen && !isConnected) {
        try {
          await ensureConnected();
        } catch (err) {
          throw new Error('Redis not available');
        }
      }
      if (!redisClient.isOpen) {
        throw new Error('Redis not connected');
      }
      return await redisClient.ping();
    } catch (err) {
      console.error('Redis PING error:', err.message);
      throw err;
    }
  },
  quit: async () => {
    if (redisClient.isOpen) {
      await redisClient.quit();
    }
    isConnected = false;
  },
};

// Initialize connection
connectRedis().catch((err) => {
  console.error('Initial Redis connection failed:', err);
  // Don't exit - allow server to start without Redis (graceful degradation)
});

export default redisWrapper;

