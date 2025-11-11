import prisma from '../config/database.js';
import redisClient from '../config/redis.js';

export const createTask = async (req, res, next) => {
  try {
    const { id: projectId } = req.params;
    const { title, description, status, assigneeId } = req.body;
    const userId = req.user.id;

    if (!title) {
      return res.status(400).json({ message: 'Task title is required' });
    }

    // Verify user has access to the project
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
    });

    if (!project) {
      return res.status(404).json({ message: 'Project not found or you do not have permission' });
    }

    const task = await prisma.task.create({
      data: {
        title,
        description,
        status: status || 'pending',
        assigneeId,
        projectId,
      },
    });

    // Invalidate project cache
    try {
      const cacheKey = `projects:user:${userId}`;
      await redisClient.del(cacheKey);
    } catch (redisError) {
      console.error('Redis cache invalidation error:', redisError);
    }

    res.status(201).json({ task });
  } catch (error) {
    next(error);
  }
};

export const updateTask = async (req, res, next) => {
  try {
    const taskId = req.params.id;
    const { title, description, status, assigneeId } = req.body;
    const userId = req.user.id;

    // Verify user has access to the project
    const task = await prisma.task.findUnique({
      where: { id: taskId },
      include: {
        project: {
          select: {
            id: true,
            ownerId: true,
            members: {
              select: {
                userId: true,
              },
            },
          },
        },
      },
    });

    if (!task) {
      return res.status(404).json({ message: 'Task not found' });
    }

    const hasAccess =
      task.project.ownerId === userId ||
      task.project.members.some((m) => m.userId === userId);

    if (!hasAccess) {
      return res.status(403).json({ message: 'You do not have permission to update this task' });
    }

    const updatedTask = await prisma.task.update({
      where: { id: taskId },
      data: {
        ...(title && { title }),
        ...(description !== undefined && { description }),
        ...(status && { status }),
        ...(assigneeId !== undefined && { assigneeId }),
      },
    });

    // Invalidate project cache
    try {
      const cacheKey = `projects:user:${userId}`;
      await redisClient.del(cacheKey);
    } catch (redisError) {
      console.error('Redis cache invalidation error:', redisError);
    }

    res.json({ task: updatedTask });
  } catch (error) {
    next(error);
  }
};

export const deleteTask = async (req, res, next) => {
  try {
    const taskId = req.params.id;
    const userId = req.user.id;

    // Verify user has access to the project
    const task = await prisma.task.findUnique({
      where: { id: taskId },
      include: {
        project: {
          select: {
            id: true,
            ownerId: true,
            members: {
              select: {
                userId: true,
              },
            },
          },
        },
      },
    });

    if (!task) {
      return res.status(404).json({ message: 'Task not found' });
    }

    const hasAccess =
      task.project.ownerId === userId ||
      task.project.members.some((m) => m.userId === userId);

    if (!hasAccess) {
      return res.status(403).json({ message: 'You do not have permission to delete this task' });
    }

    await prisma.task.delete({
      where: { id: taskId },
    });

    // Invalidate project cache
    try {
      const cacheKey = `projects:user:${userId}`;
      await redisClient.del(cacheKey);
    } catch (redisError) {
      console.error('Redis cache invalidation error:', redisError);
    }

    res.json({ message: 'Task deleted successfully' });
  } catch (error) {
    next(error);
  }
};

