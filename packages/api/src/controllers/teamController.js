import prisma from '../config/database.js';

export const getProjectTeamMembers = async (req, res, next) => {
  try {
    const { id: projectId } = req.params;
    const userId = req.user.id;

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
      include: {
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
      },
    });

    if (!project) {
      return res.status(404).json({ message: 'Project not found' });
    }

    // Format members with role information
    const members = project.members.map((member) => ({
      id: member.user.id,
      name: member.user.name,
      email: member.user.email,
      role: member.role,
      projectId: project.id,
      projectName: project.name,
    }));

    res.json({ members });
  } catch (error) {
    next(error);
  }
};

export const getAllTeamMembers = async (req, res, next) => {
  try {
    const userId = req.user.id;

    // Get all projects the user has access to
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
      },
    });

    // Aggregate all unique members from all projects
    const memberMap = new Map();

    projects.forEach((project) => {
      project.members.forEach((member) => {
        const userId = member.user.id;
        if (!memberMap.has(userId)) {
          memberMap.set(userId, {
            id: member.user.id,
            name: member.user.name,
            email: member.user.email,
            roles: [],
            projects: [],
          });
        }

        const userEntry = memberMap.get(userId);
        userEntry.roles.push(member.role);
        userEntry.projects.push({
          id: project.id,
          name: project.name,
          role: member.role,
        });
      });
    });

    // Convert map to array
    const members = Array.from(memberMap.values()).map((member) => ({
      id: member.id,
      name: member.name,
      email: member.email,
      role: member.roles.includes('owner') ? 'owner' : 'member',
      projects: member.projects,
    }));

    res.json({ members });
  } catch (error) {
    next(error);
  }
};

export const addTeamMember = async (req, res, next) => {
  try {
    const { id: projectId } = req.params;
    const { userId } = req.body;
    const currentUserId = req.user.id;

    if (!userId) {
      return res.status(400).json({ message: 'User ID is required' });
    }

    // Verify current user is the project owner
    const project = await prisma.project.findFirst({
      where: {
        id: projectId,
        ownerId: currentUserId,
      },
    });

    if (!project) {
      return res.status(404).json({ message: 'Project not found or you do not have permission' });
    }

    // Check if member already exists
    const existingMember = await prisma.projectMember.findUnique({
      where: {
        projectId_userId: {
          projectId,
          userId,
        },
      },
    });

    if (existingMember) {
      return res.status(409).json({ message: 'User is already a member of this project' });
    }

    // Add member
    const member = await prisma.projectMember.create({
      data: {
        projectId,
        userId,
        role: 'member',
      },
      include: {
        user: {
          select: {
            id: true,
            name: true,
            email: true,
          },
        },
      },
    });

    res.status(201).json({ member });
  } catch (error) {
    next(error);
  }
};

export const removeTeamMember = async (req, res, next) => {
  try {
    const { id: projectId, userId } = req.params;
    const currentUserId = req.user.id;

    // Verify current user is the project owner
    const project = await prisma.project.findFirst({
      where: {
        id: projectId,
        ownerId: currentUserId,
      },
    });

    if (!project) {
      return res.status(404).json({ message: 'Project not found or you do not have permission' });
    }

    // Don't allow removing the owner
    if (userId === project.ownerId) {
      return res.status(400).json({ message: 'Cannot remove project owner' });
    }

    await prisma.projectMember.delete({
      where: {
        projectId_userId: {
          projectId,
          userId,
        },
      },
    });

    res.json({ message: 'Team member removed successfully' });
  } catch (error) {
    next(error);
  }
};

