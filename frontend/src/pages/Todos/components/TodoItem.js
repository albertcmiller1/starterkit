import React, { useState } from 'react';
import './TodoItem.css';

function TodoItem({ todo, onUpdate, onDelete }) {
  const [isEditing, setIsEditing] = useState(false);
  const [editedTitle, setEditedTitle] = useState(todo.title);
  const [editedDescription, setEditedDescription] = useState(todo.description || '');

  const handleStatusChange = (newStatus) => {
    onUpdate(todo.id, { status: newStatus });
  };

  const handleSaveEdit = () => {
    onUpdate(todo.id, { 
      title: editedTitle, 
      description: editedDescription 
    });
    setIsEditing(false);
  };

  const handleCancelEdit = () => {
    setEditedTitle(todo.title);
    setEditedDescription(todo.description || '');
    setIsEditing(false);
  };

  const getPriorityClass = (priority) => {
    return `priority-${priority}`;
  };

  const getStatusIcon = (status) => {
    switch(status) {
      case 'completed': return '✅';
      case 'in_progress': return '🔄';
      case 'pending': return '⏳';
      default: return '📝';
    }
  };

  return (
    <div className={`todo-item ${todo.status}`}>
      <div className="todo-content">
        {isEditing ? (
          <div className="todo-edit">
            <input
              type="text"
              value={editedTitle}
              onChange={(e) => setEditedTitle(e.target.value)}
              className="edit-input"
              placeholder="Title"
            />
            <textarea
              value={editedDescription}
              onChange={(e) => setEditedDescription(e.target.value)}
              className="edit-textarea"
              placeholder="Description"
              rows="2"
            />
            <div className="edit-actions">
              <button onClick={handleSaveEdit} className="save-btn">Save</button>
              <button onClick={handleCancelEdit} className="cancel-btn">Cancel</button>
            </div>
          </div>
        ) : (
          <>
            <div className="todo-header">
              <span className="status-icon">{getStatusIcon(todo.status)}</span>
              <h3 className="todo-title">{todo.title}</h3>
              <span className={`priority-badge ${getPriorityClass(todo.priority)}`}>
                {todo.priority}
              </span>
            </div>
            {todo.description && (
              <p className="todo-description">{todo.description}</p>
            )}
            {todo.tags && todo.tags.length > 0 && (
              <div className="todo-tags">
                {todo.tags.map((tag, index) => (
                  <span key={index} className="tag">#{tag}</span>
                ))}
              </div>
            )}
            <div className="todo-actions">
              <select 
                value={todo.status} 
                onChange={(e) => handleStatusChange(e.target.value)}
                className="status-select"
              >
                <option value="pending">Pending</option>
                <option value="in_progress">In Progress</option>
                <option value="completed">Completed</option>
                <option value="archived">Archived</option>
              </select>
              <button onClick={() => setIsEditing(true)} className="edit-btn">
                Edit
              </button>
              <button onClick={() => onDelete(todo.id)} className="delete-btn">
                Delete
              </button>
            </div>
          </>
        )}
      </div>
    </div>
  );
}

export default TodoItem;