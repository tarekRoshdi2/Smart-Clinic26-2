-- Migration for storing WhatsApp Multi-Device Sessions in Supabase

CREATE TABLE IF NOT EXISTS public.whatsapp_sessions (
    id UUID PRIMARY KEY DEFAULT uuid_generate_v4(),
    clinic_id UUID REFERENCES public.clinics(id) ON DELETE CASCADE UNIQUE NOT NULL,
    phone_number_id TEXT,
    access_token TEXT,
    verify_token TEXT,
    status TEXT DEFAULT 'disconnected', -- 'connected', 'disconnected', 'error'
    last_connected_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT NOW(),
    updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- Enable RLS
ALTER TABLE public.whatsapp_sessions ENABLE ROW LEVEL SECURITY;

-- Policies
CREATE POLICY "Enable read for authenticated clinic owners" ON public.whatsapp_sessions
    FOR SELECT TO authenticated
    USING (
      EXISTS (
        SELECT 1 FROM public.clinics
        WHERE clinics.id = whatsapp_sessions.clinic_id AND clinics.owner_id = auth.uid()
      )
    );

CREATE POLICY "Enable insert/update for service role only" ON public.whatsapp_sessions
    FOR ALL TO service_role
    USING (true)
    WITH CHECK (true);

-- Trigger for updated_at
CREATE OR REPLACE FUNCTION update_whatsapp_sessions_updated_at()
RETURNS TRIGGER AS $$
BEGIN
   NEW.updated_at = NOW();
   RETURN NEW;
END;
$$ LANGUAGE plpgsql;

DROP TRIGGER IF EXISTS trg_whatsapp_sessions_updated_at ON public.whatsapp_sessions;
CREATE TRIGGER trg_whatsapp_sessions_updated_at
BEFORE UPDATE ON public.whatsapp_sessions
FOR EACH ROW
EXECUTE FUNCTION update_whatsapp_sessions_updated_at();

-- Add AI System Prompt to Clinics if it doesn't exist
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='clinics' AND column_name='system_prompt') THEN
        ALTER TABLE public.clinics ADD COLUMN system_prompt TEXT DEFAULT 'أنت مساعد شخصي ذكي لهذه العيادة. أجب باختصار واحترافية.';
    END IF;
    
    IF NOT EXISTS (SELECT 1 FROM information_schema.columns WHERE table_schema='public' AND table_name='clinics' AND column_name='booking_duration') THEN
        ALTER TABLE public.clinics ADD COLUMN booking_duration INTEGER DEFAULT 30;
    END IF;
END $$;
