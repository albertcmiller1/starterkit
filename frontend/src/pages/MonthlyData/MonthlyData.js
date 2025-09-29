import React, { useState, useEffect } from 'react';
import { fpaMonthlyApi } from '../../services/api';
import './MonthlyData.css';

function MonthlyData() {
  const [records, setRecords] = useState([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);
  const [stats, setStats] = useState(null);

  useEffect(() => {
    fetchData();
  }, []);

  const fetchData = async () => {
    try {
      setLoading(true);
      const [recordsData, statsData] = await Promise.all([
        fpaMonthlyApi.getAll({ limit: 200 }),
        fpaMonthlyApi.getStats()
      ]);
      setRecords(recordsData || []);
      setStats(statsData);
      setError(null);
    } catch (err) {
      setError('Failed to fetch monthly FPA data. Please try again.');
      console.error('Error fetching monthly FPA data:', err);
    } finally {
      setLoading(false);
    }
  };

  const formatCurrency = (amount) => {
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: 'USD'
    }).format(amount);
  };

  const formatMonth = (dateString) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'short'
    });
  };

  return (
    <div className="monthly-data-page">
      <div className="monthly-data-header">
        <h1>Monthly Financial Data</h1>
        <p>Aggregated FPA monthly records showing account performance over time</p>
      </div>

      {error && (
        <div className="error-message">
          {error}
          <button onClick={() => setError(null)}>×</button>
        </div>
      )}

      {stats && (
        <div className="monthly-data-stats">
          <div className="stat-card">
            <h3>Total Records</h3>
            <p>{stats.total_records?.toLocaleString()}</p>
          </div>
          <div className="stat-card">
            <h3>Total Amount</h3>
            <p className={stats.total_amount >= 0 ? 'positive' : 'negative'}>
              {formatCurrency(stats.total_amount)}
            </p>
          </div>
          <div className="stat-card">
            <h3>Average Amount</h3>
            <p>{formatCurrency(stats.average_amount)}</p>
          </div>
          <div className="stat-card">
            <h3>Unique Accounts</h3>
            <p>{stats.unique_accounts}</p>
          </div>
          <div className="stat-card">
            <h3>Time Period</h3>
            <p>
              {stats.earliest_period && stats.latest_period 
                ? `${formatMonth(stats.earliest_period)} - ${formatMonth(stats.latest_period)}`
                : 'N/A'}
            </p>
          </div>
        </div>
      )}

      {loading ? (
        <div className="loading">Loading monthly financial data...</div>
      ) : (
        <div className="monthly-data-table-container">
          <div className="table-info">
            <p>Showing {records.length} monthly records {records.length >= 200 ? '(limited to first 200)' : ''}</p>
          </div>
          
          <div className="table-wrapper">
            <table className="monthly-data-table">
              <thead>
                <tr>
                  <th>Account Name</th>
                  <th>Period</th>
                  <th>Amount</th>
                </tr>
              </thead>
              <tbody>
                {records.map((record) => (
                  <tr key={record.id}>
                    <td className="account-name">{record.account_name}</td>
                    <td className="period">{formatMonth(record.period)}</td>
                    <td className={`amount ${record.amount >= 0 ? 'positive' : 'negative'}`}>
                      {formatCurrency(record.amount)}
                    </td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          {records.length === 0 && !loading && (
            <div className="no-data">
              <p>No monthly financial records found.</p>
              <button onClick={fetchData}>Refresh</button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

export default MonthlyData;