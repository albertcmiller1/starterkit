import React, { useState, useEffect } from 'react';
import { fpaApi } from '../../services/api';
import './CategorySummary.css';

function CategorySummary() {
  const [summaryData, setSummaryData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    fetchSummaryData();
  }, []);

  const fetchSummaryData = async () => {
    try {
      setLoading(true);
      const data = await fpaApi.getCategorySummary();
      setSummaryData(data);
      setError(null);
    } catch (err) {
      setError('Failed to fetch category summary. Please try again.');
      console.error('Error fetching category summary:', err);
    } finally {
      setLoading(false);
    }
  };

  const formatCurrency = (amount) => {
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: 'USD',
      minimumFractionDigits: 0,
      maximumFractionDigits: 0
    }).format(amount);
  };

  const formatPercentage = (percentage) => {
    return `${percentage.toFixed(1)}%`;
  };

  if (loading) {
    return (
      <div className="category-summary-page">
        <div className="loading">Loading category summary...</div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="category-summary-page">
        <div className="error-message">
          {error}
          <button onClick={() => setError(null)}>×</button>
        </div>
      </div>
    );
  }

  if (!summaryData) {
    return (
      <div className="category-summary-page">
        <div className="no-data">
          <p>No summary data available.</p>
          <button onClick={fetchSummaryData}>Refresh</button>
        </div>
      </div>
    );
  }

  const { categories, metrics } = summaryData;

  return (
    <div className="category-summary-page">
      <div className="summary-header">
        <h1>Financial Category Summary</h1>
        <p>Transaction totals aggregated by Revenue, Cost of Goods Sold (COGS), and Operating Expenses (OPEX)</p>
      </div>

      {/* Key Metrics Cards */}
      <div className="metrics-cards">
        <div className="metric-card revenue">
          <div className="metric-label">Revenue</div>
          <div className="metric-value">{formatCurrency(metrics.revenue)}</div>
        </div>
        <div className="metric-card cogs">
          <div className="metric-label">COGS</div>
          <div className="metric-value">{formatCurrency(metrics.cogs)}</div>
        </div>
        <div className="metric-card opex">
          <div className="metric-label">OPEX</div>
          <div className="metric-value">{formatCurrency(metrics.opex)}</div>
        </div>
        <div className="metric-card gross-profit">
          <div className="metric-label">Gross Profit</div>
          <div className="metric-value">{formatCurrency(metrics.gross_profit)}</div>
          <div className="metric-subtitle">{formatPercentage(metrics.gross_margin)} margin</div>
        </div>
        <div className="metric-card operating-income">
          <div className="metric-label">Operating Income</div>
          <div className="metric-value">{formatCurrency(metrics.operating_income)}</div>
          <div className="metric-subtitle">{formatPercentage(metrics.operating_margin)} margin</div>
        </div>
      </div>

      {/* Category Breakdowns */}
      <div className="category-sections">
        {Object.entries(categories).map(([categoryName, categoryData]) => (
          <div key={categoryName} className={`category-section ${categoryName}`}>
            <h2 className="category-title">
              {categoryName.charAt(0).toUpperCase() + categoryName.slice(1)}
              <span className="category-total">{formatCurrency(categoryData.total)}</span>
            </h2>
            
            <div className="accounts-breakdown">
              <h3>Top Accounts</h3>
              <div className="accounts-list">
                {Object.entries(categoryData.accounts).slice(0, 10).map(([accountName, amount]) => (
                  <div key={accountName} className="account-item">
                    <span className="account-name">{accountName}</span>
                    <span className="account-amount">{formatCurrency(amount)}</span>
                  </div>
                ))}
              </div>
            </div>

            <div className="monthly-breakdown">
              <h3>Monthly Totals (Last 6 Months)</h3>
              <div className="monthly-chart">
                {Object.entries(categoryData.monthly)
                  .slice(-6)
                  .map(([month, amount]) => (
                    <div key={month} className="monthly-item">
                      <div className="month-label">{month}</div>
                      <div className="month-amount">{formatCurrency(amount)}</div>
                    </div>
                  ))}
              </div>
            </div>
          </div>
        ))}
      </div>
    </div>
  );
}

export default CategorySummary;