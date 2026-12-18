# Play Data safety worksheet — pending owner verification

Do not copy this worksheet into Play as an unconditional declaration. Answers
must match the signed bundle, actual hosting retention and current Play form.

| Flow reviewed | Destination/purpose | Release declaration to verify |
| --- | --- | --- |
| Precise GPS position, accuracy, planned route and prior guidance points | SeaPoint hosted routing/guidance over HTTPS | Location data transmitted for app functionality. Determine ephemeral processing/collection and service-provider treatment from actual retention and current Play definitions. Location is optional for weather browsing but required for live navigation. |
| Selected start/destination and forecast/radar location | Routing backend; weather/tide providers; hosted radar | Location selections and requested routes are transmitted. Distinguish fixed selected places from device GPS; verify collection/sharing classification. |
| Visible map region and tile/style/font requests | Configured map providers | Providers can infer viewed regions and receive IP/request metadata. Review provider terms and SDK data disclosures. |
| Trip journal, preferences and caches | App-private storage | No journal-history upload found in reviewed Dart code. Check Android backup/restore rules, device transfers and deletion behaviour in the final manifest/bundle. |
| IP address, URLs and request metadata | Render, GitHub and external providers | App suppresses route/guidance/tide request logs, but platform/error logging and retention are not confirmed. Do not declare zero retention from application logging alone. |
| Advertising/analytics identifiers | No advertising or dedicated analytics SDK found in reviewed pubspec | Inspect the final dependency tree and bundle and obtain SDK disclosures before answering ads, device identifiers and analytics questions. |

Owner must supply: developer identity; support/privacy email; final public privacy
policy URL; actual backend/platform retention and deletion policy; intended age
audience; final Android backup setting; applicable provider terms/licences.

Release reviewer must confirm: HTTPS on all production flows; no local routing
override; precise/approximate location declarations; foreground-only recording;
current target API requirement; account-specific closed-testing eligibility;
content rating; app-access instructions; tester opt-in and pre-launch reports.

A successful source preflight or Flutter test run does not approve these answers
or establish Play eligibility.
