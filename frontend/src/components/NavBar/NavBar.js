import React from 'react';
import { Link, useLocation } from 'react-router-dom';
import './NavBar.css';

function NavBar() {
  const location = useLocation();

  return (
    <nav className="navbar">
      <div className="navbar-container">
        <Link to="/" className="navbar-logo">
          FP&A
        </Link>
        <ul className="navbar-menu">
          <li className="navbar-item">
            <Link 
              to="/" 
              className={`navbar-link ${location.pathname === '/' ? 'active' : ''}`}
            >
              Home
            </Link>
          </li>
          <li className="navbar-item">
            <Link 
              to="/data" 
              className={`navbar-link ${location.pathname === '/data' ? 'active' : ''}`}
            >
              Data
            </Link>
          </li>
          <li className="navbar-item">
            <Link 
              to="/monthly-data" 
              className={`navbar-link ${location.pathname === '/monthly-data' ? 'active' : ''}`}
            >
              Monthly Data
            </Link>
          </li>
          <li className="navbar-item">
            <Link 
              to="/income-statement" 
              className={`navbar-link ${location.pathname === '/income-statement' ? 'active' : ''}`}
            >
              Income Statement
            </Link>
          </li>
          <li className="navbar-item">
            <Link 
              to="/category-summary" 
              className={`navbar-link ${location.pathname === '/category-summary' ? 'active' : ''}`}
            >
              Category Summary
            </Link>
          </li>
        </ul>
      </div>
    </nav>
  );
}

export default NavBar;