-- Add 'consultation_details' column to store flexible outcome data (JSONB)
ALTER TABLE appointments 
ADD COLUMN IF NOT EXISTS consultation_details JSONB DEFAULT '{}'::jsonb;

-- Comment on column
COMMENT ON COLUMN appointments.consultation_details IS 'Stores flexible consultation outcome data like type, notes, prescriptions, etc.';
