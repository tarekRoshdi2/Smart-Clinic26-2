-- Add 'arrived' and 'in-progress' to the check constraint for appointment status
ALTER TABLE appointments DROP CONSTRAINT IF EXISTS appointments_status_check;

ALTER TABLE appointments 
ADD CONSTRAINT appointments_status_check 
CHECK (status IN ('pending', 'confirmed', 'arrived', 'in-progress', 'completed', 'cancelled', 'no-show'));
