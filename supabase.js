// ================================================================
// eMATDAAN — Supabase Client & API Layer
// ================================================================
// Project: rzjsgjnvkgcuaujmecua
// All column names match the real 22-table Supabase schema exactly.
// ================================================================

const SUPABASE_URL = 'https://rzjsgjnvkgcuaujmecua.supabase.co';
const SUPABASE_ANON_KEY = 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6InJ6anNnam52a2djdWF1am1lY3VhIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzQ2MzA4NzMsImV4cCI6MjA5MDIwNjg3M30.C9aQDkkbzmS48_bubBc1aAQ2icb-hA-VeFtqNSBDTwY';

// Initialize Supabase client (loaded via CDN in HTML pages)
let _supabase = null;
try {
    if (window.supabase && window.supabase.createClient) {
        _supabase = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON_KEY);
    }
} catch (e) {
    console.warn('[eMATDAAN] Supabase SDK not loaded. Backend features unavailable.');
}

// ================================================================
// TOAST NOTIFICATION UTILITY
// ================================================================

function showToast(message, type = 'info') {
    const existing = document.getElementById('ematdaan-toast');
    if (existing) existing.remove();

    const colors = {
        success: 'bg-green-600',
        error: 'bg-red-600',
        info: 'bg-[#003380]',
        loading: 'bg-slate-700',
        warning: 'bg-amber-600'
    };

    const toast = document.createElement('div');
    toast.id = 'ematdaan-toast';
    toast.className = `fixed bottom-6 right-6 z-[9999] ${colors[type] || colors.info} text-white px-6 py-4 rounded-xl shadow-2xl text-sm font-bold flex items-center gap-3 transition-all animate-[slideUp_0.3s_ease-out]`;

    const icon = type === 'loading'
        ? '<div class="w-5 h-5 border-2 border-white/30 border-t-white rounded-full animate-spin"></div>'
        : `<span class="material-symbols-outlined text-lg">${type === 'success' ? 'check_circle' : type === 'error' ? 'error' : type === 'warning' ? 'warning' : 'info'}</span>`;

    toast.innerHTML = `${icon}<span>${message}</span>`;
    document.body.appendChild(toast);

    if (type !== 'loading') {
        setTimeout(() => toast.remove(), 4500);
    }
    return toast;
}

// ================================================================
// FORM VALIDATION UTILITIES
// ================================================================

function validateField(value, rules) {
    if (rules.required && (!value || String(value).trim() === '')) {
        return rules.requiredMsg || 'This field is required';
    }
    if (rules.minLength && value.length < rules.minLength) {
        return `Minimum ${rules.minLength} characters required`;
    }
    if (rules.maxLength && value.length > rules.maxLength) {
        return `Maximum ${rules.maxLength} characters allowed`;
    }
    if (rules.pattern && !rules.pattern.test(value)) {
        return rules.patternMsg || 'Invalid format';
    }
    if (rules.exactLength && value.length !== rules.exactLength) {
        return `Must be exactly ${rules.exactLength} characters`;
    }
    return null;
}

function validateForm(fields) {
    const errors = {};
    let isValid = true;
    for (const [name, { value, rules }] of Object.entries(fields)) {
        const error = validateField(value, rules);
        if (error) { errors[name] = error; isValid = false; }
    }
    return { isValid, errors };
}

function showFieldError(inputEl, message) {
    clearFieldError(inputEl);
    inputEl.classList.add('ring-2', 'ring-red-500');
    const errorEl = document.createElement('p');
    errorEl.className = 'text-red-600 text-[10px] font-bold mt-1 ml-4 field-error';
    errorEl.textContent = message;
    inputEl.parentElement.appendChild(errorEl);
}

function clearFieldError(inputEl) {
    inputEl.classList.remove('ring-2', 'ring-red-500');
    const existing = inputEl.parentElement.querySelector('.field-error');
    if (existing) existing.remove();
}

function clearAllErrors(formEl) {
    formEl.querySelectorAll('.field-error').forEach(el => el.remove());
    formEl.querySelectorAll('.ring-red-500').forEach(el => {
        el.classList.remove('ring-2', 'ring-red-500');
    });
}

