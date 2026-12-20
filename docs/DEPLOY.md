# Deploy: GitHub → Render (one click)

## 0. Install locally (optional)
```bash
./install.sh --local     # deps + .env.local + build
./install.sh             # full guided setup incl. Supabase migrations/functions
```

## 1. Publish to GitHub
```bash
./scripts/publish-github.sh                 # private repo, your GitHub user
./scripts/publish-github.sh my-repo --public
```

## 2. Deploy on Render
1. Render → **New → Blueprint** → select the repo (reads `render.yaml`).
2. Fill the prompted variables:
   - Web: `VITE_SUPABASE_URL`, `VITE_SUPABASE_ANON_KEY`, `VITE_DATABASE_GATEWAY_URL`
   - Gateway: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `DB_VAULT_KEY` (`openssl rand -hex 32`), `CORS_ORIGIN`
3. After first deploy, set `CORS_ORIGIN` = the web URL, `VITE_DATABASE_GATEWAY_URL` = the gateway URL, and redeploy the web service (Vite bakes env vars at build time).
4. Supabase: set `APP_ORIGIN` secret to the web URL and add it to Auth → URL Configuration → Redirect URLs.

## 3. Keep-alive (free tier)
Add repo secret `RENDER_HEALTH_URL` = `https://<gateway>.onrender.com/health`.

## Secrets rules
Never commit `.env*`. The service-role key and `DB_VAULT_KEY` live only in Render's gateway env.
