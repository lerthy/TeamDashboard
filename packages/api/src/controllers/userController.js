import prisma from '../config/database.js';

export const searchUsers = async (req, res, next) => {
  try {
    const { search } = req.query;
    const userId = req.user.id;

    // Search users by name or email (case-insensitive)
    const where = search
      ? {
          OR: [
            { name: { contains: search, mode: 'insensitive' } },
            { email: { contains: search, mode: 'insensitive' } },
          ],
        }
      : {};

    const users = await prisma.user.findMany({
      where,
      select: {
        id: true,
        name: true,
        email: true,
      },
      take: 20, // Limit results
      orderBy: {
        name: 'asc',
      },
    });

    res.json({ users });
  } catch (error) {
    // If case-insensitive search fails, try case-sensitive
    try {
      const { search } = req.query;
      const where = search
        ? {
            OR: [
              { name: { contains: search } },
              { email: { contains: search } },
            ],
          }
        : {};

      const users = await prisma.user.findMany({
        where,
        select: {
          id: true,
          name: true,
          email: true,
        },
        take: 20,
        orderBy: {
          name: 'asc',
        },
      });

      res.json({ users });
    } catch (fallbackError) {
      next(fallbackError);
    }
  }
};