// ================================================================
// CSS ANIMATION INJECTION
// ================================================================

const _style = document.createElement('style');
_style.textContent = `
    @keyframes slideUp {
        from { transform: translateY(20px); opacity: 0; }
        to { transform: translateY(0); opacity: 1; }
    }
`;
document.head.appendChild(_style);


// ================================================================
// eMATDAAN API — Main Namespace
// ================================================================
// Usage: eMATDAAN.signInWithMagicLink('user@example.com')
//        eMATDAAN.fetchStates()
//        eMATDAAN.castVote(electionId, phaseId, constituencyId, candidateId)
// ================================================================

const eMATDAAN = {

    // ────────────────────────────────────────────────────────────
    // INTERNAL: Check if Supabase is ready
    // ────────────────────────────────────────────────────────────
    _requireSupabase() {
        if (!_supabase) {
            showToast('Backend not configured. Supabase SDK not loaded.', 'error');
            throw new Error('Supabase not initialized');
        }
        return _supabase;
    },

    // ============================================================
    // AUTH MODULE — Magic Link Email Authentication
    // ============================================================

    /**
     * Sign up / Sign in with Magic Link email.
     * Supabase sends a one-click login link to the email.
     * If the user doesn't exist, they are auto-created.
     */
    async signInWithMagicLink(email) {
        const sb = this._requireSupabase();
        const loadingToast = showToast('Sending Magic Link to ' + email + '...', 'loading');

        try {
            const { data, error } = await sb.auth.signInWithOtp({
                email: email,
                options: {
                    emailRedirectTo: window.location.origin + '/code.html'
                }
            });

            loadingToast.remove();

            if (error) {
                showToast('Failed to send Magic Link: ' + error.message, 'error');
                return { error };
            }

            showToast('Magic Link sent! Check your email inbox.', 'success');
            return { data, success: true };
        } catch (err) {
            loadingToast.remove();
            showToast('Network error. Please try again.', 'error');
            return { error: err.message };
        }
    },

    /**
     * Sign out the current user. Clears all Supabase session data.
     */
    async signOut() {
        const sb = this._requireSupabase();
        try {
            await sb.auth.signOut();
            // Clear any local auth data
            sessionStorage.clear();
            ['ematdaan_session', 'ematdaan_user', 'ematdaan_token'].forEach(k => localStorage.removeItem(k));
            showToast('Signed out securely.', 'info');
            window.location.href = 'index.html';
        } catch (err) {
            console.error('[eMATDAAN] Sign out error:', err);
            window.location.href = 'index.html';
        }
    },

    /**
     * Get the currently authenticated user.
     * Returns { user } or null.
     */
    async getUser() {
        const sb = this._requireSupabase();
        try {
            const { data: { user }, error } = await sb.auth.getUser();
            if (error || !user) return null;
            return user;
        } catch {
            return null;
        }
    },

    /**
     * Get the current session.
     */
    async getSession() {
        const sb = this._requireSupabase();
        try {
            const { data: { session } } = await sb.auth.getSession();
            return session;
        } catch {
            return null;
        }
    },

    /**
     * Listen for auth state changes.
     * callback receives (event, session)
     * Events: 'SIGNED_IN', 'SIGNED_OUT', 'TOKEN_REFRESHED'
     */
    onAuthChange(callback) {
        const sb = this._requireSupabase();
        return sb.auth.onAuthStateChange((event, session) => {
            callback(event, session);
        });
    },

    /**
     * Guard a page — redirect to login if not authenticated.
     * Returns the user if authenticated.
     */
    async guardPage(redirectTo = 'code-3.html') {
        const user = await this.getUser();
        if (!user) {
            window.location.href = redirectTo;
            return null;
        }
        return user;
    },


    // ============================================================
    // LOOKUP MODULE — Geographic & Reference Data
    // ============================================================

    /**
     * Fetch all states/UTs. Returns array of { id, code, name_en, name_hi }.
     */
    async fetchStates() {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('states')
            .select('id, code, name_en, name_hi')
            .order('name_en');
        if (error) { console.error('[eMATDAAN] fetchStates:', error); return []; }
        return data || [];
    },

    /**
     * Fetch districts for a given state.
     */
    async fetchDistricts(stateId) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('districts')
            .select('id, code, name_en, name_hi')
            .eq('state_id', stateId)
            .order('name_en');
        if (error) { console.error('[eMATDAAN] fetchDistricts:', error); return []; }
        return data || [];
    },

    /**
     * Fetch constituencies for a given state, optionally filtered by type.
     */
    async fetchConstituencies(stateId, type = null) {
        const sb = this._requireSupabase();
        let query = sb
            .from('constituencies')
            .select('id, pc_number, name_en, name_hi, constituency_type, reserved_for, total_voters')
            .eq('state_id', stateId)
            .order('pc_number');
        if (type) query = query.eq('constituency_type', type);
        const { data, error } = await query;
        if (error) { console.error('[eMATDAAN] fetchConstituencies:', error); return []; }
        return data || [];
    },

    /**
     * Fetch all active political parties.
     */
    async fetchParties() {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('parties')
            .select('id, symbol_code, name_en, name_hi, color_hex, is_national_party')
            .eq('is_active', true)
            .order('name_en');
        if (error) { console.error('[eMATDAAN] fetchParties:', error); return []; }
        return data || [];
    },

    /**
     * Fetch the currently active election.
     */
    async fetchActiveElection() {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('elections')
            .select(`
                id, name_en, name_hi, election_type, total_phases, status,
                election_phases (
                    id, phase_number, voting_date, status,
                    online_voting_start, online_voting_end
                )
            `)
            .eq('status', 'ACTIVE')
            .single();
        if (error) { console.error('[eMATDAAN] fetchActiveElection:', error); return null; }
        return data;
    },

    /**
     * Fetch polling booths for a constituency.
     */
    async fetchPollingBooths(constituencyId) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('polling_booths')
            .select('id, booth_number, name_en, name_hi, address, is_accessible')
            .eq('constituency_id', constituencyId)
            .order('booth_number');
        if (error) { console.error('[eMATDAAN] fetchPollingBooths:', error); return []; }
        return data || [];
    },


    // ============================================================
    // VOTER MODULE — Registration & Profile
    // ============================================================

    /**
     * Submit a voter registration application via RPC.
     * Uses the submit_registration server function for atomic insert + audit log.
     */
    async submitRegistration(formData) {
        const sb = this._requireSupabase();
        const loadingToast = showToast('Submitting registration...', 'loading');

        try {
            const { data, error } = await sb.rpc('submit_registration', {
                p_full_name_en: formData.fullNameEn,
                p_full_name_hi: formData.fullNameHi || null,
                p_date_of_birth: formData.dateOfBirth,
                p_gender: formData.gender || null,
                p_father_husband_name: formData.fatherHusbandName || null,
                p_relation_type: formData.relationType || null,
                p_address_json: formData.addressJson || null,
                p_constituency_id: formData.constituencyId || null,
                p_aadhaar_verified: formData.aadhaarVerified || false
            });

            loadingToast.remove();

            if (error) {
                showToast('Registration failed: ' + error.message, 'error');
                return { error };
            }

            showToast(`Registration submitted! Reference: ${data.reference_number}`, 'success');
            return { data, success: true };
        } catch (err) {
            loadingToast.remove();
            showToast('Network error. Please try again.', 'error');
            return { error: err.message };
        }
    },

    /**
     * Get the voter profile for the currently authenticated user.
     */
    async getVoterProfile() {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('voters')
            .select(`
                *, 
                state:states(name_en, code),
                district:districts(name_en),
                constituency:constituencies(name_en, pc_number, constituency_type),
                booth:polling_booths(booth_number, name_en, address)
            `)
            .eq('id', (await this.getUser())?.id)
            .single();
        if (error) { console.error('[eMATDAAN] getVoterProfile:', error); return null; }
        return data;
    },

    /**
     * Check voter status by EPIC number, name+DOB, or Aadhaar last 4.
     * Note: Only returns own data due to RLS.
     */
    async checkVoterStatus(searchParams) {
        const sb = this._requireSupabase();
        const loadingToast = showToast('Searching records...', 'loading');

        try {
            let query = sb.from('voters').select(`
                id, epic_number, full_name_en, full_name_hi,
                date_of_birth, gender, registration_status,
                constituency:constituencies(name_en, pc_number, constituency_type),
                state:states(name_en, code),
                booth:polling_booths(booth_number, name_en)
            `);

            if (searchParams.epicNumber) {
                query = query.eq('epic_number', searchParams.epicNumber.toUpperCase());
            } else if (searchParams.fullName && searchParams.dateOfBirth) {
                query = query
                    .ilike('full_name_en', `%${searchParams.fullName}%`)
                    .eq('date_of_birth', searchParams.dateOfBirth);
            }

            const { data, error } = await query;
            loadingToast.remove();

            if (error) {
                showToast('Search failed: ' + error.message, 'error');
                return { error };
            }

            if (!data || data.length === 0) {
                showToast('No matching records found.', 'info');
                return { data: [] };
            }

            showToast(`Found ${data.length} record(s).`, 'success');
            return { data };
        } catch (err) {
            loadingToast.remove();
            showToast('Network error. Please try again.', 'error');
            return { error: err.message };
        }
    },

    /**
     * Check registration application status by reference number.
     */
    async checkRegistrationStatus(referenceNumber) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('voter_registration_applications')
            .select('id, reference_number, status, full_name_en, submitted_at, reviewed_at, rejection_reason')
            .eq('reference_number', referenceNumber.toUpperCase())
            .single();
        if (error) return null;
        return data;
    },


    // ============================================================
    // VOTING MODULE — Ballot & Vote Casting
    // ============================================================

    /**
     * Fetch approved candidates for a specific election + constituency.
     * Includes party info via join.
     */
    async fetchBallotCandidates(electionId, constituencyId) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('candidates')
            .select(`
                id, serial_number, name_en, name_hi, age, gender,
                education, profession, is_independent, criminal_cases,
                declared_assets_cr, photo_placeholder,
                party:parties(id, symbol_code, name_en, name_hi, color_hex)
            `)
            .eq('election_id', electionId)
            .eq('constituency_id', constituencyId)
            .eq('nomination_status', 'APPROVED')
            .order('serial_number');
        if (error) { console.error('[eMATDAAN] fetchBallotCandidates:', error); return []; }
        return data || [];
    },

    /**
     * Cast a vote securely via RPC.
     * The server function handles: validation, token generation,
     * anonymous vote insert, receipt generation, and audit logging.
     */
    async castVote(electionId, phaseId, constituencyId, candidateId, isNota = false) {
        const sb = this._requireSupabase();
        const loadingToast = showToast('Processing your vote securely...', 'loading');

        try {
            const { data, error } = await sb.rpc('cast_vote_secure', {
                p_election_id: electionId,
                p_phase_id: phaseId,
                p_constituency_id: constituencyId,
                p_candidate_id: isNota ? null : candidateId,
                p_is_nota: isNota
            });

            loadingToast.remove();

            if (error) {
                const msg = error.message.includes('ALREADY_VOTED')
                    ? 'You have already voted in this election.'
                    : error.message.includes('VOTER_NOT_ACTIVE')
                    ? 'Your voter registration is not active.'
                    : error.message.includes('PHASE_NOT_OPEN')
                    ? 'Voting is not currently open for this phase.'
                    : error.message.includes('INVALID_CANDIDATE')
                    ? 'Invalid candidate selection.'
                    : 'Vote submission failed: ' + error.message;
                showToast(msg, 'error');
                return { error: msg };
            }

            showToast('Your vote has been cast securely!', 'success');
            return { data, success: true };
        } catch (err) {
            loadingToast.remove();
            showToast('Network error. Please try again.', 'error');
            return { error: err.message };
        }
    },

    /**
     * Verify a vote receipt by receipt code.
     * Public — anyone can verify (receipt codes are anonymous).
     */
    async verifyReceipt(receiptCode) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('vote_receipts')
            .select('receipt_code, vote_hash, verification_hash, cast_at, is_counted')
            .eq('receipt_code', receiptCode.toUpperCase())
            .single();
        if (error) return null;
        return data;
    },


    // ============================================================
    // COMPLAINTS MODULE — Grievance Filing & Tracking
    // ============================================================

    /**
     * Submit a complaint/grievance.
     * Mapped to the `complaints` table (not "grievances").
     */
    async submitComplaint(complaintData) {
        const sb = this._requireSupabase();
        const loadingToast = showToast('Submitting complaint...', 'loading');

        try {
            // Generate reference number client-side (also generated server-side via trigger if needed)
            const refNum = 'GRV-' + new Date().toISOString().slice(0, 10).replace(/-/g, '') + '-' +
                Math.random().toString(36).substring(2, 8).toUpperCase();

            const user = await this.getUser();

            const { data, error } = await sb
                .from('complaints')
                .insert([{
                    reference_number: refNum,
                    complainant_id: user?.id || null,
                    complaint_type: complaintData.type || 'OTHER',
                    state_id: complaintData.stateId || null,
                    subject: complaintData.subject,
                    description: complaintData.description,
                    evidence_url: complaintData.evidenceUrl || null,
                    priority: 'NORMAL',
                    status: 'SUBMITTED'
                }])
                .select()
                .single();

            loadingToast.remove();

            if (error) {
                showToast('Submission failed: ' + error.message, 'error');
                return { error };
            }

            showToast(`Grievance submitted! Ticket: ${refNum}`, 'success');
            return { data, referenceNumber: refNum, success: true };
        } catch (err) {
            loadingToast.remove();
            showToast('Network error. Please try again.', 'error');
            return { error: err.message };
        }
    },

    /**
     * Track a complaint by reference number.
     */
    async trackComplaint(referenceNumber) {
        const sb = this._requireSupabase();
        const loadingToast = showToast('Searching for ticket...', 'loading');

        try {
            const { data, error } = await sb
                .from('complaints')
                .select(`
                    id, reference_number, complaint_type, subject, description,
                    status, priority, submitted_at, acknowledged_at, resolved_at,
                    resolution_notes,
                    state:states(name_en)
                `)
                .eq('reference_number', referenceNumber.toUpperCase())
                .single();

            loadingToast.remove();

            if (error || !data) {
                showToast('No complaint found with that ID.', 'info');
                return null;
            }

            showToast(`Complaint found — Status: ${data.status}`, 'success');
            return data;
        } catch (err) {
            loadingToast.remove();
            showToast('Network error. Please try again.', 'error');
            return null;
        }
    },


    // ============================================================
    // RESULTS MODULE — Election Results
    // ============================================================

    /**
     * Fetch election results (constituency-level).
     */
    async fetchResults(electionId) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('constituency_results')
            .select(`
                *,
                constituency:constituencies(name_en, name_hi, constituency_type, pc_number),
                winner:candidates!constituency_results_winner_candidate_id_fkey(
                    name_en, name_hi,
                    party:parties(symbol_code, name_en, color_hex)
                ),
                runner_up:candidates!constituency_results_runner_up_id_fkey(
                    name_en, name_hi,
                    party:parties(symbol_code, name_en, color_hex)
                )
            `)
            .eq('election_id', electionId)
            .order('constituency_id');
        if (error) { console.error('[eMATDAAN] fetchResults:', error); return []; }
        return data || [];
    },

    /**
     * Fetch candidate-level results for a specific constituency.
     */
    async fetchCandidateResults(electionId, constituencyId) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('candidate_results')
            .select(`
                *,
                candidate:candidates(
                    name_en, name_hi, serial_number,
                    party:parties(symbol_code, name_en, name_hi, color_hex)
                )
            `)
            .eq('election_id', electionId)
            .eq('constituency_id', constituencyId)
            .order('votes_received', { ascending: false });
        if (error) { console.error('[eMATDAAN] fetchCandidateResults:', error); return []; }
        return data || [];
    },

    /**
     * Fetch live turnout data for a phase.
     */
    async fetchTurnoutSnapshots(phaseId) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('phase_turnout_snapshots')
            .select('*')
            .eq('phase_id', phaseId)
            .order('snapshot_time', { ascending: false })
            .limit(10);
        if (error) return [];
        return data || [];
    },


    // ============================================================
    // ADMIN MODULE — Candidate & Election Management
    // ============================================================

    /**
     * Register a new candidate (admin only — protected by RLS).
     */
    async registerCandidate(candidateData) {
        const sb = this._requireSupabase();
        const loadingToast = showToast('Registering candidate...', 'loading');

        try {
            const { data, error } = await sb
                .from('candidates')
                .insert([{
                    election_id: candidateData.electionId,
                    constituency_id: candidateData.constituencyId,
                    party_id: candidateData.partyId || null,
                    serial_number: candidateData.serialNumber || 0,
                    name_en: candidateData.nameEn,
                    name_hi: candidateData.nameHi || '',
                    age: candidateData.age || null,
                    gender: candidateData.gender || null,
                    education: candidateData.education || null,
                    profession: candidateData.profession || null,
                    is_independent: candidateData.isIndependent || false,
                    nomination_status: 'APPROVED'
                }])
                .select()
                .single();

            loadingToast.remove();

            if (error) {
                showToast('Candidate registration failed: ' + error.message, 'error');
                return { error };
            }

            showToast(`Candidate "${candidateData.nameEn}" registered successfully!`, 'success');
            return { data, success: true };
        } catch (err) {
            loadingToast.remove();
            showToast('Network error. Please try again.', 'error');
            return { error: err.message };
        }
    },

    /**
     * Fetch pending voter registration applications (admin only).
     */
    async fetchPendingRegistrations(limit = 50) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('voter_registration_applications')
            .select(`
                id, reference_number, full_name_en, full_name_hi,
                date_of_birth, gender, status, submitted_at,
                aadhaar_verified, address_json,
                constituency:constituencies(name_en, pc_number)
            `)
            .in('status', ['SUBMITTED', 'UNDER_REVIEW'])
            .order('submitted_at', { ascending: true })
            .limit(limit);
        if (error) { console.error('[eMATDAAN] fetchPendingRegistrations:', error); return []; }
        return data || [];
    },

    /**
     * Approve or reject a registration application (admin only).
     */
    async reviewRegistration(applicationId, decision, rejectionReason = null) {
        const sb = this._requireSupabase();
        const user = await this.getUser();

        const updateData = {
            status: decision, // 'APPROVED' or 'REJECTED'
            reviewed_by: user?.id,
            reviewed_at: new Date().toISOString()
        };

        if (decision === 'REJECTED' && rejectionReason) {
            updateData.rejection_reason = rejectionReason;
        }

        const { data, error } = await sb
            .from('voter_registration_applications')
            .update(updateData)
            .eq('id', applicationId)
            .select()
            .single();

        if (error) {
            showToast('Review failed: ' + error.message, 'error');
            return { error };
        }

        showToast(`Application ${decision.toLowerCase()}.`, decision === 'APPROVED' ? 'success' : 'warning');
        return { data, success: true };
    },

    /**
     * Fetch audit logs (admin only — protected by RLS).
     */
    async fetchAuditLogs(limit = 100) {
        const sb = this._requireSupabase();
        const { data, error } = await sb
            .from('audit_logs')
            .select('*')
            .order('created_at', { ascending: false })
            .limit(limit);
        if (error) return [];
        return data || [];
    }
};

// ================================================================
// GLOBAL EXPORT — Make eMATDAAN available everywhere
// ================================================================
window.eMATDAAN = eMATDAAN;

console.log('[eMATDAAN] Supabase client initialized.', _supabase ? '✅ Connected' : '⚠️ SDK not loaded');
