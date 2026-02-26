-- Add comprehensive patient details
ALTER TABLE patients 
ADD COLUMN IF NOT EXISTS gender TEXT CHECK (gender IN ('male', 'female')),
ADD COLUMN IF NOT EXISTS address TEXT,
ADD COLUMN IF NOT EXISTS birth_date DATE;

-- Comment on columns
COMMENT ON COLUMN patients.gender IS 'Patient gender (male/female)';
COMMENT ON COLUMN patients.address IS 'Full address of the patient';
COMMENT ON COLUMN patients.birth_date IS 'Date of birth for accurate age calculation';
