-- Supabase Migration: Add phone_number to clinics
-- MVP Fix: Allows doctors to store their clinic contact number.

ALTER TABLE public.clinics
ADD COLUMN IF NOT EXISTS phone_number TEXT;
