import express from 'express';
import authRoutes from './authRoutes.js';
import projectRoutes from './projectRoutes.js';
import { createTask, updateTask, deleteTask } from '../controllers/taskController.js';
import {
  getProjectTeamMembers,
  getAllTeamMembers,
  addTeamMember,
  removeTeamMember,
} from '../controllers/teamController.js';
import { searchUsers } from '../controllers/userController.js';
import { authenticate } from '../middleware/auth.js';

const router = express.Router();

// Health check
router.get('/health', (req, res) => {
  res.send('API OK');
});

// Test connections endpoint (for debugging)
router.get('/test-connections', async (req, res) => {
  const results = {
    database: { connected: false, error: null },
    redis: { connected: false, error: null },
    timestamp: new Date().toISOString()
  };

  // Test database connection with timeout
  try {
    const prisma = (await import('../config/database.js')).default;
    const dbPromise = prisma.$queryRaw`SELECT 1`;
    const timeoutPromise = new Promise((_, reject) => 
      setTimeout(() => reject(new Error('Database connection timeout (5s)')), 5000)
    );
    await Promise.race([dbPromise, timeoutPromise]);
    results.database.connected = true;
  } catch (error) {
    results.database.error = error.message;
    console.error('Database connection test failed:', error);
  }

  // Test Redis connection with timeout
  try {
    const redisClient = (await import('../config/redis.js')).default;
    const redisPromise = redisClient.ping();
    const timeoutPromise = new Promise((_, reject) => 
      setTimeout(() => reject(new Error('Redis connection timeout (3s)')), 3000)
    );
    const pingResult = await Promise.race([redisPromise, timeoutPromise]);
    results.redis.connected = pingResult === 'PONG';
  } catch (error) {
    results.redis.error = error.message;
    console.error('Redis connection test failed:', error);
  }

  res.json(results);
});

// Auth routes
router.use('/auth', authRoutes);

// Project routes
router.use('/projects', projectRoutes);

// Task routes (nested under projects)
router.post('/projects/:id/tasks', authenticate, createTask);
router.get('/projects/:id/tasks', authenticate, async (req, res, next) => {
  // Get tasks for a project
  try {
    const { id: projectId } = req.params;
    const userId = req.user.id;
    const prisma = (await import('../config/database.js')).default;
    
    const project = await prisma.project.findFirst({
      where: {
        id: projectId,
        OR: [
          { ownerId: userId },
          {
            members: {
              some: {
                userId: userId,
              },
            },
          },
        ],
      },
      include: {
        tasks: {
          orderBy: {
            createdAt: 'desc',
          },
        },
      },
    });

    if (!project) {
      return res.status(404).json({ message: 'Project not found' });
    }

    res.json({ tasks: project.tasks });
  } catch (error) {
    next(error);
  }
});

// Task update/delete routes - support both formats
router.patch('/tasks/:id', authenticate, updateTask);
router.put('/tasks/:id', authenticate, updateTask); // Support PUT for compatibility
router.put('/projects/:projectId/tasks/:taskId', authenticate, (req, res, next) => {
  // Map taskId to id for controller compatibility
  req.params.id = req.params.taskId;
  return updateTask(req, res, next);
});
router.delete('/tasks/:id', authenticate, deleteTask);
router.delete('/projects/:projectId/tasks/:taskId', authenticate, (req, res, next) => {
  // Map taskId to id for controller compatibility
  req.params.id = req.params.taskId;
  return deleteTask(req, res, next);
});

// User routes
router.get('/users', authenticate, searchUsers);

// Team routes
router.get('/team', authenticate, getAllTeamMembers);
router.get('/projects/:id/team', authenticate, getProjectTeamMembers);
router.post('/projects/:id/team', authenticate, addTeamMember);
router.delete('/projects/:id/team/:userId', authenticate, removeTeamMember);

export default router;

