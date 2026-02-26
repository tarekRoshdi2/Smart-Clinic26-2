-- Adding missing columns to clinics table
ALTER TABLE clinics 
ADD COLUMN IF NOT EXISTS phone_number TEXT,
ADD COLUMN IF NOT EXISTS booking_duration INTEGER DEFAULT 30;

-- Ensure the 'status' column exists (it should, but just in case)
DO $$ 
BEGIN 
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name='clinics' AND column_name='status') THEN
        ALTER TABLE clinics ADD COLUMN status TEXT DEFAULT 'active';
    END IF;
END $$;
