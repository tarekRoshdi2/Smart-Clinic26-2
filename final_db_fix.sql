-- 1. FIX: Remove conflicting legacy columns with CASCADE (This solves the dependency issue)
DO $$ 
BEGIN
    -- Drop workspace_id for patients (CASCADE will drop dependent policies)
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'patients' AND column_name = 'workspace_id') THEN
        ALTER TABLE patients DROP COLUMN workspace_id CASCADE;
    END IF;

    -- Drop workspace_id for appointments (CASCADE will drop dependent policies)
    IF EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'appointments' AND column_name = 'workspace_id') THEN
        ALTER TABLE appointments DROP COLUMN workspace_id CASCADE;
    END IF;

    -- Ensure clinic_id exists (for patients)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'patients' AND column_name = 'clinic_id') THEN
        ALTER TABLE patients ADD COLUMN clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE;
    END IF;
    
    -- Ensure other columns exist (for patients)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'patients' AND column_name = 'full_name') THEN
        ALTER TABLE patients ADD COLUMN full_name TEXT;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'patients' AND column_name = 'age') THEN
        ALTER TABLE patients ADD COLUMN age INTEGER;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'patients' AND column_name = 'medical_history') THEN
        ALTER TABLE patients ADD COLUMN medical_history TEXT;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'patients' AND column_name = 'last_interaction') THEN
        ALTER TABLE patients ADD COLUMN last_interaction TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now());
    END IF;
    
     -- Ensure clinic_id exists (for appointments)
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'appointments' AND column_name = 'clinic_id') THEN
        ALTER TABLE appointments ADD COLUMN clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE;
    END IF;
    
    -- Ensure other columns exist (for appointments) -- MISSING ONES ADDED HERE
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'appointments' AND column_name = 'chief_complaint') THEN
        ALTER TABLE appointments ADD COLUMN chief_complaint TEXT;
    END IF;

    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'appointments' AND column_name = 'source') THEN
        ALTER TABLE appointments ADD COLUMN source TEXT DEFAULT 'bot';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_name = 'appointments' AND column_name = 'status') THEN
        ALTER TABLE appointments ADD COLUMN status TEXT DEFAULT 'pending';
    END IF;

END $$;

-- 2. RECREATE POLICIES (Since CASCADE might have dropped them)
ALTER TABLE patients ENABLE ROW LEVEL SECURITY;
ALTER TABLE appointments ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Doctors can view their own patients" ON patients;
CREATE POLICY "Doctors can view their own patients" ON patients 
FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = patients.clinic_id AND (owner_id = auth.uid() OR owner_id IS NULL))
);

DROP POLICY IF EXISTS "Doctors can manage their appointments" ON appointments;
CREATE POLICY "Doctors can manage their appointments" ON appointments 
FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = appointments.clinic_id AND (owner_id = auth.uid() OR owner_id IS NULL))
);

-- 3. Ensure Messages Table Exists
CREATE TABLE IF NOT EXISTS messages (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE NOT NULL,
  patient_id UUID REFERENCES patients(id) ON DELETE CASCADE,
  sender_type TEXT CHECK (sender_type IN ('user', 'bot', 'doctor')),
  content TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  is_read BOOLEAN DEFAULT false
);

ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Doctors can view clinic messages" ON messages;
CREATE POLICY "Doctors can view clinic messages" ON messages 
FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = messages.clinic_id AND (owner_id = auth.uid() OR owner_id IS NULL))
);


-- 4. Make tarekroshdi@gmail.com an Admin
UPDATE profiles
SET role = 'admin'
WHERE email = 'tarekroshdi@gmail.com';

-- 5. Seed Data (Now safe to run)
DO $$
DECLARE
    target_email TEXT := 'tarekroshdi@gmail.com'; 
    doctor_id UUID;
    clinic_id_var UUID;
    patient1_id UUID;
    patient2_id UUID;
    patient3_id UUID;
BEGIN
    SELECT id INTO doctor_id FROM auth.users WHERE email = target_email;

    IF doctor_id IS NOT NULL THEN
        
        -- A. Create Clinic
        INSERT INTO clinics (clinic_name, specialty, owner_id, system_prompt, status)
        VALUES (
            'عيادة د. طارق رشدي التخصصية',
            'باطنة وقلب',
            doctor_id,
            'أنت مساعد طبي ذكي لعيادة د. طارق. تخصص الباطنة والقلب. سعر الكشف 300 جنيه. المواعيد من 6 مساءاً.',
            'active'
        )
        ON CONFLICT DO NOTHING 
        RETURNING id INTO clinic_id_var;

        IF clinic_id_var IS NULL THEN
            SELECT id INTO clinic_id_var FROM clinics WHERE owner_id = doctor_id LIMIT 1;
        END IF;

        -- B. Create Patients
        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id_var, 'أحمد محمود', '01012345678', 35, 'يعاني من ارتفاع ضغط الدم. أخذ دواء Concor 5mg.', NOW() - INTERVAL '2 hours')
        RETURNING id INTO patient1_id;

        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id_var, 'سارة علي', '01122334455', 28, 'حساسية صدرية موسمية. تستخدم بخاخ Ventolin.', NOW() - INTERVAL '1 day')
        RETURNING id INTO patient2_id;

        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id_var, 'محمد حسن', '01233445566', 50, 'متابعة سكر تراكمي. آخر قياس 7.5.', NOW() - INTERVAL '3 days')
        RETURNING id INTO patient3_id;

        -- C. Create Appointments
        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id_var, patient1_id, NOW() - INTERVAL '2 days' + INTERVAL '18 hours', 'completed', 'متابعة الضغط', 'bot');

        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id_var, patient2_id, NOW() + INTERVAL '4 hours', 'confirmed', 'كحة مستمرة', 'web');

        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id_var, patient3_id, NOW() + INTERVAL '1 day' + INTERVAL '19 hours', 'confirmed', 'تحليل سكر', 'manual');

        -- D. Create Messages (Chat History)
        INSERT INTO messages (clinic_id, patient_id, sender_type, content, is_read, created_at) VALUES
        (clinic_id_var, patient1_id, 'user', 'السلام عليكم يا دكتور', true, NOW() - INTERVAL '2 hours' - INTERVAL '5 minutes'),
        (clinic_id_var, patient1_id, 'bot', 'وعليكم السلام، أهلاً بك في عيادة د. طارق. كيف يمكنني مساعدتك؟', true, NOW() - INTERVAL '2 hours' - INTERVAL '4 minutes'),
        (clinic_id_var, patient1_id, 'user', 'عندي صداع ومحتاج أجي النهاردة', false, NOW() - INTERVAL '2 hours');

    END IF;
END $$;
