# Closed-test phone acceptance record

Build/versionCode: **PENDING**  |  Upload certificate: **PENDING**
Phone/model: **PENDING**  |  Android version: **PENDING**
Installed from closed-test track: **PENDING**  |  Tester/date: **PENDING**

Record Pass/Fail, the exact observed result and a screenshot or diagnostic where
useful. Cloud widget/browser tests do not mark these hardware checks as passed.
Use a safe stationary location or a short walk for GPS testing.

| Check | Action and required result | Result |
| --- | --- | --- |
| Clean install/start | Open from the icon; dashboard renders, controls respond, no crash or indefinite splash. | PENDING |
| Latest app update | Upgrade an existing install; saved settings and trips remain. | PENDING |
| Official weather | Current synopsis and native issue/expiry times agree with the Met Office bulletin. Generic unavailable text is omitted from warning rows. | PENDING |
| Warning links | With Antigua and Barbuda warnings, tapping Official Weather offers the daily bulletin plus both original warning links. Open each link, return successfully; warning rows remain red. | PENDING |
| Single/no warning | One warning offers bulletin + warning. With none, daily bulletin opens directly. Use the natural feed state or an isolated test fixture; never publish fake warnings. | PENDING |
| Rain playback | Play through hourly transitions and history/forecast boundary; no unexplained stop, backward jump or disappearing rain. Different-model transitions may blend real frames. | PENDING |
| Radar resume | Background, lock/unlock, reopen and change Wi-Fi/mobile data. Player reconnects and preserves honest source times; no false current forecast while offline. | PENDING |
| GPS denied | Deny permission and disable device location. Navigation explains the condition and remains usable without a crash. Permanent denial offers a usable settings/retry path. | PENDING |
| GPS granted | Grant precise location; position and heading update correctly. Approximate/poor fixes do not fabricate measured movement. | PENDING |
| Route service | Plan a known water route while online; hosted routing responds without a laptop. A failed request shows an error, not a straight-line substitute. | PENDING |
| Trip recording | Start, obtain several real fixes, stop; time, distance and speeds agree with the measured path. | PENDING |
| Trip restart | While recording, close/kill then reopen. Continue/Finish/Discard choices work; restored trip invents no connecting distance across the unrecorded gap. | PENDING |
| Foreground limitation | Lock/background the app and inspect the resulting journal. Confirm the actual limitation; do not promise background recording without a tested Android location service. | PENDING |
| Offline behaviour | Turn off networking; saved trips still restore and measurements retained locally remain honest. New maps/weather/routing may be unavailable and must not be presented as fresh. | PENDING |
| Save failure | Exercise an isolated storage-failure test; app visibly reports that recording was not saved. Never destroy a user's real journal to test this. | PENDING |
| Battery/layout | Check a representative recording/playback session, rotation, large text and supported screen sizes. Record battery and responsiveness observations. | PENDING |
| Privacy/build | Verify release permissions, no debug signing/flags, policy/support links, chosen backup behaviour and correct release version. | PENDING |

Store the completed record with the signed beta artifact and its SHA-256. Failed
checks block the beta acceptance decision until corrected and rechecked.
