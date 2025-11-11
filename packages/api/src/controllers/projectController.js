import prisma from '../config/database.js';
import redisClient from '../config/redis.js';

const CACHE_TTL = 300; // 5 minutes

export const getAllProjects = async (req, res, next) => {
  try {
    const userId = req.user.id;
    const cacheKey = `projects:user:${userId}`;

    // Try to get from cache
    try {
      const cached = await redisClient.get(cacheKey);
      if (cached) {
        console.log('Cache hit for projects list');
        return res.json(JSON.parse(cached));
      }
    } catch (redisError) {
      console.error('Redis error:', redisError);
      // Continue without cache
    }

    // Get projects from database
    const projects = await prisma.project.findMany({
      where: {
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
        owner: {
          select: {
            id: true,
            name: true,
            email: true,
          },
        },
        members: {
          include: {
            user: {
              select: {
                id: true,
                name: true,
                email: true,
              },
            },
          },
        },
        tasks: {
          select: {
            id: true,
            title: true,
            status: true,
          },
        },
        _count: {
          select: {
            tasks: true,
          },
        },
      },
      orderBy: {
        updatedAt: 'desc',
      },
    });

    const response = { projects };

    // Cache the result
    try {
      await redisClient.setEx(cacheKey, CACHE_TTL, JSON.stringify(response));
      console.log('Cached projects list');
    } catch (redisError) {
      console.error('Redis cache error:', redisError);
    }

    res.json(response);
  } catch (error) {
    next(error);
  }
};

export const getProjectById = async (req, res, next) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    const project = await prisma.project.findFirst({
      where: {
        id,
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
        owner: {
          select: {
            id: true,
            name: true,
            email: true,
          },
        },
        members: {
          include: {
            user: {
              select: {
                id: true,
                name: true,
                email: true,
              },
            },
          },
        },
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

    res.json({ project });
  } catch (error) {
    next(error);
  }
};

export const createProject = async (req, res, next) => {
  try {
    const { name, description } = req.body;
    const userId = req.user.id;

    if (!name) {
      return res.status(400).json({ message: 'Project name is required' });
    }

    const project = await prisma.project.create({
      data: {
        name,
        description,
        ownerId: userId,
        members: {
          create: {
            userId: userId,
            role: 'owner',
          },
        },
      },
      include: {
        owner: {
          select: {
            id: true,
            name: true,
            email: true,
          },
        },
        members: {
          include: {
            user: {
              select: {
                id: true,
                name: true,
                email: true,
              },
            },
          },
        },
        tasks: true,
      },
    });

    // Invalidate cache
    try {
      const cacheKey = `projects:user:${userId}`;
      await redisClient.del(cacheKey);
    } catch (redisError) {
      console.error('Redis cache invalidation error:', redisError);
    }

    res.status(201).json({ project });
  } catch (error) {
    next(error);
  }
};

export const deleteProject = async (req, res, next) => {
  try {
    const { id } = req.params;
    const userId = req.user.id;

    // Check if user is the owner
    const project = await prisma.project.findFirst({
      where: {
        id,
        ownerId: userId,
      },
    });

    if (!project) {
      return res.status(404).json({ message: 'Project not found or you do not have permission' });
    }

    await prisma.project.delete({
      where: { id },
    });

    // Invalidate cache
    try {
      const cacheKey = `projects:user:${userId}`;
      await redisClient.del(cacheKey);
    } catch (redisError) {
      console.error('Redis cache invalidation error:', redisError);
    }

    res.json({ message: 'Project deleted successfully' });
  } catch (error) {
    next(error);
  }
};

