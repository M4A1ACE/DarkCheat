# Launcher

## Build the IPA (no Mac needed)
1. Create a GitHub repo and upload everything in this folder (keep the .github folder).
2. Open the Actions tab -> "Build IPA" -> wait for the green check.
3. Download the `Launcher-ipa` artifact, unzip it to get Launcher.ipa.
4. Install with Sideloadly or AltStore (signs with your Apple ID).

## Key server
Deploy /server on any HTTPS host (Render, Railway, Fly.io, PythonAnywhere):
  pip install -r requirements.txt
  ADMIN_TOKEN=your-secret gunicorn server:app

Make keys:
  curl -X POST https://YOUR-HOST/admin/create \
    -H "X-Admin-Token: your-secret" -H "Content-Type: application/json" \
    -d '{"count":5,"days":30}'

Then edit `KeyStore.endpoint` in Sources/LauncherApp.swift to
https://YOUR-HOST/api/validate and push again to rebuild.
Note: free hosts with temporary disks wipe keys.db on restart; use a
persistent disk or swap SQLite for a hosted database.
