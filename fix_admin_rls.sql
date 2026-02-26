-- Fix RLS for Clinics
DROP POLICY IF EXISTS "Super Admins can view all clinics" ON clinics;
CREATE POLICY "Super Admins can manage all clinics" ON clinics
  FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );

-- Fix RLS for Patients
DROP POLICY IF EXISTS "Doctors can view their own clinic patients" ON patients;
CREATE POLICY "Super Admins can manage all patients" ON patients
  FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );
CREATE POLICY "Doctors can manage their own clinic patients" ON patients
  FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = patients.clinic_id AND owner_id = auth.uid())
  );

-- Fix RLS for Appointments
DROP POLICY IF EXISTS "Doctors can manage their own clinic appointments" ON appointments;
CREATE POLICY "Super Admins can manage all appointments" ON appointments
  FOR ALL USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
  );
CREATE POLICY "Doctors can manage their own clinic appointments" ON appointments
  FOR ALL USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = appointments.clinic_id AND owner_id = auth.uid())
  );

-- Fix RLS for Clinic Services (already has admin policy but let's be sure)
DROP POLICY IF EXISTS "Super Admins can view all clinic services" ON clinic_services;
CREATE POLICY "Super Admins can manage all clinic services" ON clinic_services
    FOR ALL USING (
        EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
    );
