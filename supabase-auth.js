// Supabase browser authentication. The publishable key is designed for public client use;
// access to data must still be enforced by correctly configured PostgreSQL RLS policies.
const SUPABASE_URL = "https://srwpulzdcgbmufjlitdw.supabase.co";
const SUPABASE_PUBLISHABLE_KEY = "sb_publishable_f93d8wdLk0ZImlyqEltPQQ_bNRlnCTC";
const supabaseClient = window.supabase.createClient(SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, {
  auth: { persistSession: true, autoRefreshToken: true, detectSessionInUrl: true }
});
const loginScreen = document.getElementById("loginScreen");
const appShell = document.getElementById("appShell");
const loginForm = document.getElementById("loginForm");
const loginMessage = document.getElementById("loginMessage");
const roleOptions = {
  administrator: { label: "Administrator", pages: ["overview","applications","members","policies","claims","finance","reports","staff","audit"] },
  underwriter: { label: "Underwriter", pages: ["overview","applications","members","policies","reports"] },
  claims_officer: { label: "Claims Officer", pages: ["overview","claims","policies","reports"] },
  finance_officer: { label: "Finance Officer", pages: ["overview","finance","policies","reports"] }
};
function showLogin(message="") {
  appShell.hidden = true;
  loginScreen.hidden = false;
  loginMessage.textContent = message;
}
function showWorkspace(profile, user) {
  const access = roleOptions[profile.role];
  if (!access || !profile.active) {
    showLogin("Your staff profile is inactive or has an unsupported role. Contact the system administrator.");
    return;
  }
  loginScreen.hidden = true;
  appShell.hidden = false;
  const roleSelect = document.getElementById("roleSelect");
  roleSelect.value = access.label;
  roleSelect.disabled = true;
  roleSelect.title = "Your role is assigned by the system administrator.";
  document.querySelectorAll(".nav-link").forEach(link => {
    link.hidden = !access.pages.includes(link.dataset.page);
  });
  const name = profile.full_name || user.email || "Staff member";
  const mini = document.querySelector(".profile-mini");
  if (mini) {
    mini.querySelector("strong").textContent = name;
    mini.querySelector("small").textContent = access.label;
    mini.querySelector(".avatar").textContent = name.split(/\\s+/).map(part=>part[0]).slice(0,2).join("").toUpperCase();
    mini.querySelector(".signout-btn")?.remove();
    const signOut = document.createElement("button");
    signOut.className = "signout-btn";
    signOut.type = "button";
    signOut.textContent = "Sign out";
    signOut.addEventListener("click", async () => {
      await supabaseClient.auth.signOut();
      showLogin("You have signed out.");
    });
    mini.appendChild(signOut);
  }
  const page = access.pages.includes("overview") ? "overview" : access.pages[0];
  if (typeof navigate === "function") navigate(page);
}
async function loadStaffSession(session) {
  if (!session) { showLogin(); return; }
  showLogin("Checking your staff access…");
  const { data: profile, error } = await supabaseClient
    .from("profiles")
    .select("id, full_name, role, active")
    .eq("id", session.user.id)
    .maybeSingle();
  if (error) {
    const detail = [error.message, error.code ? "Code: " + error.code : ""].filter(Boolean).join(" · ");
    showLogin("Staff profile lookup failed: " + detail + ". Check that the Supabase schema and profile permissions are configured.");
    console.error("Staff profile lookup failed:", error);
    return;
  }
  if (!profile) {
    await supabaseClient.auth.signOut();
    showLogin("Your login exists, but no staff profile has been provisioned. Ask the administrator to create your profile.");
    return;
  }
  showWorkspace(profile, session.user);
}
document.getElementById("googleLoginBtn").addEventListener("click", async () => {
  loginMessage.textContent = "Redirecting to Google…";
  const { error } = await supabaseClient.auth.signInWithOAuth({
    provider: "google",
    options: {
      redirectTo: window.location.origin + window.location.pathname,
      queryParams: { prompt: "select_account" }
    }
  });
  if (error) loginMessage.textContent = "Google sign-in could not start: " + error.message;
});
loginForm.addEventListener("submit", async event => {
  event.preventDefault();
  const button = loginForm.querySelector("button[type=submit]");
  button.disabled = true;
  loginMessage.textContent = "Signing in…";
  const { data, error } = await supabaseClient.auth.signInWithPassword({
    email: document.getElementById("loginEmail").value.trim(),
    password: document.getElementById("loginPassword").value
  });
  button.disabled = false;
  if (error) {
    loginMessage.textContent = error.message;
    return;
  }
  await loadStaffSession(data.session);
});
supabaseClient.auth.onAuthStateChange((_event, session) => {
  if (!session) showLogin();
  else setTimeout(() => loadStaffSession(session), 0);
});
(async () => {
  const { data: { session } } = await supabaseClient.auth.getSession();
  await loadStaffSession(session);
})();
