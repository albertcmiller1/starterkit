import React from 'react';
import { Link } from 'react-router-dom';
import './Home.css';

function Home() {
  return (
    <div className="home">
      <div className="home-hero">
        <h1 className="home-title">Welcome to FP&A</h1>
        <p className="home-subtitle">
          Financial Planning & Analysis Dashboard for comprehensive financial data management and reporting
        </p>
        <Link to="/data" className="home-cta-button">
          View Financial Data
        </Link>
      </div>

      <div className="home-features">
        <div className="feature-card">
          <div className="feature-icon">📊</div>
          <h3>Transaction Analysis</h3>
          <p>View detailed financial transactions with GL codes, departments, and vendor information</p>
        </div>
        <div className="feature-card">
          <div className="feature-icon">📈</div>
          <h3>Monthly Aggregations</h3>
          <p>Analyze monthly financial trends and account performance over time</p>
        </div>
        <div className="feature-card">
          <div className="feature-icon">📋</div>
          <h3>Financial Reporting</h3>
          <p>Generate comprehensive reports with summary statistics and insights</p>
        </div>
        <div className="feature-card">
          <div className="feature-icon">🔍</div>
          <h3>Data Filtering</h3>
          <p>Filter and search financial records by date range, department, or GL account</p>
        </div>
      </div>
    </div>
  );
}

export default Home;