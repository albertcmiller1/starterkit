import React from 'react';
import { Link } from 'react-router-dom';
import './Home.css';

function Home() {
  return (
    <div className="home">
      <div className="home-hero">
        <h1 className="home-title">Welcome to Todo App</h1>
        <p className="home-subtitle">
          Organize your tasks efficiently with our simple and intuitive todo management system
        </p>
        <Link to="/todos" className="home-cta-button">
          Get Started
        </Link>
      </div>

      <div className="home-features">
        <div className="feature-card">
          <div className="feature-icon">📝</div>
          <h3>Create Tasks</h3>
          <p>Quickly add new todos with title, description, and priority levels</p>
        </div>
        <div className="feature-card">
          <div className="feature-icon">✅</div>
          <h3>Track Progress</h3>
          <p>Mark tasks as pending, in progress, or completed</p>
        </div>
        <div className="feature-card">
          <div className="feature-icon">🎯</div>
          <h3>Set Priorities</h3>
          <p>Organize tasks by priority: low, medium, high, or critical</p>
        </div>
        <div className="feature-card">
          <div className="feature-icon">🏷️</div>
          <h3>Tag & Filter</h3>
          <p>Add tags to your todos and filter them by status</p>
        </div>
      </div>
    </div>
  );
}

export default Home;