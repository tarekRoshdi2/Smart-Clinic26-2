-- 1. Adding missing columns to 'clinics' table
ALTER TABLE clinics 
ADD COLUMN IF NOT EXISTS phone_number TEXT,
ADD COLUMN IF NOT EXISTS booking_duration INTEGER DEFAULT 30;

-- 2. Ensuring the 'status' column exists (as used by the frontend)
-- Already handled by initial schema but good to verify.

-- 3. Setting the Admin Role for the main account
-- This fixes the confusion between admin and clinic views.
UPDATE profiles SET role = 'admin' WHERE email = 'tarkroshdi@gmail.com';
