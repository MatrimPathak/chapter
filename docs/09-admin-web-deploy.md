# Admin website: deploy on merge

`.github/workflows/admin-web.yml` checks `admin-web/` on pull requests that
touch it (formatting, lint, types, tests, build). When one is merged to
`main`, it runs the checks again and deploys the site to
https://chapter-admin.web.app. **Merging is the approval to deploy** (TD-73).

It deploys only the admin website. Functions, Firestore rules and indexes are
still deployed by hand: when the website needs new functions, deploy those
before merging.

## Access

No key is stored in GitHub. Google accepts GitHub's own sign-in for this
workflow file on `main` in this repository only (Workload Identity
Federation), and lets it act as `admin-web-deploy`, a service account whose
only role is Firebase Hosting Admin. That role covers every Hosting site in
`chapter-reads-prod`; it can't reach functions, Firestore or accounts.

## Set up (once, by the project's owner)

Run these before the first merge. 1447985263 is this repository's id and
80245747744 is the number of `chapter-reads-prod`.

1. Turn on the API that exchanges the sign-in:
   ```bash
   gcloud services enable sts.googleapis.com iamcredentials.googleapis.com --project chapter-reads-prod
   ```
2. Make the service account:
   ```bash
   gcloud iam service-accounts create admin-web-deploy --display-name "Admin website deploy (GitHub)" --project chapter-reads-prod
   ```
3. Let it deploy Hosting, and nothing else:
   ```bash
   gcloud projects add-iam-policy-binding chapter-reads-prod --member "serviceAccount:admin-web-deploy@chapter-reads-prod.iam.gserviceaccount.com" --role roles/firebasehosting.admin --condition None
   ```
4. Make the pool for GitHub sign-ins:
   ```bash
   gcloud iam workload-identity-pools create github --location global --display-name "GitHub Actions" --project chapter-reads-prod
   ```
5. Trust only this workflow, on `main`, in this repository:
   ```bash
   gcloud iam workload-identity-pools providers create-oidc chapter-admin-web --location global --workload-identity-pool github --issuer-uri https://token.actions.githubusercontent.com --attribute-mapping "google.subject=assertion.sub,attribute.repository_id=assertion.repository_id" --attribute-condition "assertion.repository_id == '1447985263' && assertion.ref == 'refs/heads/main' && assertion.workflow_ref == 'MatrimPathak/chapter/.github/workflows/admin-web.yml@refs/heads/main'" --project chapter-reads-prod
   ```
6. Let those sign-ins act as the service account:
   ```bash
   gcloud iam service-accounts add-iam-policy-binding admin-web-deploy@chapter-reads-prod.iam.gserviceaccount.com --member "principalSet://iam.googleapis.com/projects/80245747744/locations/global/workloadIdentityPools/github/attribute.repository_id/1447985263" --role roles/iam.workloadIdentityUser --project chapter-reads-prod
   ```
7. Copy the site's settings into GitHub as repository variables (they're
   public; they ship in the page), from the folder with your `.env.local`:
   ```bash
   gh variable set --env-file admin-web/.env.local --repo MatrimPathak/chapter
   ```

Renaming the workflow file or the repository stops deploys until the
condition in step 5 is updated.

## When something goes wrong

- **A deploy failed:** fix the cause, then run it again from GitHub → Actions →
  Admin website → Run workflow (on `main`). The live site keeps the previous
  version.
- **A bad version is live:** Firebase console → Hosting → `chapter-admin` →
  Release history → Roll back. Then revert the change on `main`, or the next
  merge puts it back.
- **By hand, as before:** `firebase deploy --only hosting:admin --project prod`
  with `admin-web/.env.local` filled in.
