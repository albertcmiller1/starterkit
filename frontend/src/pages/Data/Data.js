import React, { useState, useEffect } from 'react';
import { fpaApi } from '../../services/api';
import './Data.css';

function Data() {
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
        fpaApi.getAll({ limit: 100 }),
        fpaApi.getStats()
      ]);
      setRecords(recordsData || []);
      setStats(statsData);
      setError(null);
    } catch (err) {
      setError('Failed to fetch FPA data. Please try again.');
      console.error('Error fetching FPA data:', err);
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

  const formatDate = (dateString) => {
    return new Date(dateString).toLocaleDateString('en-US', {
      year: 'numeric',
      month: 'short',
      day: 'numeric'
    });
  };

  return (
    <div className="data-page">
      <div className="data-header">
        <h1>General Ledger Transactions</h1>
        <p>FPA sample records from the database</p>
      </div>

      {error && (
        <div className="error-message">
          {error}
          <button onClick={() => setError(null)}>×</button>
        </div>
      )}

      {stats && (
        <div className="data-stats">
          <div className="stat-card">
            <h3>Total Records</h3>
            <p>{stats.total_records?.toLocaleString()}</p>
          </div>
          <div className="stat-card">
            <h3>Total Debits</h3>
            <p>{formatCurrency(stats.total_debits)}</p>
          </div>
          <div className="stat-card">
            <h3>Total Credits</h3>
            <p>{formatCurrency(stats.total_credits)}</p>
          </div>
          <div className="stat-card">
            <h3>Net Amount</h3>
            <p className={stats.net_amount >= 0 ? 'positive' : 'negative'}>
              {formatCurrency(stats.net_amount)}
            </p>
          </div>
        </div>
      )}

      {loading ? (
        <div className="loading">Loading financial data...</div>
      ) : (
        <div className="data-table-container">
          <div className="table-info">
            <p>Showing {records.length} records {records.length >= 100 ? '(limited to first 100)' : ''}</p>
          </div>
          
          <div className="table-wrapper">
            <table className="data-table">
              <thead>
                <tr>
                  <th>GL Code</th>
                  <th>GL Account Name</th>
                  <th>Posted Date</th>
                  <th>Document</th>
                  <th>Department</th>
                  <th>Vendor Name</th>
                  <th>Vendor ID</th>
                  <th>Journal Type</th>
                  <th>Debit</th>
                  <th>Credit</th>
                  <th>Net Amount</th>
                  <th>Period</th>
                </tr>
              </thead>
              <tbody>
                {records.map((record) => (
                  <tr key={record.id}>
                    <td>{record.gl_code}</td>
                    <td className="account-name">{record.gl_account_name}</td>
                    <td>{formatDate(record.posted_date)}</td>
                    <td>{record.document || '-'}</td>
                    <td>{record.department}</td>
                    <td className="vendor-name">{record.vendor_name || '-'}</td>
                    <td>{record.vendor_id || '-'}</td>
                    <td>{record.journal_type}</td>
                    <td className="amount debit">
                      {record.debit_amount > 0 ? formatCurrency(record.debit_amount) : '-'}
                    </td>
                    <td className="amount credit">
                      {record.credit_amount > 0 ? formatCurrency(record.credit_amount) : '-'}
                    </td>
                    <td className={`amount ${record.amount >= 0 ? 'positive' : 'negative'}`}>
                      {formatCurrency(record.amount)}
                    </td>
                    <td>{record.eomonth || '-'}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>

          {records.length === 0 && !loading && (
            <div className="no-data">
              <p>No financial records found.</p>
              <button onClick={fetchData}>Refresh</button>
            </div>
          )}
        </div>
      )}
    </div>
  );
}

export default Data;