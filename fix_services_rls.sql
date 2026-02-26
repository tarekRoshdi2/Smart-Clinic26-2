-- 1. Explicitly allow Admins to Manage Clinic Services
DROP POLICY IF EXISTS "Super Admins can manage all clinic services" ON clinic_services;
DROP POLICY IF EXISTS "Super Admins can view all clinic services" ON clinic_services;

CREATE POLICY "Admins have full access to clinic_services" ON clinic_services
FOR ALL 
TO authenticated
USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
)
WITH CHECK (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
);

-- 2. Explicitly allow Doctors to Manage their own Services (with WITH CHECK)
DROP POLICY IF EXISTS "Doctors can manage their own clinic services" ON clinic_services;
CREATE POLICY "Doctors can manage their own clinic services" ON clinic_services
FOR ALL
TO authenticated
USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = clinic_services.clinic_id AND owner_id = auth.uid())
)
WITH CHECK (
    EXISTS (SELECT 1 FROM clinics WHERE id = clinic_services.clinic_id AND owner_id = auth.uid())
);

-- 3. Verify Admin Role (just to be 100% sure for the logged-in user)
UPDATE profiles SET role = 'admin' WHERE email = 'tarkroshdi@gmail.com';
