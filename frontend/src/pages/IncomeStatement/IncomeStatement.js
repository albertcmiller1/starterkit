import React, { useState, useEffect } from 'react';
import { fpaMonthlyApi } from '../../services/api';
import './IncomeStatement.css';

function IncomeStatement() {
  const [pivotData, setPivotData] = useState(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState(null);

  useEffect(() => {
    fetchPivotData();
  }, []);

  const fetchPivotData = async () => {
    try {
      setLoading(true);
      const data = await fpaMonthlyApi.getPivot();
      setPivotData(data);
      setError(null);
    } catch (err) {
      setError('Failed to fetch income statement data. Please try again.');
      console.error('Error fetching income statement data:', err);
    } finally {
      setLoading(false);
    }
  };

  const formatCurrency = (amount) => {
    if (amount === 0) return '-';
    return new Intl.NumberFormat('en-US', {
      style: 'currency',
      currency: 'USD',
      minimumFractionDigits: 0,
      maximumFractionDigits: 0
    }).format(Math.abs(amount));
  };

  const calculateColumnTotals = () => {
    if (!pivotData || !pivotData.data) return [];
    
    const totals = new Array(pivotData.periods.length).fill(0);
    
    pivotData.data.forEach(account => {
      account.amounts.forEach((amount, index) => {
        totals[index] += amount;
      });
    });
    
    return totals;
  };

  if (loading) {
    return (
      <div className="income-statement-page">
        <div className="loading">Loading income statement...</div>
      </div>
    );
  }

  if (error) {
    return (
      <div className="income-statement-page">
        <div className="error-message">
          {error}
          <button onClick={() => setError(null)}>×</button>
        </div>
      </div>
    );
  }

  if (!pivotData || !pivotData.data) {
    return (
      <div className="income-statement-page">
        <div className="no-data">
          <p>No income statement data available.</p>
          <button onClick={fetchPivotData}>Refresh</button>
        </div>
      </div>
    );
  }

  const columnTotals = calculateColumnTotals();

  return (
    <div className="income-statement-page">
      <div className="pivot-header">
        <h1>Income Statement</h1>
        <p>Monthly income statement showing revenues, expenses, and profitability</p>
      </div>

      <div className="pivot-table-container">
        <div className="table-info">
          <p>Showing {pivotData.data.length} accounts across {pivotData.periods.length} periods</p>
        </div>
        
        <div className="pivot-table-wrapper">
          <table className="pivot-table">
            <thead>
              <tr>
                <th className="account-header">Account</th>
                {pivotData.periods.map((period) => (
                  <th key={period} className="period-header">
                    {period}
                  </th>
                ))}
              </tr>
            </thead>
            <tbody>
              {pivotData.data.map((account, rowIndex) => (
                <tr key={account.account_name} className={rowIndex % 2 === 0 ? 'even-row' : 'odd-row'}>
                  <td className="account-cell">
                    {account.account_name}
                  </td>
                  {account.amounts.map((amount, colIndex) => (
                    <td 
                      key={colIndex} 
                      className={`amount-cell ${amount > 0 ? 'positive' : amount < 0 ? 'negative' : 'zero'}`}
                    >
                      {formatCurrency(amount)}
                    </td>
                  ))}
                </tr>
              ))}
              
              {/* Totals Row */}
              <tr className="totals-row">
                <td className="totals-label">
                  <strong>Total</strong>
                </td>
                {columnTotals.map((total, index) => (
                  <td key={index} className={`totals-cell ${total > 0 ? 'positive' : total < 0 ? 'negative' : 'zero'}`}>
                    <strong>{formatCurrency(total)}</strong>
                  </td>
                ))}
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

export default IncomeStatement;