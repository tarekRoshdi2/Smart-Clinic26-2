-- Database Schema for Smart Medical Secretary AI SaaS
-- Based on roadmap.txt specifications

-- 1. Profiles (System Admin & Doctors)
CREATE TABLE profiles (
  id UUID REFERENCES auth.users ON DELETE CASCADE PRIMARY KEY,
  email TEXT UNIQUE NOT NULL,
  full_name TEXT,
  role TEXT DEFAULT 'doctor' CHECK (role IN ('admin', 'doctor')),
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 2. Clinics (Tenants) - Was 'workspaces'
CREATE TABLE clinics (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  clinic_name TEXT NOT NULL,
  specialty TEXT, -- e.g., 'Dentist', 'Dermatology'
  owner_id UUID REFERENCES profiles(id) ON DELETE CASCADE, -- Made nullable for MVP Demo
  
  -- Service Configurations
  bot_token TEXT, -- WhatsApp/Telegram Token unique to this clinic
  calendar_id TEXT, -- Google Calendar ID associated with this clinic
  system_prompt TEXT DEFAULT 'You are a helpful medical assistant.', -- Custom AI Persona
  
  -- Status & Subscription
  status TEXT DEFAULT 'active' CHECK (status IN ('active', 'inactive', 'suspended')),
  subscription_expiry TIMESTAMP WITH TIME ZONE,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 3. Patients (Multi-tenant CRM)
CREATE TABLE patients (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE NOT NULL,
  
  -- Patient Details
  phone_number TEXT NOT NULL,
  full_name TEXT,
  age INTEGER,
  
  -- AI Memory
  medical_history TEXT, -- Summary of past interactions/complaints
  last_interaction TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()),
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  
  -- Ensure a patient is unique per clinic (but can exist in multiple clinics)
  UNIQUE(clinic_id, phone_number)
);

-- 4. Appointments (Booking Engine)
CREATE TABLE appointments (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE NOT NULL,
  patient_id UUID REFERENCES patients(id) ON DELETE CASCADE NOT NULL,
  
  -- Appointment Details
  appointment_date TIMESTAMP WITH TIME ZONE NOT NULL,
  chief_complaint TEXT, -- Extracted AI summary of why they are coming
  source TEXT DEFAULT 'bot' CHECK (source IN ('bot', 'web', 'manual')),
  
  -- Status Flow
  status TEXT DEFAULT 'pending' CHECK (status IN ('pending', 'confirmed', 'cancelled', 'completed', 'no-show')),
  
  -- External Sync
  google_event_id TEXT,
  
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL
);

-- 5. Row Level Security (RLS) Policies
ALTER TABLE profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE clinics ENABLE ROW LEVEL SECURITY;
ALTER TABLE patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;

-- Profiles Policies
CREATE POLICY "Users can view their own profile" ON profiles
  FOR SELECT USING (auth.uid() = id);

-- Clinics Policies
CREATE POLICY "Doctors can view and edit their own clinic" ON clinics
  FOR ALL USING (auth.uid() = owner_id);

CREATE POLICY "Super Admins can view all clinics" ON clinics
  FOR SELECT USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- Patients Policies
CREATE POLICY "Doctors can view their own clinic patients" ON patients
  FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = patients.clinic_id AND owner_id = auth.uid())
  );

-- Appointments Policies
CREATE POLICY "Doctors can manage their own clinic appointments" ON appointments
  FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = appointments.clinic_id AND owner_id = auth.uid())
  );
