import axios from 'axios';

const API_URL = process.env.REACT_APP_API_URL || 'http://localhost:8000/api/v1';

const api = axios.create({
  baseURL: API_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Request interceptor for auth token
api.interceptors.request.use(
  (config) => {
    // Add auth token if available
    const token = localStorage.getItem('token');
    if (token) {
      config.headers.Authorization = `Bearer ${token}`;
    }
    return config;
  },
  (error) => {
    return Promise.reject(error);
  }
);

// Response interceptor for error handling
api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      // Handle unauthorized access
      localStorage.removeItem('token');
      // Redirect to login if needed
    }
    return Promise.reject(error);
  }
);

// Todo API endpoints
export const todoApi = {
  // Get all todos
  getAll: async (params = {}) => {
    const response = await api.get('/todos', { params });
    return response.data;
  },

  // Get single todo
  getById: async (id) => {
    const response = await api.get(`/todos/${id}`);
    return response.data;
  },

  // Create todo
  create: async (data) => {
    const response = await api.post('/todos', data);
    return response.data;
  },

  // Update todo
  update: async (id, data) => {
    const response = await api.put(`/todos/${id}`, data);
    return response.data;
  },

  // Delete todo
  delete: async (id) => {
    const response = await api.delete(`/todos/${id}`);
    return response.data;
  },
};

export default api;