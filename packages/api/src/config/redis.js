import { createClient } from 'redis';

const redisUrl = process.env.REDIS_URL || 'redis://cache:6379';
const redisClient = createClient({
  url: redisUrl,
});

redisClient.on('error', (err) => {
  console.error('Redis Client Error:', err);
});

redisClient.on('connect', () => {
  console.log('Redis Client Connected');
});

// Connect to Redis
let isConnected = false;

const connectRedis = async () => {
  if (!isConnected) {
    try {
      await redisClient.connect();
      isConnected = true;
      console.log('Redis Client Connected');
    } catch (err) {
      console.error('Failed to connect to Redis:', err);
    }
  }
};

connectRedis();

export default redisClient;

