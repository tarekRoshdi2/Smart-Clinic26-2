-- Migration to relax owner_id constraint for MVP Demo
ALTER TABLE clinics ALTER COLUMN owner_id DROP NOT NULL;
