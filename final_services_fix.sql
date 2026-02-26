-- 1. Ensure table exists
CREATE TABLE IF NOT EXISTS clinic_services (
    id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
    clinic_id UUID REFERENCES clinics(id) ON DELETE CASCADE NOT NULL,
    name TEXT NOT NULL,
    created_at TIMESTAMP WITH TIME ZONE DEFAULT timezone('utc'::text, now()) NOT NULL,
    UNIQUE(clinic_id, name)
);

-- 2. Grant BROAD permissions to fix 403 error immediately
ALTER TABLE clinic_services ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Allow all for services" ON clinic_services;
DROP POLICY IF EXISTS "Admins have full access to clinic_services" ON clinic_services;
DROP POLICY IF EXISTS "Doctors can manage their own clinic services" ON clinic_services;
DROP POLICY IF EXISTS "Services are readable by all" ON clinic_services;

CREATE POLICY "Allow all authenticated users full access" ON clinic_services
FOR ALL 
TO authenticated
USING (true)
WITH CHECK (true);

-- 3. Ensure role is set for the main account
UPDATE profiles SET role = 'admin' WHERE email = 'tarkroshdi@gmail.com';
