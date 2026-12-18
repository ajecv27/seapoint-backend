# SeaPoint — Google Play closed-test preparation

This package prepares a closed test, not a public production release. The final
Android project, signing certificate, phone checks and Play Console eligibility
must be verified before submission.

## Check the existing Android project

Run the pinned `check-release.ps1` supplied with the release handoff from the
folder containing SeaPoint's `pubspec.yaml` and `android` directory:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\check-release.ps1
```

The default is read-only except for `seapoint-release-report.json`. It never reads
`key.properties`, keystore contents or passwords, and makes no network calls.
It checks version/build numbering, main-manifest Internet and foreground location
permissions, release manifest flags, the package ID and the declared release
signing block. It supports normal Groovy/Kotlin `release { ... }` blocks; custom
Gradle/flavour configurations need a manual review and are blocked if not understood.
Source checks do not substitute for inspecting the merged release manifest.

`preflight_passed_manual_gates_pending` means the source preflight passed. It never
means the app is approved for Play or ready for production.

## Build the closed-test AAB

1. Install the latest reviewed dashboard/bulletin-links update. Run `flutter pub get`
   and `flutter analyze` in the full project.
2. Choose the permanent package ID and an unused positive versionCode/build number.
   The existing Dart copy says `1.0.0+1`; confirm the actual project and Play history.
3. Reuse the existing release upload key if one exists. Keep it on the development
   computer. If signing is still the Flutter debug default, configure release
   signing following [Flutter's Android signing guide](https://docs.flutter.dev/deployment/android#sign-the-app).
   This checker does not create keys, change signing or select a developer identity.
4. Ensure Flutter, Java `keytool` and `jarsigner` are on PATH. After resolving source
   blockers, build and check the actual artifact:

   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File .\check-release.ps1 -BuildBundle
   ```

   This explicitly runs `flutter build appbundle --release`. It verifies the AAB
   signature and rejects an Android Debug certificate. Verify the certificate
   fingerprint against the upload certificate in Play Console. A local signature
   check does not establish upload-key ownership or Play acceptance.
5. Inspect the merged release manifest and bundle: package ID, versionCode,
   targetSdk, release debuggability, exported components, permissions, HTTPS and
   backup/data-extraction rules. Confirm the current target API requirement shown
   by Play Console at upload. Do not ship a local `SEAPOINT_ROUTING_URL` override.
6. Install the signed beta through the closed-test track and complete
   [PHONE-ACCEPTANCE.md](PHONE-ACCEPTANCE.md) on that exact build.

## Prepare Play Console

- Create/select the developer account. Its owner must supply/verify the legal
  identity, developer display name and a working privacy/support email.
- Finish the [privacy draft](PRIVACY-DRAFT.md), confirm hosting/retention details
  in [DATA-SAFETY.md](DATA-SAFETY.md), publish a final public policy URL, and add
  it to the app and Play listing. The draft is not the published policy.
- Complete the content-rating questionnaire, app-access instructions, ads
  declaration and Data safety form from the final bundle and actual services.
- Supply the final app icon, feature graphic, screenshots, description and support
  details. Do not describe foreground-only recording as background tracking or
  online maps/routing as offline navigation.
- Configure a closed-test tester list and opt-in URL. Check the account-specific
  tester-count, duration and production-access requirements in Play Console;
  requirements can change and are not inferred from a Flutter build.
- Upload the signed AAB and resolve Console/pre-launch report issues. Review the
  concrete release and tester list before starting distribution.

## Refresh reliability

The GitHub watchdog requests preventive refresh after one hour while retaining
three-hour public freshness, original model clocks, 48-hour coverage, image
checksums, the three-attempt/three-hour budget and 15-minute cooldown. Manual
reruns use actual attempt timestamps. The independent hourly recovery automation
re-runs that guarded main-branch watchdog when due, so it does not depend solely
on GitHub delivering cron events. Scheduling/connector outages can still delay
checks; monitor the resulting verified publication, not just a queued job.
