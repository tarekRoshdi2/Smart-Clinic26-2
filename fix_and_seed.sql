-- 1. Fix Missing Columns in Patients Table (This caused the error)
DO $$
BEGIN
    ALTER TABLE patients ADD COLUMN IF NOT EXISTS full_name TEXT;
    ALTER TABLE patients ADD COLUMN IF NOT EXISTS age INTEGER;
    ALTER TABLE patients ADD COLUMN IF NOT EXISTS medical_history TEXT;
    ALTER TABLE patients ADD COLUMN IF NOT EXISTS last_interaction TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now());
    ALTER TABLE patients ADD COLUMN IF NOT EXISTS clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE;
END $$;

-- 2. Ensure Messages Table Exists (Just in case you missed the last step)
CREATE TABLE IF NOT EXISTS messages (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE NOT NULL,
  patient_id UUID REFERENCES patients(id) ON DELETE CASCADE,
  sender_type TEXT CHECK (sender_type IN ('user', 'bot', 'doctor')),
  content TEXT,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
  is_read BOOLEAN DEFAULT false
);

-- Enable RLS for messages
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;

-- 3. Make tarekroshdi@gmail.com an Admin
UPDATE profiles
SET role = 'admin'
WHERE email = 'tarekroshdi@gmail.com';

-- 4. Seed Data for Demo Doctor
DO $$
DECLARE
    target_email TEXT := 'tarekroshdi@gmail.com'; 
    doctor_id UUID;
    clinic_id_var UUID;
    patient1_id UUID;
    patient2_id UUID;
    patient3_id UUID;
BEGIN
    -- Get User ID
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

        -- If clinic already existed, get its ID
        IF clinic_id_var IS NULL THEN
            SELECT id INTO clinic_id_var FROM clinics WHERE owner_id = doctor_id LIMIT 1;
        END IF;

        -- B. Create Patients
        -- Patient 1
        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id_var, 'أحمد محمود', '01012345678', 35, 'يعاني من ارتفاع ضغط الدم. أخذ دواء Concor 5mg.', NOW() - INTERVAL '2 hours')
        RETURNING id INTO patient1_id;

        -- Patient 2
        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id_var, 'سارة علي', '01122334455', 28, 'حساسية صدرية موسمية. تستخدم بخاخ Ventolin.', NOW() - INTERVAL '1 day')
        RETURNING id INTO patient2_id;

        -- Patient 3
        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id_var, 'محمد حسن', '01233445566', 50, 'متابعة سكر تراكمي. آخر قياس 7.5.', NOW() - INTERVAL '3 days')
        RETURNING id INTO patient3_id;

        -- C. Create Appointments
        -- Past Appointment
        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id_var, patient1_id, NOW() - INTERVAL '2 days' + INTERVAL '18 hours', 'completed', 'متابعة الضغط', 'bot');

        -- Today's Appointment
        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id_var, patient2_id, NOW() + INTERVAL '4 hours', 'confirmed', 'كحة مستمرة', 'web');

        -- Tomorrow's Appointment
        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id_var, patient3_id, NOW() + INTERVAL '1 day' + INTERVAL '19 hours', 'confirmed', 'تحليل سكر', 'manual');

        -- D. Create Messages (Chat History)
        INSERT INTO messages (clinic_id, patient_id, sender_type, content, is_read, created_at) VALUES
        (clinic_id_var, patient1_id, 'user', 'السلام عليكم يا دكتور', true, NOW() - INTERVAL '2 hours' - INTERVAL '5 minutes'),
        (clinic_id_var, patient1_id, 'bot', 'وعليكم السلام، أهلاً بك في عيادة د. طارق. كيف يمكنني مساعدتك؟', true, NOW() - INTERVAL '2 hours' - INTERVAL '4 minutes'),
        (clinic_id_var, patient1_id, 'user', 'عندي صداع ومحتاج أجي النهاردة', false, NOW() - INTERVAL '2 hours');

    END IF;
END $$;
