-- Initialize database with extensions and initial data
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";

-- Create enum types if they don't exist
DO $$ BEGIN
    CREATE TYPE todo_status AS ENUM ('pending', 'in_progress', 'completed', 'archived');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

DO $$ BEGIN
    CREATE TYPE todo_priority AS ENUM ('low', 'medium', 'high', 'critical');
EXCEPTION
    WHEN duplicate_object THEN null;
END $$;

-- Create indexes for better performance
CREATE INDEX IF NOT EXISTS idx_todos_user_id ON todos(user_id);
CREATE INDEX IF NOT EXISTS idx_todos_status ON todos(status);
CREATE INDEX IF NOT EXISTS idx_todos_created_at ON todos(created_at DESC);

-- Create indexes for FPA records
CREATE INDEX IF NOT EXISTS idx_fpa_records_gl_account ON fpa_records(gl_account);
CREATE INDEX IF NOT EXISTS idx_fpa_records_posted_date ON fpa_records(posted_date DESC);
CREATE INDEX IF NOT EXISTS idx_fpa_records_department ON fpa_records(department);
CREATE INDEX IF NOT EXISTS idx_fpa_records_vendor_id ON fpa_records(vendor_id);
CREATE INDEX IF NOT EXISTS idx_fpa_records_journal_type ON fpa_records(journal_type);