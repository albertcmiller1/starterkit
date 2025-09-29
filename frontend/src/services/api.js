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


// FPA API endpoints
export const fpaApi = {
  // Get all FPA records
  getAll: async (params = {}) => {
    const response = await api.get('/fpa', { params });
    return response.data;
  },

  // Get single FPA record
  getById: async (id) => {
    const response = await api.get(`/fpa/${id}`);
    return response.data;
  },

  // Get FPA statistics
  getStats: async () => {
    const response = await api.get('/fpa/stats/summary');
    return response.data;
  },

  // Get FPA category summary (Revenue, COGS, OPEX)
  getCategorySummary: async () => {
    const response = await api.get('/fpa/stats/category-summary');
    return response.data;
  },
};

// FPA Monthly API endpoints
export const fpaMonthlyApi = {
  // Get all FPA monthly records
  getAll: async (params = {}) => {
    const response = await api.get('/fpa-monthly', { params });
    return response.data;
  },

  // Get single FPA monthly record
  getById: async (id) => {
    const response = await api.get(`/fpa-monthly/${id}`);
    return response.data;
  },

  // Get FPA monthly statistics
  getStats: async () => {
    const response = await api.get('/fpa-monthly/stats/summary');
    return response.data;
  },

  // Get FPA monthly data in pivot table format
  getPivot: async () => {
    const response = await api.get('/fpa-monthly/pivot');
    return response.data;
  },
};

export default api;