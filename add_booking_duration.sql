-- Supabase Migration: Add booking_duration to clinics
-- MVP Feature: Allows doctors to set custom consultation time.

ALTER TABLE public.clinics
ADD COLUMN IF NOT EXISTS booking_duration INTEGER DEFAULT 30;
