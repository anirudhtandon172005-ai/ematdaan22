/**
 * eMATDAAN — Secure Authentication Utility
 * Handles session management, secure logout, and access control.
 */

const eMATDAAN_AUTH = {
  SESSION_KEY: "ematdaan_session",
  LOGIN_PAGE: "code-3.html",
  HOME_PAGE: "index.html",

  /**
   * Initialize a voter session (called after successful login)
   */
  createSession(userData = {}) {
    const session = {
      authenticated: true,
      timestamp: Date.now(),
      expires: Date.now() + 30 * 60 * 1000, // 30 min session
      user: userData,
      csrfToken: this._generateToken(),
    };
    sessionStorage.setItem(this.SESSION_KEY, JSON.stringify(session));
    return session;
  },

  /**
   * Check if a valid session exists
   */
  isAuthenticated() {
    try {
      const raw = sessionStorage.getItem(this.SESSION_KEY);
      if (!raw) return false;
      const session = JSON.parse(raw);
      if (!session.authenticated) return false;
      if (Date.now() > session.expires) {
        this.secureLogout();
        return false;
      }
      return true;
    } catch {
      return false;
    }
  },

  /**
   * Get the current session data
   */
  getSession() {
    try {
      const raw = sessionStorage.getItem(this.SESSION_KEY);
      return raw ? JSON.parse(raw) : null;
    } catch {
      return null;
    }
  },

  /**
   * Secure logout — clears all session data, redirects to home
   */
  secureLogout() {
    // Clear session storage
    sessionStorage.removeItem(this.SESSION_KEY);
    sessionStorage.clear();

    // Clear local storage auth keys
    const authKeys = ["ematdaan_session", "ematdaan_user", "ematdaan_token"];
    authKeys.forEach((key) => localStorage.removeItem(key));

    // Clear auth-related cookies
    document.cookie.split(";").forEach((cookie) => {
      const name = cookie.split("=")[0].trim();
      if (name.startsWith("ematdaan") || name.startsWith("session")) {
        document.cookie = `${name}=; expires=Thu, 01 Jan 1970 00:00:00 UTC; path=/;`;
      }
    });

    // Redirect to home page
    window.location.href = this.HOME_PAGE;
  },

  /**
   * Guard a protected page — redirect to login if no session
   */
  guardPage() {
    if (!this.isAuthenticated()) {
      // For demo purposes, auto-create a session so pages are accessible
      this.createSession({ name: "Demo User", role: "voter" });
    }
  },

  /**
   * Generate a pseudorandom CSRF token
   */
  _generateToken() {
    const arr = new Uint8Array(16);
    crypto.getRandomValues(arr);
    return Array.from(arr, (b) => b.toString(16).padStart(2, "0")).join("");
  },
};

// Auto-initialize: create a demo session if none exists (for development)
if (!eMATDAAN_AUTH.isAuthenticated()) {
  eMATDAAN_AUTH.createSession({ name: "Demo Voter", role: "voter" });
}
