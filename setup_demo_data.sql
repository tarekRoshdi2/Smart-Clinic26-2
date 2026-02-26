-- 1. Make tarekroshdi@gmail.com an Admin
UPDATE profiles
SET role = 'admin'
WHERE email = 'tarekroshdi@gmail.com';

-- 2. Seed Data for a Demo Doctor (Change email below to the doctor you want to seed)
DO $$
DECLARE
    target_email TEXT := 'tarekroshdi@gmail.com'; -- ⚠️ CHANGE THIS if seeding another user
    doctor_id UUID;
    clinic_id UUID;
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
        ON CONFLICT DO NOTHING -- Avoid duplicate if run twice
        RETURNING id INTO clinic_id;

        -- If clinic already existed, get its ID
        IF clinic_id IS NULL THEN
            SELECT id INTO clinic_id FROM clinics WHERE owner_id = doctor_id LIMIT 1;
        END IF;

        -- B. Create Patients
        -- Patient 1
        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id, 'أحمد محمود', '01012345678', 35, 'يعاني من ارتفاع ضغط الدم. أخذ دواء Concor 5mg.', NOW() - INTERVAL '2 hours')
        RETURNING id INTO patient1_id;

        -- Patient 2
        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id, 'سارة علي', '01122334455', 28, 'حساسية صدرية موسمية. تستخدم بخاخ Ventolin.', NOW() - INTERVAL '1 day')
        RETURNING id INTO patient2_id;

        -- Patient 3
        INSERT INTO patients (clinic_id, full_name, phone_number, age, medical_history, last_interaction)
        VALUES (clinic_id, 'محمد حسن', '01233445566', 50, 'متابعة سكر تراكمي. آخر قياس 7.5.', NOW() - INTERVAL '3 days')
        RETURNING id INTO patient3_id;

        -- C. Create Appointments
        -- Past Appointment
        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id, patient1_id, NOW() - INTERVAL '2 days' + INTERVAL '18 hours', 'completed', 'متابعة الضغط', 'bot');

        -- Today's Appointment
        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id, patient2_id, NOW() + INTERVAL '4 hours', 'confirmed', 'كحة مستمرة', 'web');

        -- Tomorrow's Appointment
        INSERT INTO appointments (clinic_id, patient_id, appointment_date, status, chief_complaint, source)
        VALUES (clinic_id, patient3_id, NOW() + INTERVAL '1 day' + INTERVAL '19 hours', 'confirmed', 'تحليل سكر', 'manual');

        -- D. Create Messages (Chat History)
        -- Chat for Patient 1 (Ahmed)
        INSERT INTO messages (clinic_id, patient_id, sender_type, content, is_read, created_at) VALUES
        (clinic_id, patient1_id, 'user', 'السلام عليكم يا دكتور', true, NOW() - INTERVAL '2 hours' - INTERVAL '5 minutes'),
        (clinic_id, patient1_id, 'bot', 'وعليكم السلام، أهلاً بك في عيادة د. طارق. كيف يمكنني مساعدتك؟', true, NOW() - INTERVAL '2 hours' - INTERVAL '4 minutes'),
        (clinic_id, patient1_id, 'user', 'عندي صداع ومحتاج أجي النهاردة', false, NOW() - INTERVAL '2 hours');

    END IF;
END $$;
