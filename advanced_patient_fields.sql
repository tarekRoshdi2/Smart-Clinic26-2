-- SQL Script to enhance the patients table with advanced EMR demographic fields.
-- Please run this in your Supabase SQL Editor.

-- 1. Add Blood Type (e.g., A+, O-, B+)
ALTER TABLE public.patients
ADD COLUMN IF NOT EXISTS blood_type text;

-- 2. Add Allergies (Text array or simple text, we'll use text for MVP simplicity)
ALTER TABLE public.patients
ADD COLUMN IF NOT EXISTS allergies text;

-- 3. Add Chronic Conditions (e.g., Diabetes, Hypertension)
ALTER TABLE public.patients
ADD COLUMN IF NOT EXISTS chronic_conditions text;

-- 4. Add Weight (Decimal for kg)
ALTER TABLE public.patients
ADD COLUMN IF NOT EXISTS weight decimal(5,2);

-- Optional: Add a general notes field separate from the AI generated medical_history
ALTER TABLE public.patients
ADD COLUMN IF NOT EXISTS doctor_notes text;
