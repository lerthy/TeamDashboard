import axios from 'axios';

// Use relative URL when in browser (will be proxied by nginx)
// Or use VITE_API_URL if set (for local development)
const API_URL = import.meta.env.VITE_API_URL || '';

const api = axios.create({
  baseURL: API_URL ? `${API_URL}/api` : '/api',
  headers: {
    'Content-Type': 'application/json',
  },
});

// Add token to requests if available
api.interceptors.request.use((config) => {
  const token = localStorage.getItem('token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

// Auth endpoints
export const authAPI = {
  login: (email, password) => api.post('/auth/login', { email, password }),
  signup: (name, email, password) => api.post('/auth/signup', { name, email, password }),
  logout: () => api.post('/auth/logout'),
  getCurrentUser: () => api.get('/auth/me'),
};

// Projects endpoints
export const projectsAPI = {
  getAll: () => api.get('/projects'),
  getById: (id) => api.get(`/projects/${id}`),
  create: (data) => api.post('/projects', data),
  update: (id, data) => api.put(`/projects/${id}`, data),
  delete: (id) => api.delete(`/projects/${id}`),
};

// Tasks endpoints
export const tasksAPI = {
  getByProject: (projectId) => api.get(`/projects/${projectId}/tasks`),
  create: (projectId, data) => api.post(`/projects/${projectId}/tasks`, data),
  update: (projectId, taskId, data) => api.put(`/projects/${projectId}/tasks/${taskId}`, data),
  delete: (projectId, taskId) => api.delete(`/projects/${projectId}/tasks/${taskId}`),
};

// Team endpoints
export const teamAPI = {
  getMembers: (projectId) => api.get(`/projects/${projectId}/team`),
  addMember: (projectId, userId) => api.post(`/projects/${projectId}/team`, { userId }),
  removeMember: (projectId, userId) => api.delete(`/projects/${projectId}/team/${userId}`),
};

// User endpoints
export const usersAPI = {
  search: (searchQuery) => api.get(`/users${searchQuery ? `?search=${encodeURIComponent(searchQuery)}` : ''}`),
};

export default api;

