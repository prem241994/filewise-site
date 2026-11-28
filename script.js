/* Filewise waitlist form.
 *
 * Checks the email address, then sends it to your email tool without leaving
 * the page, and shows a thank-you message. There is no tracking or analytics.
 *
 * ── TO CONNECT YOUR EMAIL TOOL ────────────────────────────────────────────
 * 1. In Kit, Buttondown, or MailerLite, create a signup form and open its
 *    "embed" / "HTML" code. Copy the form's `action="…"` address.
 * 2. Paste it as `endpoint` below (and in the form's action in index.html).
 * 3. Check the name of the email field in that embed code (often "email",
 *    "email_address", or "fields[email]") and set `emailField`.
 * 4. Set `mode`: "cors" if the tool answers browser requests directly
 *    (e.g. Kit, MailerLite), or "no-cors" if it doesn't (e.g. Buttondown's
 *    embed form). With "no-cors" the browser can't read the answer, so the
 *    page assumes success once the request is sent.
 * See README.md for details.
 * ─────────────────────────────────────────────────────────────────────────
 */
const WAITLIST = {
  endpoint: "https://app.kit.com/forms/10254238/subscriptions",   // Kit form "Filewise waitlist"
  emailField: "email_address",
  mode: "cors",
};

// While the endpoint is still the placeholder, the form works in "demo mode":
// it validates and shows the success message, but sends nothing.
const DEMO_MODE = WAITLIST.endpoint.includes("REPLACE-WITH-YOUR-FORM-ADDRESS");

(function () {
  const form = document.getElementById("waitlist-form");
  if (!form) return;

  const email = document.getElementById("email");
  const honeypot = document.getElementById("website");
  const error = document.getElementById("email-error");
  const success = document.getElementById("waitlist-success");
  const demoNote = document.getElementById("demo-note");
  const button = form.querySelector('button[type="submit"]');

  // A practical check: something@something.something, no spaces.
  // (Your email tool does the final check, and sends a confirmation email if
  // you turn on double opt-in.)
  const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/;

  function showError(message) {
    error.textContent = message;
    error.hidden = false;
    email.setAttribute("aria-invalid", "true");
    email.focus();
  }

  function clearError() {
    error.hidden = true;
    error.textContent = "";
    email.removeAttribute("aria-invalid");
  }

  function showSuccess() {
    form.hidden = true;
    success.hidden = false;
    demoNote.hidden = !DEMO_MODE;
    success.focus();
  }

  // Clear the error as soon as the visitor starts fixing the address.
  email.addEventListener("input", () => {
    if (!error.hidden) clearError();
  });

  form.addEventListener("submit", async (event) => {
    event.preventDefault();
    const address = email.value.trim();

    if (address === "") {
      showError("Please enter your email address.");
      return;
    }
    if (!EMAIL_PATTERN.test(address)) {
      showError("Please enter a valid email address, like name@example.com.");
      return;
    }
    clearError();

    // A bot filled in the hidden field: pretend it worked, send nothing.
    if (honeypot.value !== "") {
      showSuccess();
      return;
    }

    if (DEMO_MODE) {
      console.warn("Filewise waitlist is in demo mode: set WAITLIST.endpoint in script.js.");
      showSuccess();
      return;
    }

    button.disabled = true;
    const originalLabel = button.textContent;
    button.textContent = "Joining…";

    try {
      const body = new FormData();
      body.append(WAITLIST.emailField, address);
      const response = await fetch(WAITLIST.endpoint, {
        method: "POST",
        body,
        mode: WAITLIST.mode,
        headers: WAITLIST.mode === "cors" ? { Accept: "application/json" } : undefined,
      });
      // "no-cors" responses can't be read ("opaque"); a sent request counts as success.
      if (response.type === "opaque" || response.ok) {
        showSuccess();
      } else {
        throw new Error("The signup service answered " + response.status);
      }
    } catch (err) {
      console.error(err);
      showError("Sorry, that didn’t work. Please try again, or email filewise.support@gmail.com.");
    } finally {
      button.disabled = false;
      button.textContent = originalLabel;
    }
  });
})();

// ---------- Promo video ----------
// Plays (muted) only while it is on screen, to save battery and data, and not at all on its
// own when the visitor has asked for reduced motion; the controls still let them play it.
(function () {
  const video = document.querySelector('video[data-autoplay-in-view]');
  if (!video) return;

  // "Sound on": browsers block autoplay with sound, so the visitor turns it on. The first
  // time, start again from the beginning so the music is heard from its first beat.
  const toggle = video.parentElement.querySelector('.sound-toggle');
  if (toggle) {
    toggle.hidden = false;
    let heardFromStart = false;
    const show = () => {
      toggle.setAttribute('aria-pressed', String(!video.muted));
      toggle.querySelector('span').textContent = video.muted ? 'Sound on' : 'Sound off';
    };
    toggle.addEventListener('click', () => {
      video.muted = !video.muted;
      if (!video.muted && !heardFromStart) { heardFromStart = true; video.currentTime = 0; }
      if (!video.muted) video.play().catch(() => {});
      show();
    });
    video.addEventListener('volumechange', show);   // the player's own mute button
  }

  const reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
  if (reduce.matches || !('IntersectionObserver' in window)) return;
  let pausedByVisitor = false;
  video.addEventListener('pause', () => { if (!video.dataset.autoPaused) pausedByVisitor = true; delete video.dataset.autoPaused; });
  video.addEventListener('play', () => { pausedByVisitor = false; });
  new IntersectionObserver(entries => {
    for (const entry of entries) {
      // isIntersecting is true even for a sliver, so go by how much of the video shows.
      const visible = entry.intersectionRatio >= 0.4;
      if (visible && !pausedByVisitor) {
        video.play().catch(() => {});
      } else if (!visible && !video.paused) {
        video.dataset.autoPaused = '1';
        video.pause();
      }
    }
  }, { threshold: 0.4 }).observe(video);
})();
