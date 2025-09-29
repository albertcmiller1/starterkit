import React from 'react';
import { BrowserRouter as Router, Routes, Route } from 'react-router-dom';
import Layout from './components/Layout/Layout';
import Home from './pages/Home/Home';
import Data from './pages/Data/Data';
import MonthlyData from './pages/MonthlyData/MonthlyData';
import IncomeStatement from './pages/IncomeStatement/IncomeStatement';
import CategorySummary from './pages/CategorySummary/CategorySummary';
import './App.css';

function App() {
  return (
    <Router>
      <Routes>
        <Route path="/" element={<Layout />}>
          <Route index element={<Home />} />
          <Route path="data" element={<Data />} />
          <Route path="monthly-data" element={<MonthlyData />} />
          <Route path="income-statement" element={<IncomeStatement />} />
          <Route path="category-summary" element={<CategorySummary />} />
        </Route>
      </Routes>
    </Router>
  );
}

export default App;