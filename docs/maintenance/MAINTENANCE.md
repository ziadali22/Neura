# Neura — Maintenance Runbook

Firebase project: `neura-8a679` (Firestore `nam5`, Storage, Auth, Cloud Functions).
Owner account: needs Owner/Editor access for the person running these checks.

## One-time setup

| Item | Status | How |
|---|---|---|
| Crashlytics SDK + dSYM upload | Done (in app) | `FirebaseCrashlytics` linked; "Upload Crashlytics dSYMs" build phase runs on Release builds only. Starts on `FirebaseApp.configure()`. |
| Crashlytics dashboard | To do (console) | Firebase console → Crashlytics → open it once after the first Release/TestFlight build runs. |
| Crashlytics alerts | To do (console) | Firebase console → Alerts (bell) → enable new fatal issue, regressed issue and velocity alerts by email. |
| Firestore daily backups | Done 2026-12-12 | Schedule `7f4b9f7c-…`, daily, 7-day retention. Check: `gcloud firestore backups list --project=neura-8a679` |
| Firestore point-in-time recovery | Off (optional) | `gcloud firestore databases update --project=neura-8a679 --database='(default)' --enable-pitr` (extra storage cost) |
| Cloud Functions error alert | Done 2026-12-12 | Log metric `cloud-functions-errors` (severity ≥ ERROR on `deleteuserdata`, `getshareurl`, `share`) → alert policy "Neura Cloud Functions errors" → email channel "Neura maintainer". Add any new function's Cloud Run service name to the metric filter. |
| Budget alert | Done | Firebase-created $10/month budget, alerts at 50 / 90 / 100% to billing admins and the "Neura maintainer" email channel. |

Access: CLI work uses the `neuratech.sec@gmail.com` account. Prefer granting the maintainer account Editor on the project.

## Weekly (~1–2 h)

1. **Firebase health** — status.firebase.google.com; Firestore, Storage and Auth usage graphs for anything unusual.
2. **Crashes** — Crashlytics: new issues, regressions, crash-free users %. Cross-check App Store Connect → TestFlight/crashes.
3. **Backend** — Cloud Functions logs: errors, timeouts, cold-start spikes; failed QR share uploads/redirects.
4. **Sync** — Firestore/Storage errors from the sync services (documents, Health Card, calendar, folders, growth photos, preferences, encryption keys).
5. **Auth** — sign-in with Apple and Google, sign-up, sign-out, account deletion on a real device.
6. **Notifications** — reminders are local (not push): on a device, schedule a calendar reminder and a document-expiry reminder and confirm they fire.
7. **Security** — Auth users list for spikes or odd sign-ups; Storage/Firestore usage for unexpected traffic; any rules changes.
8. **App sanity pass (~20 min)** — scan a document, upload, open viewer, share via QR, Health Card edit + PDF, calendar entry, CloudKit backup/restore toggle, paywall loads.

## Monthly (~3–4 h)

1. Firebase usage, quotas and costs vs last month (Billing reports).
2. Storage growth and Firestore read/write trends; check indexes.
3. Review `firestore.rules` and `storage.rules`; IAM members on the project.
4. Confirm backups exist (`gcloud firestore backups list --project=neura-8a679`) and test a restore to a scratch database once a quarter.
5. SDK updates: firebase-ios-sdk, GoogleSignIn-iOS, facebook-ios-sdk, mixpanel-swift, lottie-ios; `npm outdated` in `functions/` and Node runtime support.
6. iOS compatibility: test on the latest iOS beta; review Xcode deprecation warnings.
7. Recurring bugs and tech debt list.
8. Certificates, push/APNs keys, App Store Connect agreements, API keys, Firebase config, StoreKit products.

## As needed (billed separately)

Critical bugs, App Store submission issues and rejections, security vulnerabilities, major SDK or iOS migrations.

## Report template

```
Neura maintenance — week of <date>
Status: OK / needs attention
Crash-free users: __%   New crash issues: __
Function errors: __     Sync issues: __
Core features pass: yes/no  (notes)
Actions taken:
Follow-ups:
Hours: __
```
