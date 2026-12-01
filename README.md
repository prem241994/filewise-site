# Filewise website

The landing page and waitlist for Filewise, a Mac app for finding files and safely
cleaning up clutter. Plain HTML, CSS, and a little JavaScript: no framework, no build
step, no tracking.

| File | What it is |
|---|---|
| `index.html` | The landing page (hero, benefits, screenshots, price, waitlist, FAQ) |
| `privacy.html` | Privacy policy (**draft**: review before publishing) |
| `support.html` | Support page (**draft**) |
| `styles.css` | All styles; light and dark mode follow the visitor's system |
| `script.js` | Waitlist form: validation, sending, thank-you message |
| `assets/` | App icon, favicon, screenshots, and the social-share image `og-image.png` |
| `.nojekyll` | Tells GitHub Pages to serve the files as they are |

## Preview on your Mac

```sh
cd ~/Desktop/filewise-site
python3 -m http.server 8000
```

Then open <http://localhost:8000>. Press Control-C in Terminal to stop.

Until you connect an email tool, the form runs in **demo mode**: it checks the address
and shows the thank-you message (with a "Demo mode" note), but sends nothing.

## Connect the waitlist to your email tool

All three tools below have a free plan. Create an account, create a signup **form**,
and open its **embed / HTML** code. You need two things from it: the form's
`action="…"` address, and the `name="…"` of its email field.

Then edit the top of `script.js`:

```js
const WAITLIST = {
  endpoint: "PASTE THE FORM ADDRESS HERE",
  emailField: "email",   // the email field's name from the embed code
  mode: "cors",          // see below
};
```

…and put the same address in the `<form action="…">` in `index.html` (used only when
JavaScript is off).

What to expect from each tool. Check its current embed code, because these details change:

- **Kit (ConvertKit):** the address looks like `https://app.kit.com/forms/<FORM ID>/subscriptions`,
  the field is usually `email_address`, and `mode: "cors"`.
- **MailerLite:** the address looks like `https://assets.mailerlite.com/jsonp/<ACCOUNT>/forms/<FORM ID>/subscribe`,
  the field is usually `fields[email]`, and `mode: "cors"`.
- **Buttondown:** the address looks like `https://buttondown.com/api/emails/embed-subscribe/<USERNAME>`,
  the field is `email`, and use `mode: "no-cors"`. The browser can't read Buttondown's reply,
  so the page shows success once the request is sent.

Turn on **double opt-in** (a confirmation email) in the tool if it offers it. It keeps the
list clean and is required in some countries.

**Test it:** sign up with your own address on the live site and check it appears in the
tool. If the page shows an error, open Safari's Web Inspector (Develop → Show Web
Inspector → Console) to see why.

## Publish free with GitHub Pages

1. On github.com, click **+ → New repository**. Name it `filewise-site`, choose **Public**
   (free GitHub Pages needs a public repository), and click **Create repository**. Don't
   add a README.
2. In Terminal (the folder is already a git repository with the site committed):
   ```sh
   cd ~/Desktop/filewise-site
   git remote add origin https://github.com/YOUR-USERNAME/filewise-site.git
   git push -u origin main
   ```
3. In the repository on github.com: **Settings → Pages**. Under **Build and deployment**,
   set **Source: Deploy from a branch**, **Branch: main**, folder **/ (root)**, and click
   **Save**.
4. After a minute or two, the page shows your address, like
   `https://YOUR-USERNAME.github.io/filewise-site/`. Open it and check everything.
5. [done] Custom domain filewisemac.com (Cloudflare Registrar, DNS only, A records to GitHub Pages, www CNAME); `CNAME` file in the repo; `og:image` and `og:url` point to https://filewisemac.com/
   with that address, then commit and push again:
   ```sh
   git commit -am "Set the site address" && git push
   ```

Every later `git push` updates the live site within a minute or two.

### Optional: your own domain

Buy a domain (e.g. from Cloudflare, Namecheap, or GoDaddy). In **Settings → Pages →
Custom domain**, enter it and follow GitHub's DNS instructions, then tick **Enforce HTTPS**
once it's available. Update the `og:` addresses to the new domain.

## Before you share the link

- [x] Support email: filewise.support@gmail.com (index, privacy, support, script.js).
- [ ] Connect the email tool in `script.js` and the form `action` in `index.html`.
- [ ] Set the real site address in the `og:image` and `og:url` tags.
- [ ] Confirm the early supporter offer ($3.99 launch week) or change it in `index.html`.
- [ ] Review `privacy.html` and `support.html`, fill in the `[BRACKETED]` parts, and remove the DRAFT banners.
- [ ] Optional: replace the screenshots with nicer ones, or add a short demo video.
