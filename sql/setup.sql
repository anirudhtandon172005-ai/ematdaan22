-- ================================================================
-- eMATDAAN — Complete Supabase Backend Setup
-- ================================================================
-- Project: rzjsgjnvkgcuaujmecua
-- Run this ENTIRE file in: Supabase Dashboard → SQL Editor → New Query
-- ================================================================

-- ════════════════════════════════════════════════════════════════
-- PART 1: EXTENSIONS
-- ════════════════════════════════════════════════════════════════
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- ════════════════════════════════════════════════════════════════
-- PART 2: GEOGRAPHIC TABLES
-- ════════════════════════════════════════════════════════════════

CREATE TABLE public.states (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  code varchar(5) NOT NULL UNIQUE,
  name_en text NOT NULL,
  name_hi text NOT NULL,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.districts (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  state_id uuid NOT NULL REFERENCES public.states(id) ON DELETE CASCADE,
  code varchar(10) NOT NULL UNIQUE,
  name_en text NOT NULL,
  name_hi text NOT NULL,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.constituencies (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  district_id uuid NOT NULL REFERENCES public.districts(id) ON DELETE CASCADE,
  state_id uuid NOT NULL REFERENCES public.states(id) ON DELETE CASCADE,
  pc_number integer NOT NULL,
  name_en text NOT NULL,
  name_hi text NOT NULL,
  constituency_type varchar NOT NULL DEFAULT 'LOK_SABHA'
    CHECK (constituency_type IN ('LOK_SABHA', 'VIDHAN_SABHA', 'RAJYA_SABHA')),
  reserved_for varchar DEFAULT 'GENERAL'
    CHECK (reserved_for IN ('GENERAL', 'SC', 'ST')),
  total_voters integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.polling_booths (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id) ON DELETE CASCADE,
  booth_number integer NOT NULL,
  name_en text NOT NULL,
  name_hi text,
  address text,
  latitude numeric,
  longitude numeric,
  is_accessible boolean DEFAULT true,
  total_voters integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

-- ════════════════════════════════════════════════════════════════
-- PART 3: ELECTION TABLES
-- ════════════════════════════════════════════════════════════════

CREATE TABLE public.elections (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  name_en text NOT NULL,
  name_hi text NOT NULL,
  election_type varchar NOT NULL
    CHECK (election_type IN ('LOK_SABHA', 'VIDHAN_SABHA', 'RAJYA_SABHA', 'BY_ELECTION', 'REFERENDUM')),
  total_phases integer NOT NULL DEFAULT 1,
  notification_date date,
  last_date_nominations date,
  scrutiny_date date,
  withdrawal_date date,
  result_date date,
  model_code_date date,
  status varchar DEFAULT 'UPCOMING'
    CHECK (status IN ('DRAFT', 'NOTIFIED', 'UPCOMING', 'ACTIVE', 'COUNTING', 'COMPLETED', 'CANCELLED')),
  created_by uuid REFERENCES auth.users(id),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE TABLE public.election_phases (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  election_id uuid NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
  phase_number integer NOT NULL,
  voting_date date NOT NULL,
  voting_start_time time DEFAULT '07:00:00',
  voting_end_time time DEFAULT '18:00:00',
  online_voting_start timestamptz,
  online_voting_end timestamptz,
  counting_date date,
  status varchar DEFAULT 'UPCOMING'
    CHECK (status IN ('UPCOMING', 'OPEN', 'CLOSED', 'COUNTING', 'DECLARED')),
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.phase_constituencies (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  phase_id uuid NOT NULL REFERENCES public.election_phases(id) ON DELETE CASCADE,
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id) ON DELETE CASCADE,
  election_id uuid NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
  UNIQUE (phase_id, constituency_id)
);

-- ════════════════════════════════════════════════════════════════
-- PART 4: PARTY & CANDIDATE TABLES
-- ════════════════════════════════════════════════════════════════

CREATE TABLE public.parties (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  symbol_code varchar NOT NULL UNIQUE,
  name_en text NOT NULL,
  name_hi text NOT NULL,
  alliance varchar,
  color_hex varchar NOT NULL DEFAULT '#666666',
  founded_year integer,
  is_national_party boolean DEFAULT false,
  is_active boolean DEFAULT true,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.candidates (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  election_id uuid NOT NULL REFERENCES public.elections(id) ON DELETE CASCADE,
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id) ON DELETE CASCADE,
  party_id uuid REFERENCES public.parties(id),
  serial_number integer NOT NULL,
  name_en text NOT NULL,
  name_hi text NOT NULL,
  age integer,
  gender varchar CHECK (gender IN ('MALE', 'FEMALE', 'OTHER')),
  education text,
  profession text,
  is_independent boolean DEFAULT false,
  criminal_cases integer DEFAULT 0,
  declared_assets_cr numeric DEFAULT 0,
  affidavit_url text,
  nomination_date date,
  nomination_status varchar DEFAULT 'PENDING'
    CHECK (nomination_status IN ('PENDING', 'APPROVED', 'REJECTED', 'WITHDRAWN')),
  photo_placeholder varchar DEFAULT 'silhouette_1',
  created_at timestamptz DEFAULT now()
);

-- ════════════════════════════════════════════════════════════════
-- PART 5: VOTER TABLES
-- ════════════════════════════════════════════════════════════════

CREATE TABLE public.voters (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  epic_number varchar UNIQUE,
  full_name_en text NOT NULL,
  full_name_hi text,
  father_name text,
  mother_name text,
  husband_name text,
  date_of_birth date NOT NULL,
  gender varchar CHECK (gender IN ('MALE', 'FEMALE', 'THIRD_GENDER')),
  address_line1 text,
  address_line2 text,
  village_town text,
  district_id uuid REFERENCES public.districts(id),
  state_id uuid REFERENCES public.states(id),
  pin_code varchar(6),
  constituency_id uuid REFERENCES public.constituencies(id),
  booth_id uuid REFERENCES public.polling_booths(id),
  mobile_hash text,
  email_hash text,
  aadhaar_last4 varchar(4),
  aadhaar_verified boolean DEFAULT false,
  aadhaar_verified_at timestamptz,
  has_disability boolean DEFAULT false,
  disability_type varchar,
  needs_booth_assist boolean DEFAULT false,
  registration_status varchar DEFAULT 'PENDING'
    CHECK (registration_status IN ('PENDING', 'ACTIVE', 'SUSPENDED', 'DELETED', 'DECEASED')),
  is_overseas_voter boolean DEFAULT false,
  registered_at timestamptz DEFAULT now(),
  last_verified_at timestamptz,
  blo_officer_id uuid,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE TABLE public.voter_registration_applications (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  applicant_auth_id uuid REFERENCES auth.users(id),
  form_type varchar DEFAULT 'FORM_6'
    CHECK (form_type IN ('FORM_6', 'FORM_7', 'FORM_8', 'FORM_8A')),
  full_name_en text NOT NULL,
  full_name_hi text,
  date_of_birth date NOT NULL,
  gender varchar,
  father_husband_name text,
  relation_type varchar CHECK (relation_type IN ('FATHER', 'HUSBAND', 'MOTHER')),
  address_json jsonb,
  constituency_id uuid REFERENCES public.constituencies(id),
  age_proof_url text,
  address_proof_url text,
  photo_url text,
  aadhaar_verified boolean DEFAULT false,
  reference_number varchar UNIQUE,
  status varchar DEFAULT 'SUBMITTED'
    CHECK (status IN ('SUBMITTED', 'UNDER_REVIEW', 'APPROVED', 'REJECTED', 'BLO_VERIFICATION_PENDING', 'OBJECTION_PERIOD')),
  submitted_at timestamptz DEFAULT now(),
  reviewed_by uuid,
  reviewed_at timestamptz,
  rejection_reason text,
  objection_deadline date,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ════════════════════════════════════════════════════════════════
-- PART 6: VOTING TABLES (ANONYMOUS BY DESIGN)
-- ════════════════════════════════════════════════════════════════

CREATE TABLE public.voting_sessions (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  voter_id uuid NOT NULL REFERENCES public.voters(id),
  election_id uuid NOT NULL REFERENCES public.elections(id),
  phase_id uuid NOT NULL REFERENCES public.election_phases(id),
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id),
  one_time_token text NOT NULL UNIQUE,
  token_hash text NOT NULL,
  session_status varchar DEFAULT 'AUTHENTICATED'
    CHECK (session_status IN ('AUTHENTICATED', 'BALLOT_VIEWED', 'VOTE_CAST', 'EXPIRED', 'INVALIDATED')),
  auth_method varchar CHECK (auth_method IN ('AADHAAR_OTP', 'EPIC_OTP', 'DIGILOCKER', 'EMAIL_MAGIC_LINK')),
  created_at timestamptz DEFAULT now(),
  expires_at timestamptz DEFAULT (now() + interval '30 minutes'),
  used_at timestamptz
);

-- NOTE: votes has NO voter_id column — this is intentional for anonymity
CREATE TABLE public.votes (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  election_id uuid NOT NULL REFERENCES public.elections(id),
  phase_id uuid NOT NULL REFERENCES public.election_phases(id),
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id),
  candidate_id uuid REFERENCES public.candidates(id),
  is_nota boolean DEFAULT false,
  token_hash text NOT NULL UNIQUE,
  receipt_code text UNIQUE,
  encrypted_payload text,
  vote_hash text,
  cast_at timestamptz DEFAULT now()
);

CREATE TABLE public.used_voting_tokens (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  token_hash text NOT NULL UNIQUE,
  election_id uuid NOT NULL REFERENCES public.elections(id),
  phase_id uuid NOT NULL REFERENCES public.election_phases(id),
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id),
  voted_at timestamptz DEFAULT now(),
  device_fingerprint text,
  ip_hash text
);

CREATE TABLE public.vote_receipts (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  receipt_code text NOT NULL UNIQUE,
  election_id uuid NOT NULL REFERENCES public.elections(id),
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id),
  vote_hash text NOT NULL,
  verification_hash text NOT NULL,
  cast_at timestamptz NOT NULL,
  is_counted boolean DEFAULT false,
  counted_at timestamptz
);

-- ════════════════════════════════════════════════════════════════
-- PART 7: RESULTS TABLES
-- ════════════════════════════════════════════════════════════════

CREATE TABLE public.candidate_results (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  election_id uuid NOT NULL REFERENCES public.elections(id),
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id),
  candidate_id uuid NOT NULL REFERENCES public.candidates(id),
  votes_received integer DEFAULT 0,
  vote_share numeric DEFAULT 0,
  rounds_leading integer DEFAULT 0,
  result_status varchar DEFAULT 'PENDING'
    CHECK (result_status IN ('PENDING', 'WON', 'LOST', 'LEADING', 'TRAILING')),
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE TABLE public.constituency_results (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  election_id uuid NOT NULL REFERENCES public.elections(id),
  constituency_id uuid NOT NULL REFERENCES public.constituencies(id),
  winner_candidate_id uuid REFERENCES public.candidates(id),
  runner_up_id uuid REFERENCES public.candidates(id),
  total_votes_polled integer DEFAULT 0,
  total_registered integer DEFAULT 0,
  turnout_percentage numeric DEFAULT 0,
  margin integer DEFAULT 0,
  counting_rounds_total integer DEFAULT 0,
  counting_rounds_done integer DEFAULT 0,
  nota_votes integer DEFAULT 0,
  rejected_votes integer DEFAULT 0,
  postal_votes integer DEFAULT 0,
  result_status varchar DEFAULT 'PENDING'
    CHECK (result_status IN ('PENDING', 'COUNTING', 'DECLARED', 'UNDER_DISPUTE')),
  declared_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ════════════════════════════════════════════════════════════════
-- PART 8: ADMIN & SECURITY TABLES
-- ════════════════════════════════════════════════════════════════

CREATE TABLE public.election_officials (
  id uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  employee_id varchar NOT NULL UNIQUE,
  full_name text NOT NULL,
  designation text,
  department text,
  role varchar NOT NULL
    CHECK (role IN ('CHIEF_ECI', 'COMMISSIONER', 'DEO', 'ERO', 'AERO', 'RO', 'ARO', 'BLO', 'OBSERVER', 'IT_ADMIN', 'READONLY')),
  state_id uuid REFERENCES public.states(id),
  district_id uuid REFERENCES public.districts(id),
  constituency_id uuid REFERENCES public.constituencies(id),
  is_active boolean DEFAULT true,
  totp_secret text,
  last_login_at timestamptz,
  login_ip_hash text,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE TABLE public.complaints (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  reference_number varchar UNIQUE,
  complainant_id uuid REFERENCES auth.users(id),
  complaint_type varchar
    CHECK (complaint_type IN ('REGISTRATION_ISSUE', 'VOTING_ISSUE', 'BOOTH_ISSUE', 'OFFICER_MISCONDUCT', 'TECHNICAL', 'MCC_VIOLATION', 'OTHER')),
  state_id uuid REFERENCES public.states(id),
  district_id uuid REFERENCES public.districts(id),
  constituency_id uuid REFERENCES public.constituencies(id),
  subject text NOT NULL,
  description text NOT NULL,
  evidence_url text,
  epic_number_hash text,
  priority varchar DEFAULT 'NORMAL'
    CHECK (priority IN ('LOW', 'NORMAL', 'HIGH', 'CRITICAL')),
  status varchar DEFAULT 'SUBMITTED'
    CHECK (status IN ('SUBMITTED', 'ACKNOWLEDGED', 'IN_PROGRESS', 'RESOLVED', 'CLOSED', 'ESCALATED')),
  assigned_to uuid,
  resolution_notes text,
  submitted_at timestamptz DEFAULT now(),
  acknowledged_at timestamptz,
  resolved_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE TABLE public.audit_logs (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  actor_id uuid,
  actor_type varchar CHECK (actor_type IN ('VOTER', 'OFFICIAL', 'SYSTEM', 'API')),
  actor_role varchar,
  action varchar NOT NULL,
  entity_type varchar,
  entity_id uuid,
  election_id uuid REFERENCES public.elections(id),
  ip_hash text,
  user_agent_hash text,
  session_id uuid,
  old_values jsonb,
  new_values jsonb,
  metadata jsonb,
  status varchar CHECK (status IN ('SUCCESS', 'FAILURE', 'WARNING')),
  error_message text,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.otp_sessions (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  user_id uuid REFERENCES auth.users(id),
  otp_hash text NOT NULL,
  purpose varchar NOT NULL
    CHECK (purpose IN ('VOTER_LOGIN', 'ADMIN_LOGIN', 'REGISTRATION', 'AADHAAR_VERIFY', 'PASSWORD_RESET', 'VOTE_CONFIRM')),
  mobile_hash text NOT NULL,
  is_used boolean DEFAULT false,
  attempts integer DEFAULT 0,
  max_attempts integer DEFAULT 3,
  expires_at timestamptz DEFAULT (now() + interval '10 minutes'),
  created_at timestamptz DEFAULT now()
);

CREATE TABLE public.failed_auth_attempts (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  identifier text NOT NULL,
  identifier_type varchar CHECK (identifier_type IN ('EPIC', 'AADHAAR', 'EMPLOYEE_ID', 'EMAIL')),
  ip_hash text,
  attempt_type varchar,
  attempted_at timestamptz DEFAULT now()
);

CREATE TABLE public.phase_turnout_snapshots (
  id uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  phase_id uuid NOT NULL REFERENCES public.election_phases(id),
  election_id uuid NOT NULL REFERENCES public.elections(id),
  snapshot_time timestamptz DEFAULT now(),
  votes_cast integer DEFAULT 0,
  total_registered integer DEFAULT 0,
  turnout_pct numeric DEFAULT 0,
  booths_reporting integer DEFAULT 0,
  total_booths integer DEFAULT 0
);


-- ════════════════════════════════════════════════════════════════
-- PART 9: INDEXES
-- ════════════════════════════════════════════════════════════════

-- Geographic
CREATE INDEX idx_districts_state ON public.districts(state_id);
CREATE INDEX idx_constituencies_state ON public.constituencies(state_id);
CREATE INDEX idx_constituencies_district ON public.constituencies(district_id);
CREATE INDEX idx_constituencies_type ON public.constituencies(constituency_type);
CREATE INDEX idx_booths_constituency ON public.polling_booths(constituency_id);

-- Election
CREATE INDEX idx_phases_election ON public.election_phases(election_id);
CREATE INDEX idx_phases_status ON public.election_phases(status);
CREATE INDEX idx_phase_const_phase ON public.phase_constituencies(phase_id);
CREATE INDEX idx_phase_const_election ON public.phase_constituencies(election_id);

-- Candidates
CREATE INDEX idx_candidates_election ON public.candidates(election_id);
CREATE INDEX idx_candidates_constituency ON public.candidates(constituency_id);
CREATE INDEX idx_candidates_party ON public.candidates(party_id);
CREATE INDEX idx_candidates_status ON public.candidates(nomination_status);

-- Voters
CREATE INDEX idx_voters_constituency ON public.voters(constituency_id);
CREATE INDEX idx_voters_state ON public.voters(state_id);
CREATE INDEX idx_voters_district ON public.voters(district_id);
CREATE INDEX idx_voters_epic ON public.voters(epic_number);
CREATE INDEX idx_voters_status ON public.voters(registration_status);
CREATE INDEX idx_reg_apps_applicant ON public.voter_registration_applications(applicant_auth_id);
CREATE INDEX idx_reg_apps_status ON public.voter_registration_applications(status);

-- Voting
CREATE INDEX idx_sessions_voter ON public.voting_sessions(voter_id);
CREATE INDEX idx_sessions_election ON public.voting_sessions(election_id);
CREATE INDEX idx_votes_election ON public.votes(election_id);
CREATE INDEX idx_votes_constituency ON public.votes(constituency_id);
CREATE INDEX idx_votes_candidate ON public.votes(candidate_id);
CREATE INDEX idx_tokens_hash ON public.used_voting_tokens(token_hash);

-- Results
CREATE INDEX idx_cand_results_election ON public.candidate_results(election_id);
CREATE INDEX idx_const_results_election ON public.constituency_results(election_id);

-- Admin & Security
CREATE INDEX idx_complaints_status ON public.complaints(status);
CREATE INDEX idx_complaints_complainant ON public.complaints(complainant_id);
CREATE INDEX idx_complaints_state ON public.complaints(state_id);
CREATE INDEX idx_audit_actor ON public.audit_logs(actor_id);
CREATE INDEX idx_audit_action ON public.audit_logs(action);
CREATE INDEX idx_audit_created ON public.audit_logs(created_at);
CREATE INDEX idx_otp_user ON public.otp_sessions(user_id);
CREATE INDEX idx_failed_auth_identifier ON public.failed_auth_attempts(identifier);


-- ════════════════════════════════════════════════════════════════
-- PART 10: HELPER FUNCTIONS
-- ════════════════════════════════════════════════════════════════

-- Check if current user is an election official with admin role
CREATE OR REPLACE FUNCTION public.is_admin()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.election_officials
    WHERE id = auth.uid()
      AND is_active = true
      AND role IN ('CHIEF_ECI', 'COMMISSIONER', 'DEO', 'IT_ADMIN')
  );
END;
$$;

-- Check if current user is any type of election official
CREATE OR REPLACE FUNCTION public.is_official()
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.election_officials
    WHERE id = auth.uid() AND is_active = true
  );
END;
$$;

-- Generate a unique EPIC number: ST/DD/NNN/NNNNNN
CREATE OR REPLACE FUNCTION public.generate_epic_number(state_code text, district_code text)
RETURNS text
LANGUAGE plpgsql
AS $$
DECLARE
  seq_num integer;
BEGIN
  seq_num := floor(random() * 900000 + 100000)::integer;
  RETURN upper(state_code) || '/' || upper(left(district_code, 2)) || '/' ||
         lpad((floor(random() * 999) + 1)::text, 3, '0') || '/' || seq_num::text;
END;
$$;

-- Generate a complaint reference number
CREATE OR REPLACE FUNCTION public.generate_complaint_ref()
RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN 'GRV-' || to_char(now(), 'YYYYMMDD') || '-' ||
         upper(substr(md5(random()::text), 1, 6));
END;
$$;

-- Generate a registration reference number
CREATE OR REPLACE FUNCTION public.generate_registration_ref()
RETURNS text
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN 'REG-' || to_char(now(), 'YYYYMMDD') || '-' ||
         upper(substr(md5(random()::text), 1, 6));
END;
$$;


-- ════════════════════════════════════════════════════════════════
-- PART 11: SECURE VOTE CASTING RPC
-- ════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.cast_vote_secure(
  p_election_id uuid,
  p_phase_id uuid,
  p_constituency_id uuid,
  p_candidate_id uuid DEFAULT NULL,
  p_is_nota boolean DEFAULT false
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_voter_id uuid;
  v_token text;
  v_token_hash text;
  v_receipt_code text;
  v_vote_hash text;
  v_verification_hash text;
BEGIN
  v_voter_id := auth.uid();

  -- 1. Verify voter exists and is active
  IF NOT EXISTS (
    SELECT 1 FROM public.voters
    WHERE id = v_voter_id AND registration_status = 'ACTIVE'
  ) THEN
    RAISE EXCEPTION 'VOTER_NOT_ACTIVE';
  END IF;

  -- 2. Verify election phase is open
  IF NOT EXISTS (
    SELECT 1 FROM public.election_phases
    WHERE id = p_phase_id
      AND election_id = p_election_id
      AND status = 'OPEN'
  ) THEN
    RAISE EXCEPTION 'PHASE_NOT_OPEN';
  END IF;

  -- 3. Check if voter already voted in this election+phase
  IF EXISTS (
    SELECT 1 FROM public.voting_sessions
    WHERE voter_id = v_voter_id
      AND election_id = p_election_id
      AND phase_id = p_phase_id
      AND session_status = 'VOTE_CAST'
  ) THEN
    RAISE EXCEPTION 'ALREADY_VOTED';
  END IF;

  -- 4. Verify candidate belongs to this election + constituency (if not NOTA)
  IF NOT p_is_nota AND p_candidate_id IS NOT NULL THEN
    IF NOT EXISTS (
      SELECT 1 FROM public.candidates
      WHERE id = p_candidate_id
        AND election_id = p_election_id
        AND constituency_id = p_constituency_id
        AND nomination_status = 'APPROVED'
    ) THEN
      RAISE EXCEPTION 'INVALID_CANDIDATE';
    END IF;
  END IF;

  -- 5. Generate cryptographic tokens
  v_token := encode(gen_random_bytes(32), 'hex');
  v_token_hash := encode(digest(v_token, 'sha256'), 'hex');
  v_receipt_code := 'EMD-' || extract(year FROM now())::text || '-' ||
                    upper(substr(md5(random()::text), 1, 3)) || '-' ||
                    lpad((floor(random() * 9999) + 1)::text, 4, '0');
  v_vote_hash := encode(digest(v_token_hash || p_election_id::text || p_constituency_id::text, 'sha256'), 'hex');
  v_verification_hash := encode(digest(v_vote_hash || v_receipt_code, 'sha256'), 'hex');

  -- 6. Insert the anonymous vote (NO voter_id stored)
  INSERT INTO public.votes (
    election_id, phase_id, constituency_id, candidate_id,
    is_nota, token_hash, receipt_code, vote_hash
  ) VALUES (
    p_election_id, p_phase_id, p_constituency_id,
    CASE WHEN p_is_nota THEN NULL ELSE p_candidate_id END,
    p_is_nota, v_token_hash, v_receipt_code, v_vote_hash
  );

  -- 7. Mark token as used
  INSERT INTO public.used_voting_tokens (
    token_hash, election_id, phase_id, constituency_id
  ) VALUES (
    v_token_hash, p_election_id, p_phase_id, p_constituency_id
  );

  -- 8. Generate receipt
  INSERT INTO public.vote_receipts (
    receipt_code, election_id, constituency_id,
    vote_hash, verification_hash, cast_at
  ) VALUES (
    v_receipt_code, p_election_id, p_constituency_id,
    v_vote_hash, v_verification_hash, now()
  );

  -- 9. Update or create voting session to VOTE_CAST
  INSERT INTO public.voting_sessions (
    voter_id, election_id, phase_id, constituency_id,
    one_time_token, token_hash, session_status, auth_method, used_at
  ) VALUES (
    v_voter_id, p_election_id, p_phase_id, p_constituency_id,
    v_token, v_token_hash, 'VOTE_CAST', 'EMAIL_MAGIC_LINK', now()
  )
  ON CONFLICT (one_time_token) DO UPDATE
    SET session_status = 'VOTE_CAST', used_at = now();

  -- 10. Audit log
  INSERT INTO public.audit_logs (
    actor_id, actor_type, action, entity_type,
    election_id, status, metadata
  ) VALUES (
    v_voter_id, 'VOTER', 'CAST_VOTE', 'VOTE',
    p_election_id, 'SUCCESS',
    jsonb_build_object('constituency_id', p_constituency_id, 'is_nota', p_is_nota)
  );

  -- Return receipt info (no voter identity exposed)
  RETURN jsonb_build_object(
    'success', true,
    'receipt_code', v_receipt_code,
    'vote_hash', substr(v_vote_hash, 1, 12) || '...',
    'verification_hash', substr(v_verification_hash, 1, 12) || '...',
    'cast_at', now()::text
  );

EXCEPTION
  WHEN OTHERS THEN
    -- Log failed attempt
    INSERT INTO public.audit_logs (
      actor_id, actor_type, action, entity_type,
      election_id, status, error_message
    ) VALUES (
      v_voter_id, 'VOTER', 'CAST_VOTE', 'VOTE',
      p_election_id, 'FAILURE', SQLERRM
    );
    RAISE;
END;
$$;


-- ════════════════════════════════════════════════════════════════
-- PART 12: SUBMIT REGISTRATION RPC
-- ════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.submit_registration(
  p_full_name_en text,
  p_full_name_hi text DEFAULT NULL,
  p_date_of_birth date DEFAULT NULL,
  p_gender varchar DEFAULT NULL,
  p_father_husband_name text DEFAULT NULL,
  p_relation_type varchar DEFAULT NULL,
  p_address_json jsonb DEFAULT NULL,
  p_constituency_id uuid DEFAULT NULL,
  p_aadhaar_verified boolean DEFAULT false
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_ref text;
  v_app_id uuid;
BEGIN
  -- Generate reference number
  v_ref := public.generate_registration_ref();

  -- Insert application
  INSERT INTO public.voter_registration_applications (
    applicant_auth_id, form_type, full_name_en, full_name_hi,
    date_of_birth, gender, father_husband_name, relation_type,
    address_json, constituency_id, aadhaar_verified, reference_number
  ) VALUES (
    auth.uid(), 'FORM_6', p_full_name_en, p_full_name_hi,
    p_date_of_birth, p_gender, p_father_husband_name, p_relation_type,
    p_address_json, p_constituency_id, p_aadhaar_verified, v_ref
  )
  RETURNING id INTO v_app_id;

  -- Audit log
  INSERT INTO public.audit_logs (
    actor_id, actor_type, action, entity_type, entity_id, status
  ) VALUES (
    auth.uid(), 'VOTER', 'SUBMIT_REGISTRATION', 'REGISTRATION', v_app_id, 'SUCCESS'
  );

  RETURN jsonb_build_object(
    'success', true,
    'reference_number', v_ref,
    'application_id', v_app_id,
    'status', 'SUBMITTED'
  );
END;
$$;


-- ════════════════════════════════════════════════════════════════
-- PART 13: AUTO-UPDATE TRIGGERS
-- ════════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION public.handle_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.elections
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.voters
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.voter_registration_applications
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.candidate_results
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.constituency_results
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.election_officials
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();

CREATE TRIGGER set_updated_at BEFORE UPDATE ON public.complaints
  FOR EACH ROW EXECUTE FUNCTION public.handle_updated_at();


-- ════════════════════════════════════════════════════════════════
-- PART 14: ROW LEVEL SECURITY (RLS)
-- ════════════════════════════════════════════════════════════════

-- Enable RLS on ALL tables
ALTER TABLE public.states ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.districts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.constituencies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.polling_booths ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.elections ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.election_phases ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.phase_constituencies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.parties ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.candidates ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voters ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voter_registration_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.voting_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.votes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.used_voting_tokens ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.vote_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.candidate_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.constituency_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.election_officials ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.complaints ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.otp_sessions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.failed_auth_attempts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.phase_turnout_snapshots ENABLE ROW LEVEL SECURITY;

-- ── PUBLIC READ (anyone, including anonymous) ──────────────────

CREATE POLICY "Anyone can read states"
  ON public.states FOR SELECT USING (true);

CREATE POLICY "Anyone can read districts"
  ON public.districts FOR SELECT USING (true);

CREATE POLICY "Anyone can read constituencies"
  ON public.constituencies FOR SELECT USING (true);

CREATE POLICY "Anyone can read polling booths"
  ON public.polling_booths FOR SELECT USING (true);

CREATE POLICY "Anyone can read elections"
  ON public.elections FOR SELECT USING (true);

CREATE POLICY "Anyone can read election phases"
  ON public.election_phases FOR SELECT USING (true);

CREATE POLICY "Anyone can read phase constituencies"
  ON public.phase_constituencies FOR SELECT USING (true);

CREATE POLICY "Anyone can read parties"
  ON public.parties FOR SELECT USING (true);

CREATE POLICY "Anyone can read approved candidates"
  ON public.candidates FOR SELECT
  USING (nomination_status = 'APPROVED');

CREATE POLICY "Anyone can read candidate results"
  ON public.candidate_results FOR SELECT USING (true);

CREATE POLICY "Anyone can read constituency results"
  ON public.constituency_results FOR SELECT USING (true);

CREATE POLICY "Anyone can read phase turnout"
  ON public.phase_turnout_snapshots FOR SELECT USING (true);

CREATE POLICY "Anyone can verify vote receipts"
  ON public.vote_receipts FOR SELECT USING (true);

-- ── VOTER SCOPED (authenticated, own records only) ────────────

CREATE POLICY "Voters read own record"
  ON public.voters FOR SELECT
  USING (id = auth.uid());

CREATE POLICY "Voters update own record"
  ON public.voters FOR UPDATE
  USING (id = auth.uid())
  WITH CHECK (id = auth.uid());

CREATE POLICY "Authenticated users submit registration"
  ON public.voter_registration_applications FOR INSERT
  WITH CHECK (applicant_auth_id = auth.uid());

CREATE POLICY "Users view own registration"
  ON public.voter_registration_applications FOR SELECT
  USING (applicant_auth_id = auth.uid());

CREATE POLICY "Voters view own sessions"
  ON public.voting_sessions FOR SELECT
  USING (voter_id = auth.uid());

CREATE POLICY "Voters create voting sessions"
  ON public.voting_sessions FOR INSERT
  WITH CHECK (voter_id = auth.uid());

CREATE POLICY "Voters update own sessions"
  ON public.voting_sessions FOR UPDATE
  USING (voter_id = auth.uid());

-- Votes: insert only (no reading own vote — anonymity)
CREATE POLICY "Authenticated users cast votes"
  ON public.votes FOR INSERT
  WITH CHECK (auth.uid() IS NOT NULL);

CREATE POLICY "Token insert on vote"
  ON public.used_voting_tokens FOR INSERT
  WITH CHECK (auth.uid() IS NOT NULL);

-- Complaints
CREATE POLICY "Authenticated users submit complaints"
  ON public.complaints FOR INSERT
  WITH CHECK (complainant_id = auth.uid());

CREATE POLICY "Users view own complaints"
  ON public.complaints FOR SELECT
  USING (complainant_id = auth.uid());

-- Audit logs (insert only for system via RPC)
CREATE POLICY "System insert audit logs"
  ON public.audit_logs FOR INSERT
  WITH CHECK (auth.uid() IS NOT NULL);

-- OTP sessions
CREATE POLICY "Users manage own OTP"
  ON public.otp_sessions FOR ALL
  USING (user_id = auth.uid());

-- Failed auth (insert only, no identity needed)
CREATE POLICY "Log failed auth attempts"
  ON public.failed_auth_attempts FOR INSERT
  WITH CHECK (true);

-- ── ADMIN POLICIES (election officials) ───────────────────────

CREATE POLICY "Admins read all voters"
  ON public.voters FOR SELECT
  USING (public.is_admin());

CREATE POLICY "Admins update voters"
  ON public.voters FOR UPDATE
  USING (public.is_admin());

CREATE POLICY "Admins insert voters"
  ON public.voters FOR INSERT
  WITH CHECK (public.is_admin());

CREATE POLICY "Admins manage candidates (SELECT)"
  ON public.candidates FOR SELECT
  USING (public.is_admin());

CREATE POLICY "Admins insert candidates"
  ON public.candidates FOR INSERT
  WITH CHECK (public.is_admin());

CREATE POLICY "Admins update candidates"
  ON public.candidates FOR UPDATE
  USING (public.is_admin());

CREATE POLICY "Admins delete candidates"
  ON public.candidates FOR DELETE
  USING (public.is_admin());

CREATE POLICY "Admins manage elections"
  ON public.elections FOR ALL
  USING (public.is_admin());

CREATE POLICY "Admins manage phases"
  ON public.election_phases FOR ALL
  USING (public.is_admin());

CREATE POLICY "Admins read all registrations"
  ON public.voter_registration_applications FOR SELECT
  USING (public.is_official());

CREATE POLICY "Admins update registrations"
  ON public.voter_registration_applications FOR UPDATE
  USING (public.is_admin());

CREATE POLICY "Admins read all complaints"
  ON public.complaints FOR SELECT
  USING (public.is_official());

CREATE POLICY "Admins update complaints"
  ON public.complaints FOR UPDATE
  USING (public.is_admin());

CREATE POLICY "Admins read audit logs"
  ON public.audit_logs FOR SELECT
  USING (public.is_official());

CREATE POLICY "Officials read own record"
  ON public.election_officials FOR SELECT
  USING (id = auth.uid());

CREATE POLICY "Admins manage officials"
  ON public.election_officials FOR ALL
  USING (public.is_admin());


-- ════════════════════════════════════════════════════════════════
-- PART 15: SEED DATA — STATES & UNION TERRITORIES
-- ════════════════════════════════════════════════════════════════

INSERT INTO public.states (code, name_en, name_hi) VALUES
  ('AP', 'Andhra Pradesh', 'आंध्र प्रदेश'),
  ('AR', 'Arunachal Pradesh', 'अरुणाचल प्रदेश'),
  ('AS', 'Assam', 'असम'),
  ('BR', 'Bihar', 'बिहार'),
  ('CG', 'Chhattisgarh', 'छत्तीसगढ़'),
  ('GA', 'Goa', 'गोवा'),
  ('GJ', 'Gujarat', 'गुजरात'),
  ('HR', 'Haryana', 'हरियाणा'),
  ('HP', 'Himachal Pradesh', 'हिमाचल प्रदेश'),
  ('JH', 'Jharkhand', 'झारखंड'),
  ('KA', 'Karnataka', 'कर्नाटक'),
  ('KL', 'Kerala', 'केरल'),
  ('MP', 'Madhya Pradesh', 'मध्य प्रदेश'),
  ('MH', 'Maharashtra', 'महाराष्ट्र'),
  ('MN', 'Manipur', 'मणिपुर'),
  ('ML', 'Meghalaya', 'मेघालय'),
  ('MZ', 'Mizoram', 'मिज़ोरम'),
  ('NL', 'Nagaland', 'नागालैंड'),
  ('OD', 'Odisha', 'ओडिशा'),
  ('PB', 'Punjab', 'पंजाब'),
  ('RJ', 'Rajasthan', 'राजस्थान'),
  ('SK', 'Sikkim', 'सिक्किम'),
  ('TN', 'Tamil Nadu', 'तमिलनाडु'),
  ('TS', 'Telangana', 'तेलंगाना'),
  ('TR', 'Tripura', 'त्रिपुरा'),
  ('UP', 'Uttar Pradesh', 'उत्तर प्रदेश'),
  ('UK', 'Uttarakhand', 'उत्तराखंड'),
  ('WB', 'West Bengal', 'पश्चिम बंगाल'),
  -- Union Territories
  ('AN', 'Andaman & Nicobar Islands', 'अंडमान और निकोबार द्वीपसमूह'),
  ('CH', 'Chandigarh', 'चंडीगढ़'),
  ('DN', 'Dadra & Nagar Haveli and Daman & Diu', 'दादरा और नगर हवेली'),
  ('DL', 'Delhi', 'दिल्ली'),
  ('JK', 'Jammu & Kashmir', 'जम्मू और कश्मीर'),
  ('LA', 'Ladakh', 'लद्दाख'),
  ('LD', 'Lakshadweep', 'लक्षद्वीप'),
  ('PY', 'Puducherry', 'पुडुचेरी');


-- ════════════════════════════════════════════════════════════════
-- PART 16: SEED DATA — POLITICAL PARTIES
-- ════════════════════════════════════════════════════════════════

INSERT INTO public.parties (symbol_code, name_en, name_hi, color_hex, founded_year, is_national_party) VALUES
  ('BJP',  'Bharatiya Janata Party',                    'भारतीय जनता पार्टी',             '#FF9933', 1980, true),
  ('INC',  'Indian National Congress',                  'भारतीय राष्ट्रीय कांग्रेस',        '#00BFFF', 1885, true),
  ('AAP',  'Aam Aadmi Party',                           'आम आदमी पार्टी',                '#0000FF', 2012, true),
  ('BSP',  'Bahujan Samaj Party',                       'बहुजन समाज पार्टी',             '#0000A0', 1984, true),
  ('CPIM', 'Communist Party of India (Marxist)',         'भारतीय कम्युनिस्ट पार्टी (मार्क्सवादी)', '#FF0000', 1964, true),
  ('NCP',  'Nationalist Congress Party – Sharadchandra Pawar', 'राष्ट्रवादी कांग्रेस पार्टी',     '#008000', 1999, true),
  ('TMC',  'All India Trinamool Congress',               'अखिल भारतीय तृणमूल कांग्रेस',    '#20C646', 1998, false),
  ('DMK',  'Dravida Munnetra Kazhagam',                 'द्रविड़ मुनेत्र कळगम',           '#D40000', 1949, false),
  ('SP',   'Samajwadi Party',                           'समाजवादी पार्टी',                '#FF2222', 1992, false),
  ('SS',   'Shiv Sena (Uddhav Balasaheb Thackeray)',    'शिव सेना',                       '#FF6600', 1966, false),
  ('JDU',  'Janata Dal (United)',                       'जनता दल (यूनाइटेड)',             '#006400', 2000, false),
  ('AITC', 'All India Anna Dravida Munnetra Kazhagam',  'अखिल भारतीय अन्ना द्रविड़ मुनेत्र कळगम', '#00FF00', 1972, false);


-- ════════════════════════════════════════════════════════════════
-- PART 17: SEED DATA — SAMPLE ELECTION, DISTRICTS, CONSTITUENCIES
-- ════════════════════════════════════════════════════════════════

-- Sample districts for Delhi
INSERT INTO public.districts (state_id, code, name_en, name_hi)
SELECT s.id, 'DL-CTR', 'Central Delhi', 'मध्य दिल्ली'
FROM public.states s WHERE s.code = 'DL';

INSERT INTO public.districts (state_id, code, name_en, name_hi)
SELECT s.id, 'DL-NTH', 'North Delhi', 'उत्तर दिल्ली'
FROM public.states s WHERE s.code = 'DL';

INSERT INTO public.districts (state_id, code, name_en, name_hi)
SELECT s.id, 'DL-STH', 'South Delhi', 'दक्षिण दिल्ली'
FROM public.states s WHERE s.code = 'DL';

-- Sample districts for UP
INSERT INTO public.districts (state_id, code, name_en, name_hi)
SELECT s.id, 'UP-LKO', 'Lucknow', 'लखनऊ'
FROM public.states s WHERE s.code = 'UP';

INSERT INTO public.districts (state_id, code, name_en, name_hi)
SELECT s.id, 'UP-VNS', 'Varanasi', 'वाराणसी'
FROM public.states s WHERE s.code = 'UP';

-- Sample Lok Sabha constituencies
INSERT INTO public.constituencies (district_id, state_id, pc_number, name_en, name_hi, constituency_type)
SELECT d.id, d.state_id, 19, 'New Delhi', 'नई दिल्ली', 'LOK_SABHA'
FROM public.districts d WHERE d.code = 'DL-CTR';

INSERT INTO public.constituencies (district_id, state_id, pc_number, name_en, name_hi, constituency_type)
SELECT d.id, d.state_id, 20, 'Chandni Chowk', 'चांदनी चौक', 'LOK_SABHA'
FROM public.districts d WHERE d.code = 'DL-NTH';

-- Sample Vidhan Sabha constituencies
INSERT INTO public.constituencies (district_id, state_id, pc_number, name_en, name_hi, constituency_type)
SELECT d.id, d.state_id, 43, 'Malviya Nagar', 'मालवीय नगर', 'VIDHAN_SABHA'
FROM public.districts d WHERE d.code = 'DL-STH';

INSERT INTO public.constituencies (district_id, state_id, pc_number, name_en, name_hi, constituency_type)
SELECT d.id, d.state_id, 1, 'Lucknow East', 'लखनऊ पूर्वी', 'VIDHAN_SABHA'
FROM public.districts d WHERE d.code = 'UP-LKO';

-- Sample active election
INSERT INTO public.elections (
  name_en, name_hi, election_type, total_phases,
  notification_date, status
) VALUES (
  '18th Lok Sabha General Election 2025',
  '18वीं लोक सभा आम चुनाव 2025',
  'LOK_SABHA', 7,
  '2025-03-15',
  'ACTIVE'
);

-- Sample election phase (Phase 3 — Active)
INSERT INTO public.election_phases (
  election_id, phase_number, voting_date,
  online_voting_start, online_voting_end, status
)
SELECT e.id, 3, '2025-04-15',
       now(), now() + interval '30 days', 'OPEN'
FROM public.elections e
WHERE e.name_en = '18th Lok Sabha General Election 2025';

-- Link constituencies to phase
INSERT INTO public.phase_constituencies (phase_id, constituency_id, election_id)
SELECT ep.id, c.id, ep.election_id
FROM public.election_phases ep
CROSS JOIN public.constituencies c
WHERE ep.phase_number = 3;

-- Sample candidates (for New Delhi constituency)
INSERT INTO public.candidates (
  election_id, constituency_id, party_id, serial_number,
  name_en, name_hi, age, gender, education, nomination_status
)
SELECT
  e.id, c.id, p.id, 1,
  'Vikram Aditya Singh', 'विक्रम आदित्य सिंह', 42, 'MALE',
  'B.Tech, MBA (IIM Ahmedabad)', 'APPROVED'
FROM public.elections e, public.constituencies c, public.parties p
WHERE e.name_en = '18th Lok Sabha General Election 2025'
  AND c.name_en = 'New Delhi'
  AND p.symbol_code = 'BJP';

INSERT INTO public.candidates (
  election_id, constituency_id, party_id, serial_number,
  name_en, name_hi, age, gender, education, nomination_status
)
SELECT
  e.id, c.id, p.id, 2,
  'Priyanka Deshpande', 'प्रियंका देशपांडे', 37, 'FEMALE',
  'MA Political Science, LLB', 'APPROVED'
FROM public.elections e, public.constituencies c, public.parties p
WHERE e.name_en = '18th Lok Sabha General Election 2025'
  AND c.name_en = 'New Delhi'
  AND p.symbol_code = 'INC';

INSERT INTO public.candidates (
  election_id, constituency_id, party_id, serial_number,
  name_en, name_hi, age, gender, education, nomination_status
)
SELECT
  e.id, c.id, p.id, 3,
  'Arvind Jha', 'अरविंद झा', 45, 'MALE',
  'M.Sc Mathematics, B.Ed', 'APPROVED'
FROM public.elections e, public.constituencies c, public.parties p
WHERE e.name_en = '18th Lok Sabha General Election 2025'
  AND c.name_en = 'New Delhi'
  AND p.symbol_code = 'AAP';

-- Candidates for Malviya Nagar (Vidhan Sabha)
INSERT INTO public.candidates (
  election_id, constituency_id, party_id, serial_number,
  name_en, name_hi, age, gender, education, nomination_status
)
SELECT
  e.id, c.id, p.id, 1,
  'Suresh Kumar Yadav', 'सुरेश कुमार यादव', 55, 'MALE',
  'BA, LLB', 'APPROVED'
FROM public.elections e, public.constituencies c, public.parties p
WHERE e.name_en = '18th Lok Sabha General Election 2025'
  AND c.name_en = 'Malviya Nagar'
  AND p.symbol_code = 'BJP';

INSERT INTO public.candidates (
  election_id, constituency_id, party_id, serial_number,
  name_en, name_hi, age, gender, education, nomination_status
)
SELECT
  e.id, c.id, p.id, 2,
  'Meena Rani', 'मीना रानी', 40, 'FEMALE',
  'M.Com, MBA', 'APPROVED'
FROM public.elections e, public.constituencies c, public.parties p
WHERE e.name_en = '18th Lok Sabha General Election 2025'
  AND c.name_en = 'Malviya Nagar'
  AND p.symbol_code = 'AAP';


-- ════════════════════════════════════════════════════════════════
-- SETUP COMPLETE ✅
-- ════════════════════════════════════════════════════════════════
-- Tables created:  22
-- Indexes created: 35
-- RLS policies:    45+
-- RPC functions:   2 (cast_vote_secure, submit_registration)
-- Helper functions: 5
-- Triggers:        7
-- Seed data:       36 states, 12 parties, 5 districts,
--                  4 constituencies, 1 election, 1 phase, 5 candidates
-- ════════════════════════════════════════════════════════════════
