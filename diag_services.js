const { createClient } = require('@supabase/supabase-js');
const fs = require('fs');

const supabaseUrl = 'https://dzraizczbionzhwjwfgc.supabase.co';
const serviceRole = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImR6cmFpemN6Ymlvbnpod2p3ZmdjIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc3MTQyNDcxNCwiZXhwIjoyMDg3MDAwNzE0fQ.q8QsDkKivvSllQRtJ9_7vxxdkKDYNIet5tmt1kIBXc4';

async function diagnose() {
    let log = "--- Diagnostic Report ---\n";
    const supabase = createClient(supabaseUrl, serviceRole);

    // 1. Check if clinic_services table exists and its structure
    try {
        const { data: cols, error: colErr } = await supabase.rpc('get_table_columns', { table_name: 'clinic_services' });
        if (colErr) {
            // Fallback: try to select
            const { data: test, error: testErr } = await supabase.from('clinic_services').select('*').limit(1);
            if (testErr) {
                log += `clinic_services table error: ${testErr.message}\n`;
            } else {
                log += `clinic_services table exists. Sample: ${JSON.stringify(test)}\n`;
            }
        } else {
            log += `clinic_services columns: ${JSON.stringify(cols)}\n`;
        }
    } catch (e) {
        log += `Error checking table: ${e.message}\n`;
    }

    // 2. Look at ALL policies on clinic_services (if possible via SQL)
    try {
        const { data: policies, error: polErr } = await supabase.rpc('get_policies', { table_name: 'clinic_services' });
        if (polErr) log += `Could not fetch policies via RPC: ${polErr.message}\n`;
        else log += `Policies: ${JSON.stringify(policies)}\n`;
    } catch (e) { }

    // 3. Check the profiles table for the admin user
    const { data: p, error: pe } = await supabase.from('profiles').select('*');
    if (pe) log += `Profile Error: ${pe.message}\n`;
    else log += `Profiles: ${JSON.stringify(p.map(x => ({ email: x.email, role: x.role, id: x.id })))}\n`;

    fs.writeFileSync('diag_services.txt', log);
    process.exit(0);
}

diagnose();
