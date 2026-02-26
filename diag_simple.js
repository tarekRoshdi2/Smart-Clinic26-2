const { createClient } = require('@supabase/supabase-js');
const fs = require('fs');

const supabaseUrl = 'https://dzraizczbionzhwjwfgc.supabase.co';
const serviceRole = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImR6cmFpemN6Ymlvbnpod2p3ZmdjIiwicm9sZSI6InNlcnZpY2Vfcm9sZSIsImlhdCI6MTc3MTQyNDcxNCwiZXhwIjoyMDg3MDAwNzE0fQ.q8QsDkKivvSllQRtJ9_7vxxdkKDYNIet5tmt1kIBXc4';

async function diagnose() {
    let log = "--- Simple Diagnostic Report ---\n";
    const supabase = createClient(supabaseUrl, serviceRole);

    try {
        const { data, error } = await supabase.from('clinic_services').select('*').limit(1);
        if (error) log += `Table check error: ${error.message}\n`;
        else log += `clinic_services table exists.\n`;

        const { data: p, error: pe } = await supabase.from('profiles').select('email, role').eq('email', 'tarkroshdi@gmail.com');
        if (pe) log += `Profile check error: ${pe.message}\n`;
        else log += `User role: ${JSON.stringify(p)}\n`;

    } catch (e) {
        log += `Exception: ${e.message}\n`;
    } finally {
        fs.writeFileSync('diag_simple.txt', log);
        process.exit(0);
    }
}

diagnose();
