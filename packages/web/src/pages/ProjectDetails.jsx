import { useState, useEffect } from 'react';
import { useParams, useNavigate } from 'react-router-dom';
import {
  Typography,
  Box,
  Button,
  Card,
  CardContent,
  List,
  ListItem,
  ListItemText,
  IconButton,
  Dialog,
  DialogTitle,
  DialogContent,
  DialogActions,
  TextField,
  MenuItem,
  Alert,
  CircularProgress,
  Chip,
  Grid,
  Autocomplete,
  ListItemButton,
} from '@mui/material';
import AddIcon from '@mui/icons-material/Add';
import EditIcon from '@mui/icons-material/Edit';
import DeleteIcon from '@mui/icons-material/Delete';
import ArrowBackIcon from '@mui/icons-material/ArrowBack';
import PersonAddIcon from '@mui/icons-material/PersonAdd';
import PersonRemoveIcon from '@mui/icons-material/PersonRemove';
import { projectsAPI, tasksAPI, teamAPI, usersAPI } from '../services/api';
import { useAuth } from '../contexts/AuthContext';
import MainLayout from '../components/Layout/MainLayout';

const ProjectDetails = () => {
  const { id } = useParams();
  const navigate = useNavigate();
  const { user } = useAuth();
  const [project, setProject] = useState(null);
  const [tasks, setTasks] = useState([]);
  const [teamMembers, setTeamMembers] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState('');
  const [taskDialogOpen, setTaskDialogOpen] = useState(false);
  const [teamDialogOpen, setTeamDialogOpen] = useState(false);
  const [userSearch, setUserSearch] = useState('');
  const [availableUsers, setAvailableUsers] = useState([]);
  const [searchingUsers, setSearchingUsers] = useState(false);
  const [editingTask, setEditingTask] = useState(null);
  const [taskForm, setTaskForm] = useState({
    title: '',
    description: '',
    status: 'pending',
    assigneeId: '',
  });

  useEffect(() => {
    loadProject();
    loadTasks();
    loadTeamMembers();
  }, [id]);

  useEffect(() => {
    // Search users when userSearch changes (debounced)
    const timeoutId = setTimeout(() => {
      if (userSearch.trim().length >= 2) {
        searchUsers();
      } else {
        setAvailableUsers([]);
      }
    }, 300);

    return () => clearTimeout(timeoutId);
  }, [userSearch, teamMembers]);

  const loadProject = async () => {
    try {
      const response = await projectsAPI.getById(id);
      // API returns { project: {...} }, extract the project object
      setProject(response.data.project || response.data);
    } catch (err) {
      setError('Failed to load project');
      console.error('Error loading project:', err);
    }
  };

  const loadTeamMembers = async () => {
    try {
      const response = await teamAPI.getMembers(id);
      setTeamMembers(response.data.members || []);
    } catch (err) {
      console.error('Error loading team members:', err);
    }
  };

  const searchUsers = async () => {
    try {
      setSearchingUsers(true);
      const response = await usersAPI.search(userSearch);
      // Filter out users who are already team members and the current user
      const memberIds = new Set(teamMembers.map(m => m.id));
      const filtered = (response.data.users || []).filter(
        u => !memberIds.has(u.id) && u.id !== user?.id
      );
      setAvailableUsers(filtered);
    } catch (err) {
      console.error('Error searching users:', err);
    } finally {
      setSearchingUsers(false);
    }
  };

  const loadTasks = async () => {
    try {
      setLoading(true);
      const response = await tasksAPI.getByProject(id);
      // API returns { tasks: [...] }, extract the array
      setTasks(response.data.tasks || []);
      setError('');
    } catch (err) {
      setError('Failed to load tasks');
      console.error('Error loading tasks:', err);
    } finally {
      setLoading(false);
    }
  };

  const handleOpenTaskDialog = (task = null) => {
    if (task) {
      setEditingTask(task);
      setTaskForm({
        title: task.title,
        description: task.description || '',
        status: task.status,
        assigneeId: task.assigneeId || '',
      });
    } else {
      setEditingTask(null);
      setTaskForm({
        title: '',
        description: '',
        status: 'pending',
        assigneeId: '',
      });
    }
    setTaskDialogOpen(true);
  };

  const handleCloseTaskDialog = () => {
    setTaskDialogOpen(false);
    setEditingTask(null);
  };

  const handleSaveTask = async () => {
    try {
      if (editingTask) {
        await tasksAPI.update(id, editingTask.id, taskForm);
      } else {
        await tasksAPI.create(id, taskForm);
      }
      handleCloseTaskDialog();
      loadTasks();
    } catch (err) {
      setError('Failed to save task');
      console.error('Error saving task:', err);
    }
  };

  const handleDeleteTask = async (taskId) => {
    if (window.confirm('Are you sure you want to delete this task?')) {
      try {
        await tasksAPI.delete(id, taskId);
        loadTasks();
      } catch (err) {
        setError('Failed to delete task');
        console.error('Error deleting task:', err);
      }
    }
  };

  const handleOpenTeamDialog = () => {
    setTeamDialogOpen(true);
    setUserSearch('');
    setAvailableUsers([]);
  };

  const handleCloseTeamDialog = () => {
    setTeamDialogOpen(false);
    setUserSearch('');
    setAvailableUsers([]);
  };

  const handleAddTeamMember = async (userId) => {
    try {
      await teamAPI.addMember(id, userId);
      handleCloseTeamDialog();
      loadTeamMembers();
      loadProject(); // Reload project to update members list
    } catch (err) {
      setError(err.response?.data?.message || 'Failed to add team member');
      console.error('Error adding team member:', err);
    }
  };

  const handleRemoveTeamMember = async (userId) => {
    if (window.confirm('Are you sure you want to remove this team member?')) {
      try {
        await teamAPI.removeMember(id, userId);
        loadTeamMembers();
        loadProject(); // Reload project to update members list
      } catch (err) {
        setError(err.response?.data?.message || 'Failed to remove team member');
        console.error('Error removing team member:', err);
      }
    }
  };

  const isOwner = project && user && project.ownerId === user.id;

  const getStatusColor = (status) => {
    switch (status) {
      case 'completed':
        return 'success';
      case 'in_progress':
        return 'info';
      default:
        return 'default';
    }
  };

  if (loading && !project) {
    return (
      <MainLayout>
        <Box sx={{ display: 'flex', justifyContent: 'center', p: 4 }}>
          <CircularProgress />
        </Box>
      </MainLayout>
    );
  }

  if (!project) {
    return (
      <MainLayout>
        <Alert severity="error">Project not found</Alert>
      </MainLayout>
    );
  }

  return (
    <MainLayout>
      <Box sx={{ mb: 3 }}>
        <Button
          startIcon={<ArrowBackIcon />}
          onClick={() => navigate('/dashboard')}
          sx={{ mb: 2 }}
        >
          Back to Dashboard
        </Button>
        <Typography variant="h4" gutterBottom>
          {project.name}
        </Typography>
        <Typography variant="body1" color="text.secondary" paragraph>
          {project.description || 'No description'}
        </Typography>
      </Box>

      {error && (
        <Alert severity="error" sx={{ mb: 2 }} onClose={() => setError('')}>
          {error}
        </Alert>
      )}

      {/* Team Members Section */}
      <Box sx={{ mb: 3 }}>
        <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'center', mb: 2 }}>
          <Typography variant="h5">Team Members</Typography>
          {isOwner && (
            <Button
              variant="outlined"
              startIcon={<PersonAddIcon />}
              onClick={handleOpenTeamDialog}
              size="small"
            >
              Add Member
            </Button>
          )}
        </Box>
        {teamMembers.length === 0 ? (
          <Card>
            <CardContent>
              <Typography variant="body2" color="text.secondary" align="center">
                No team members yet.
              </Typography>
            </CardContent>
          </Card>
        ) : (
          <Grid container spacing={2}>
            {teamMembers.map((member) => (
              <Grid item xs={12} sm={6} md={4} key={member.id}>
                <Card>
                  <CardContent>
                    <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'start' }}>
                      <Box sx={{ flexGrow: 1 }}>
                        <Typography variant="h6">{member.name}</Typography>
                        <Typography variant="body2" color="text.secondary">
                          {member.email}
                        </Typography>
                        <Chip
                          label={member.role}
                          size="small"
                          color={member.role === 'owner' ? 'primary' : 'default'}
                          sx={{ mt: 1 }}
                        />
                      </Box>
                      {isOwner && member.role !== 'owner' && (
                        <IconButton
                          size="small"
                          onClick={() => handleRemoveTeamMember(member.id)}
                          color="error"
                        >
                          <PersonRemoveIcon />
                        </IconButton>
                      )}
                    </Box>
                  </CardContent>
                </Card>
              </Grid>
            ))}
          </Grid>
        )}
      </Box>

      <Box sx={{ mb: 3, display: 'flex', justifyContent: 'space-between', alignItems: 'center' }}>
        <Typography variant="h5">Tasks</Typography>
        <Button
          variant="contained"
          startIcon={<AddIcon />}
          onClick={() => handleOpenTaskDialog()}
        >
          Add Task
        </Button>
      </Box>

      {tasks.length === 0 ? (
        <Card>
          <CardContent>
            <Typography variant="body1" color="text.secondary" align="center">
              No tasks yet. Add your first task!
            </Typography>
          </CardContent>
        </Card>
      ) : (
        <List>
          {tasks.map((task) => (
            <Card key={task.id} sx={{ mb: 2 }}>
              <CardContent>
                <Box sx={{ display: 'flex', justifyContent: 'space-between', alignItems: 'start' }}>
                  <Box sx={{ flexGrow: 1 }}>
                    <Typography variant="h6">{task.title}</Typography>
                    <Typography variant="body2" color="text.secondary" paragraph>
                      {task.description || 'No description'}
                    </Typography>
                    <Chip
                      label={task.status.replace('_', ' ')}
                      color={getStatusColor(task.status)}
                      size="small"
                      sx={{ mr: 1 }}
                    />
                  </Box>
                  <Box>
                    <IconButton
                      size="small"
                      onClick={() => handleOpenTaskDialog(task)}
                      color="primary"
                    >
                      <EditIcon />
                    </IconButton>
                    <IconButton
                      size="small"
                      onClick={() => handleDeleteTask(task.id)}
                      color="error"
                    >
                      <DeleteIcon />
                    </IconButton>
                  </Box>
                </Box>
              </CardContent>
            </Card>
          ))}
        </List>
      )}

      <Dialog open={taskDialogOpen} onClose={handleCloseTaskDialog} maxWidth="sm" fullWidth>
        <DialogTitle>{editingTask ? 'Edit Task' : 'Add New Task'}</DialogTitle>
        <DialogContent>
          <TextField
            fullWidth
            label="Title"
            value={taskForm.title}
            onChange={(e) => setTaskForm({ ...taskForm, title: e.target.value })}
            margin="normal"
            required
          />
          <TextField
            fullWidth
            label="Description"
            value={taskForm.description}
            onChange={(e) => setTaskForm({ ...taskForm, description: e.target.value })}
            margin="normal"
            multiline
            rows={3}
          />
          <TextField
            fullWidth
            select
            label="Status"
            value={taskForm.status}
            onChange={(e) => setTaskForm({ ...taskForm, status: e.target.value })}
            margin="normal"
          >
            <MenuItem value="pending">Pending</MenuItem>
            <MenuItem value="in_progress">In Progress</MenuItem>
            <MenuItem value="completed">Completed</MenuItem>
          </TextField>
        </DialogContent>
        <DialogActions>
          <Button onClick={handleCloseTaskDialog}>Cancel</Button>
          <Button onClick={handleSaveTask} variant="contained" disabled={!taskForm.title}>
            {editingTask ? 'Update' : 'Create'}
          </Button>
        </DialogActions>
      </Dialog>

      {/* Add Team Member Dialog */}
      <Dialog open={teamDialogOpen} onClose={handleCloseTeamDialog} maxWidth="sm" fullWidth>
        <DialogTitle>Add Team Member</DialogTitle>
        <DialogContent>
          <TextField
            fullWidth
            label="Search by name or email"
            value={userSearch}
            onChange={(e) => setUserSearch(e.target.value)}
            margin="normal"
            placeholder="Type at least 2 characters to search..."
            autoFocus
          />
          {searchingUsers && (
            <Box sx={{ display: 'flex', justifyContent: 'center', p: 2 }}>
              <CircularProgress size={24} />
            </Box>
          )}
          {availableUsers.length > 0 && (
            <List sx={{ maxHeight: 300, overflow: 'auto', mt: 2 }}>
              {availableUsers.map((user) => (
                <ListItem key={user.id} disablePadding>
                  <ListItemButton onClick={() => handleAddTeamMember(user.id)}>
                    <ListItemText
                      primary={user.name}
                      secondary={user.email}
                    />
                  </ListItemButton>
                </ListItem>
              ))}
            </List>
          )}
          {userSearch.length >= 2 && !searchingUsers && availableUsers.length === 0 && (
            <Typography variant="body2" color="text.secondary" sx={{ mt: 2, textAlign: 'center' }}>
              No users found matching "{userSearch}"
            </Typography>
          )}
        </DialogContent>
        <DialogActions>
          <Button onClick={handleCloseTeamDialog}>Close</Button>
        </DialogActions>
      </Dialog>
    </MainLayout>
  );
};

export default ProjectDetails;

