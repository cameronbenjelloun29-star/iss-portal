# ISS Portal

The Islam Sales School student portal: email and password login, week-by-week roadmap, module videos, docs, fill-in Google Docs, progress ticks, and a coach admin page.

- `public/` – the site (index.html, logo, module PDFs in `sops/`)
- `supabase/schema.sql` – run once in Supabase SQL Editor
- `scripts/build.js` – Vercel build: writes `config.js` from the `SUPABASE_URL` and `SUPABASE_ANON_KEY` environment variables

Students can only create an account with an email the coach has added on the admin page.
