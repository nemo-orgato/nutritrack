# NutriTrack

**Use it on your phone (simple version):** you do **not** need Supabase, accounts, or a database. Build or deploy the app **without** setting `VITE_SUPABASE_*` in the environment. Open the site in **Safari** on your iPhone → tap **Share** (square with arrow) → **Add to Home Screen**. Your logs stay **on that phone** only.

Optional later: add Supabase env vars if you want login and cloud backup (advanced).

Nutrition and activity tracker (React, TypeScript, Vite). Optimized for **iPhone Safari**; works in any browser.

## Commands

- `npm run dev` — local dev (needs `.env` with Supabase keys for auth/sync)
- `npm run build` — typecheck + production bundle
- `npm run preview` — preview the production build
- `npm test` — Vitest

## Environment

Copy `.env.example` to `.env.local` (or configure the same variables on Vercel):

- `VITE_SUPABASE_URL`
- `VITE_SUPABASE_ANON_KEY`

Create a [Supabase](https://supabase.com) project, then run the SQL in [`supabase/migrations/001_initial.sql`](supabase/migrations/001_initial.sql) in the SQL editor (tables + RLS + signup profile trigger).

Under **Authentication → Providers**, enable Email. For faster testing you can disable “Confirm email” in Auth settings.

## Deploy `https://nemo.orgato`

1. Point DNS for `nemo.orgato` at your host (e.g. Vercel: add the domain in the project → DNS instructions).
2. Connect the Git repo (or upload) and set `VITE_SUPABASE_*` in **Project → Settings → Environment Variables**.
3. Build command: `npm run build`, output directory: `dist`. This repo includes [`vercel.json`](vercel.json) SPA rewrites.

Opening `https://nemo.orgato` on iPhone: use Safari → **Share → Add to Home Screen** for a full-screen app-like shell (`manifest.webmanifest` + Apple meta tags).

## Optional: Capacitor iOS shell

The hosted URL is also loaded inside a native wrapper so you ship an App Store build without duplicating UI:

```bash
npm run build
npx cap sync ios
npx cap open ios
```

[`capacitor.config.ts`](capacitor.config.ts) points at `https://nemo.orgato` so the binary always loads your latest deploy.

## Legacy browser storage

If you used the original HTML prototype, legacy `localStorage` keys are still migrated into `nutritrack_app_v1` for offline cache; **after you sign in**, cloud data from Supabase replaces what you see.
