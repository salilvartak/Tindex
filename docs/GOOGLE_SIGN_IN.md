# Google sign-in for Tindex: what is needed

Google sign-in on Android goes through Firebase Authentication. Steps 1 to 7 are done by the app owner
(they need a Google account login). Everything after "Send me" is done in code.

## 1. Decide the app ID (do this first)

The app ID is currently `com.tindex.tindex`. Google ties sign-in to it, so changing it later means
redoing the setup. If you want a different one (for example `com.yourname.tindex`), say so before step 3.

## 2. Create a Firebase project

1. Open https://console.firebase.google.com and sign in.
2. Add project, name it `Tindex`.
3. Google Analytics is optional; the app does not need it.

## 3. Add the Android app

1. Project overview, then the Android icon.
2. Package name: the app ID from step 1.
3. App nickname: `Tindex Android`.
4. Skip the "download config" and "add SDK" steps for now; they are done after step 4.

## 4. Add the signing fingerprints

Google only accepts sign-in from an app signed with a key it knows. Add both fingerprints under
Project settings, then Your apps, then Android app, then Add fingerprint.

| Key | When it is used | SHA-1 | SHA-256 |
|---|---|---|---|
| Debug key (made in the build container) | Test builds today | `E2:0F:30:03:C5:49:D6:F3:E7:02:01:2A:1F:B5:1D:F6:2B:9F:67:16` | `94:4C:BE:AF:E1:4C:AA:94:13:CB:C5:53:63:AB:64:8B:E0:97:39:45:DA:31:19:6B:65:59:77:A7:F5:21:63:55` |

Important: the debug key above was generated inside a temporary container. A new build session will
generate a different one, and sign-in would stop working. Use a permanent key instead:

- **Recommended:** create one permanent release key (`tindex-release.jks`) and keep it safe. Anyone
  holding it can publish updates as you. Back it up; if it is lost, existing installs cannot be updated.
  Add its SHA-1 and SHA-256 here instead of the debug ones.
- If you publish to Google Play with "Play App Signing", also add the SHA-1 and SHA-256 that Play
  Console shows under Setup, then App signing.

Get a key's fingerprints with:

```bash
keytool -list -v -keystore tindex-release.jks -alias tindex
```

## 5. Turn on Google as a sign-in method

1. Build, then Authentication, then Get started.
2. Sign-in method tab, then Google, then Enable.
3. Choose a support email (your own), then Save.

## 6. Download `google-services.json`

1. Project settings, then Your apps, then Android app.
2. Download `google-services.json`. Download it again after steps 4 and 5 if you got it earlier, because
   it must contain the OAuth client entries.
3. It contains project identifiers, not passwords, so it is normal to keep it in the app's repository.

## 7. OAuth consent screen (Google Cloud)

Firebase creates the Google Cloud project for you.

1. Open https://console.cloud.google.com, pick the same project.
2. APIs and Services, then OAuth consent screen.
3. User type: External. App name `Tindex`, support email and developer email: yours.
4. Scopes: only the defaults (email, profile, openid). These need no Google review.
5. While status is "Testing", only listed test users can sign in. Add your own email under Test users,
   or press "Publish app" to let anyone sign in (not needed for personal use).

## Send me

- The app ID, if you changed it.
- `google-services.json` (paste it or put it at `android/app/google-services.json`).
- Which key to sign with: the permanent release key (and how you want to hand it over), or the debug key
  for testing only.

## What I do in code afterwards

- Add `firebase_core`, `firebase_auth` and `google_sign_in`, and the Google services Gradle plugin.
- Replace the placeholder buttons on the sign-in screen with real Google sign-in; "Skip for now" keeps working.
- Show the real name, email and photo on the profile screen; make "Sign out" really sign out.
- Keep saved stories and taste on the phone as they are today. Syncing them across devices is a
  separate step (Cloud Firestore) and needs its own setup and rules.

## Notes and gotchas

- **Email links:** Firebase's passwordless "email link" sign-in used Dynamic Links, which Google shut
  down. It now needs a hosting domain and app-link files. Easier options: Google only, or email
  one-time codes through a small backend.
- **Sign-in fails with error 10 or 12500:** almost always a fingerprint that is not registered (step 4),
  or `google-services.json` downloaded before the fingerprints and Google method were added.
- **Different phone, same app:** works, because sign-in depends on the app's signing key, not the device.
- **Privacy:** only email and name are requested. Put a privacy policy link in the consent screen before
  publishing publicly.
