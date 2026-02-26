-- 1. Create Messages Table
CREATE TABLE IF NOT EXISTS messages (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE NOT NULL,
  patient_id UUID REFERENCES patients(id) ON DELETE CASCADE, -- Nullable if unknown sender initially? Better to always link or create patient.
  sender_type TEXT CHECK (sender_type IN ('user', 'bot', 'doctor')),
  content TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  is_read BOOLEAN DEFAULT false
);

-- 2. Enable RLS
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- 3. Policies
-- Doctors view messages for their clinic
CREATE POLICY "Doctors can view clinic messages" ON messages
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = messages.clinic_id AND owner_id = auth.uid())
  );

-- Doctors can send messages
CREATE POLICY "Doctors can insert messages" ON messages
  FOR INSERT WITH CHECK (
    EXISTS (SELECT 1 FROM clinics WHERE id = messages.clinic_id AND owner_id = auth.uid())
  );
