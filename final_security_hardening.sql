-- ===================================================
-- FINAL SECURITY HARDENING - MULTI-TENANCY ISOLATION
-- ===================================================
-- This script ensures that EVERY table in the system 
-- strictly enforces isolation by clinic_id/owner_id.

-- 1. Hardening CLINIC_SERVICES (Identified Leak)
-- ---------------------------------------------------
ALTER TABLE clinic_services ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "Allow all authenticated users full access" ON clinic_services;
DROP POLICY IF EXISTS "Allow all for services" ON clinic_services;
DROP POLICY IF EXISTS "Services are readable by all" ON clinic_services;
DROP POLICY IF EXISTS "Doctors can manage their own clinic services" ON clinic_services;
DROP POLICY IF EXISTS "Admins have full access to clinic_services" ON clinic_services;

-- Policy for Doctors (Owner only)
CREATE POLICY "Doctors manage their own services" ON clinic_services
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = clinic_services.clinic_id AND owner_id = auth.uid())
)
WITH CHECK (
    EXISTS (SELECT 1 FROM clinics WHERE id = clinic_services.clinic_id AND owner_id = auth.uid())
);

-- Policy for Super Admins
CREATE POLICY "Admins manage all services" ON clinic_services
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
);

-- 2. Hardening PATIENTS
-- ---------------------------------------------------
DROP POLICY IF EXISTS "Doctors can view their own clinic patients" ON patients;
DROP POLICY IF EXISTS "Doctors can manage their own clinic patients" ON patients;
DROP POLICY IF EXISTS "Super Admins can manage all patients" ON patients;

CREATE POLICY "Doctors manage their own patients" ON patients
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = patients.clinic_id AND owner_id = auth.uid())
)
WITH CHECK (
    EXISTS (SELECT 1 FROM clinics WHERE id = patients.clinic_id AND owner_id = auth.uid())
);

CREATE POLICY "Admins manage all patients" ON patients
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
);

-- 3. Hardening APPOINTMENTS
-- ---------------------------------------------------
DROP POLICY IF EXISTS "Doctors can manage their own clinic appointments" ON appointments;
DROP POLICY IF EXISTS "Super Admins can manage all appointments" ON appointments;

CREATE POLICY "Doctors manage their own appointments" ON appointments
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = appointments.clinic_id AND owner_id = auth.uid())
)
WITH CHECK (
    EXISTS (SELECT 1 FROM clinics WHERE id = appointments.clinic_id AND owner_id = auth.uid())
);

CREATE POLICY "Admins manage all appointments" ON appointments
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
);

-- 4. Hardening MESSAGES
-- ---------------------------------------------------
DROP POLICY IF EXISTS "Doctors can view clinic messages" ON messages;
DROP POLICY IF EXISTS "Doctors can insert messages" ON messages;

CREATE POLICY "Doctors manage clinic messages" ON messages
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM clinics WHERE id = messages.clinic_id AND owner_id = auth.uid())
)
WITH CHECK (
    EXISTS (SELECT 1 FROM clinics WHERE id = messages.clinic_id AND owner_id = auth.uid())
);

-- 5. Hardening CLINICS
-- ---------------------------------------------------
DROP POLICY IF EXISTS "Doctors can view and edit their own clinic" ON clinics;
DROP POLICY IF EXISTS "Super Admins can manage all clinics" ON clinics;

CREATE POLICY "Doctors manage their own clinic" ON clinics
FOR ALL TO authenticated
USING (auth.uid() = owner_id)
WITH CHECK (auth.uid() = owner_id);

CREATE POLICY "Admins manage all clinics" ON clinics
FOR ALL TO authenticated
USING (
    EXISTS (SELECT 1 FROM profiles WHERE id = auth.uid() AND role = 'admin')
);

-- 6. Hardening PROFILES (Self-management only, no role editing)
-- ---------------------------------------------------
DROP POLICY IF EXISTS "Users can view their own profile" ON profiles;
CREATE POLICY "Users can view and update own profile basics" ON profiles
FOR SELECT TO authenticated
USING (auth.uid() = id);

-- Prevent doctors from changing their own role via RLS if they try a direct update
CREATE POLICY "Users cannot change own role" ON profiles
FOR UPDATE TO authenticated
USING (auth.uid() = id)
WITH CHECK (role = (SELECT role FROM profiles WHERE id = auth.uid()));

-- ===================================================
-- END OF HARDENING
-- ===================================================
