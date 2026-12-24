# ChiffonMai 3.2.0 App Review notes

Copy only the text inside the block. Check the labels on the submitted build, fill in the device and build details, and omit the video line if no recording is attached. Use the dedicated sign-in fields for credentials.

```text
ChiffonMai is a free, unofficial companion for maimai DX players. It helps them find songs, analyze scores and plan practice. It is independent of SEGA. There are no ads, in-app purchases or subscriptions. Contact ChiffonOwO at chiffonowo@foxmail.com.

Test device and OS    {{DEVICE}}, iOS {{IOS_VERSION}}, version 3.2.0 (65)

Changes in this version
Multiple accounts and OAuth sign-in, Home Screen and Lock Screen widgets, a Live Activity for multi-service sync, a public feedback board, surveys and section practice. Chart package export now includes an option to add a background video (pv.mp4).

Explore without signing in
After onboarding, open Library, search for a song and open its details to switch difficulties and preview a chart. Cabinet screen previews simulate the display on the phone. No physical cabinet or arcade QR code is needed to browse songs or retrieve the demo account's existing scores.

Review account
1. Use the Diving-Fish account in the review sign-in fields. Go to Me → Accounts and authorization → Links & authorization → Diving-Fish. Select the OAuth sign-in option.
2. Sign in at auth.diving-fish.com in the browser, approve access, then return to the app and wait for confirmation. Check which account is selected if the browser already has a session.
3. In Me, choose Pull scores & update data, select Diving-Fish and confirm. Check Rating on the home screen and Best50 in the scores tab. Switch account lists saved accounts.
4. Open a played chart from the score list and select Community. Users can rate charts, delete their own comments, report a comment or block its author. Reports go to the service, with email as a fallback. System settings → Other includes blocked users and account permissions.
5. Me → Report an issue opens a public board with requests and developer replies. Titles, descriptions and images are public. The private contact field is visible to the developer. The More menu on other users' posts and replies lets you report them by email or block the author. Anonymous content can be hidden. Please keep credentials out of posts. For multiplayer, open Play and select the multiplayer song quiz. A signed-in reviewer can view or create a room. A full match requires other players.

iOS features
On iOS 16.2 or later, retrieve scores and add the ChiffonMai Rating widget from the system widget gallery. Rating also supports the Lock Screen. Multi-service sync can show a Live Activity on supported devices when enabled. Sync and scheduled sync are optional.

Data removal
Test this last. Me → Accounts and authorization → Delete account shows the scope before confirmation. It removes the local profile, credentials and score cache and requests cancellation of scheduled sync and removal of associated comments, ratings and leaderboard entries. The result lists incomplete items and offers email assistance. Third-party accounts remain with their providers.

External services and availability
Diving-Fish, LXNS and AWMC provide sign-in, catalogs or scores. ChiffonMai handles authorization callbacks, community features, feedback, rankings and optional scheduled sync. Score Hub handles optional score image recognition. AWMC, DXRating and Union supply chart data, tags or media. Song versions and score availability vary by regional catalog and provider. Arcade maps use NearCade and map services. Voluntary support unlocks no features.
Privacy policy https://chiffonmai.cloud/privacy/
```
