# Put PetConnect online with GitHub

The file `.github/workflows/deploy.yml` builds the web app on GitHub and publishes
it every time you push to `main`. Nothing to install on your PC.

> Automatic publishing is off. GitHub runs workflows only from the top level of the repository, so move
> `pet_connect/.github` there, and set `working-directory: pet_connect` for its steps, when you are ready to publish.

## One-time setup

1. Push the project (`push_to_github.bat`).
2. On GitHub open the repository > **Settings > Pages**.
   Under *Build and deployment* choose **Source: GitHub Actions**.
3. Open the **Actions** tab and wait for *Deploy web app* to turn green
   (about 4-6 minutes the first time).
4. Your app is at `https://<owner>.github.io/<repo>/`,
   for example `https://petconnectui.github.io/pet_connect/`.
5. In Supabase > Authentication > URL Configuration add to **Redirect URLs**:
   `https://petconnectui.github.io/pet_connect/**`
   (keep `http://localhost:8080/**` for local testing).

## Private repository

GitHub Pages for a private repository needs a paid GitHub plan. On the free plan:

- make the repository public (the Supabase publishable key in the app is meant to be public; the secret key is never in the code), **or**
- keep it private and download the ready site: Actions > latest run > *web-build* artifact,
  then upload that folder to Netlify, Vercel or Firebase Hosting.

## After that

Every `push_to_github.bat` runs the checks (analyze + tests), builds and redeploys.
If a check fails the old version stays online; the red run in Actions shows why.
