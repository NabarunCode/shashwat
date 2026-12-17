# Automatic upload to Google Play (D20)

> **Now (17 Dec 2026):** builds no longer run on every merge (D37). The
> Play bundle build is run by hand on main, and it uploads by itself only
> once the secret below is set. For code 32 it was not set, so the .aab was
> uploaded by hand. The setup steps below still apply if you want the
> upload to be automatic.

After this one-time setup, every merge to `main` that changes the app builds
a signed bundle and uploads it to **Closed testing - Alpha** by itself.
Google reviews it as usual, then testers get it, and the app tells them a new
version is ready (D19). Production releases stay manual in Play Console.

The upload signs in as a **service account**: a robot Google login that can
only release this one app to testing tracks. Its key is a JSON file kept as
a GitHub secret. Free; no running cost.

Use the Shashwat Google account (the one that owns the Play developer
account) for every step.

## 1. Google Cloud: make the robot (about 8 minutes)

1. Open https://console.cloud.google.com and create a project, for example
   `shashwat-play` (top bar, project picker, New project).
2. In that project open **APIs & Services > Library**, search
   **Google Play Android Developer API** and click **Enable**.
3. Open **IAM & Admin > Service accounts > Create service account**.
   Name: `play-upload`. Skip the optional role and user steps. Done.
4. Click the new account, tab **Keys > Add key > Create new key > JSON**.
   A `.json` file downloads. Treat it like a password: keep it with the
   upload key in `OneDrive\projects\shashwat-upload-key`, never in the repo
   or in a chat.
5. Copy the account's email (it ends in `.iam.gserviceaccount.com`).

## 2. Play Console: let it release this app (about 4 minutes)

1. Play Console > **Users and permissions > Invite new users**.
2. Email: the service account email from step 1.5.
3. **App permissions > Add app > Shashwat: Bhagavad Gita Daily**, and tick
   **Release apps to testing tracks** (leave production unticked). Apply.
4. **Invite user**. (No email is sent; a robot just becomes active.)

## 3. GitHub: give the key to the build (about 2 minutes)

1. github.com/NabarunCode/shashwat > **Settings > Secrets and variables >
   Actions > New repository secret**.
2. Name: `PLAY_SERVICE_ACCOUNT_JSON`. Value: open the `.json` file in
   Notepad, select all, copy, paste. **Add secret**.

## Check it works

Actions > **Build Play bundle** > Run workflow (branch `main`). After about
10 minutes the run summary says "Uploaded to Closed testing - Alpha" and a
new release appears in Play Console under that track. A permission error
right after setup usually clears within a few hours; run it again later.

## Notes

- Without the secret, the build still works and simply skips the upload.
- Builds run by hand on other branches never upload; they are checks only.
- The Play Developer API cannot do an app's very first upload; ours was done
  by hand on 8 Dec 2026, so this is already satisfied.
- To stop automatic uploads: delete the secret, or remove the service
  account in Play Console > Users and permissions.
