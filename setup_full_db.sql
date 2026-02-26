-- Full Database Setup (Safe Migration Mode)

-- 1. Profiles (System Admin & Doctors)
CREATE TABLE IF NOT EXISTS profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  email TEXT UNIQUE,
  full_name TEXT,
  role TEXT DEFAULT 'doctor' CHECK (role IN ('admin', 'doctor')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Trigger to handle new user signup automatically
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, email, full_name, role)
  VALUES (new.id, new.email, new.raw_user_meta_data->>'full_name', 'doctor');
  RETURN new;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

-- Check and create trigger
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgname = 'on_auth_user_created') THEN
    CREATE TRIGGER on_auth_user_created
      AFTER INSERT ON auth.users
      FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();
  END IF;
END $$;

-- 2. Clinics (Tenants)
CREATE TABLE IF NOT EXISTS clinics (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  clinic_name TEXT NOT NULL,
  specialty TEXT,
  owner_id UUID REFERENCES profiles(id) ON DELETE CASCADE, -- Nullable for MVP
  bot_token TEXT,
  calendar_id TEXT,
  system_prompt TEXT DEFAULT 'You are a helpful medical assistant.',
  status TEXT DEFAULT 'active' CHECK (status IN ('active', 'inactive', 'suspended')),
  subscription_expiry TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Migration: Ensure owner_id is nullable (for running demo)
ALTER TABLE clinics ALTER COLUMN owner_id DROP NOT NULL;

-- 3. Patients
CREATE TABLE IF NOT EXISTS patients (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  phone_number TEXT NOT NULL,
  full_name TEXT,
  age INTEGER,
  medical_history TEXT,
  last_interaction TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Migration: Add missing clinic_id to patients if not exists
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'patients' AND column_name = 'clinic_id') THEN
    ALTER TABLE patients ADD COLUMN clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE;
  END IF;
END $$;

-- 4. Appointments
CREATE TABLE IF NOT EXISTS appointments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  appointment_date TIMESTAMP WITH TIME ZONE NOT NULL,
  chief_complaint TEXT,
  source TEXT DEFAULT 'bot' CHECK (source IN ('bot', 'web', 'manual')),
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'cancelled', 'completed', 'no-show')),
  google_event_id TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- Migration: Add missing columns to appointments if they don't exist
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'appointments' AND column_name = 'clinic_id') THEN
    ALTER TABLE appointments ADD COLUMN clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE;
  END IF;
  
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'appointments' AND column_name = 'patient_id') THEN
    ALTER TABLE appointments ADD COLUMN patient_id UUID REFERENCES patients(id) ON DELETE CASCADE;
  END IF;
END $$;

-- 5. Enable RLS
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE clinics ENABLE ROW LEVEL SECURITY;
ALTER TABLE patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;

-- 6. Recreate Policies (Drop first to avoid conflicts)

-- Profiles
DROP POLICY IF EXISTS "Users can view their own profile" ON profiles;
CREATE POLICY "Users can view their own profile" ON profiles FOR SELECT USING (auth.uid() = id);

-- Clinics
DROP POLICY IF EXISTS "Doctors can view/edit their own clinic" ON clinics;
DROP POLICY IF EXISTS "Admins can view all (mock)" ON clinics;
DROP POLICY IF EXISTS "Admins can insert (mock)" ON clinics;

CREATE POLICY "Doctors can view/edit their own clinic" ON clinics FOR ALL USING (auth.uid() = owner_id);
CREATE POLICY "Admins can view all (mock)" ON clinics FOR SELECT USING (true);
CREATE POLICY "Admins can insert (mock)" ON clinics FOR INSERT WITH CHECK (true);

-- Patients
DROP POLICY IF EXISTS "Doctors can view their own patients" ON patients;
CREATE POLICY "Doctors can view their own patients" ON patients FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = patients.clinic_id AND (owner_id = auth.uid() OR owner_id IS NULL))
);

-- Appointments
DROP POLICY IF EXISTS "Doctors can manage their appointments" ON appointments;
CREATE POLICY "Doctors can manage their appointments" ON appointments FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = appointments.clinic_id AND (owner_id = auth.uid() OR owner_id IS NULL))
);
