-- Add working_hours to clinics table
ALTER TABLE clinics ADD COLUMN IF NOT EXISTS working_hours JSONB DEFAULT '{
  "sunday": { "enabled": true, "start": "09:00", "end": "17:00" },
  "monday": { "enabled": true, "start": "09:00", "end": "17:00" },
  "tuesday": { "enabled": true, "start": "09:00", "end": "17:00" },
  "wednesday": { "enabled": true, "start": "09:00", "end": "17:00" },
  "thursday": { "enabled": true, "start": "09:00", "end": "17:00" },
  "friday": { "enabled": false, "start": "09:00", "end": "17:00" },
  "saturday": { "enabled": false, "start": "09:00", "end": "17:00" }
}';
