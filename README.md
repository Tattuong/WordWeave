# WordWeave

![Android preview](docs/preview.png)

Trace a straight line through a word or tap its first and last letters. Reverse selections count. A light bulb reveals the first tile of a missing word. The puzzle book includes 12 topics and 3 difficulties. Easy plays across and down, Classic adds diagonal words, and Expert includes all eight directions. The daily puzzle uses a deterministic local date seed.

Progress is saved separately for each board. Completing a puzzle earns coins once, including after replay. Tile treatments include Amber. Tools reveal starting coordinates, word lengths and tactile feedback.

## Local development

Run `flutter pub get`, `dart analyze` and `flutter test` from this project. Use `flutter run` with an Android device. The English UI runs independently of the network and stores data in a local Hive box. Deleting app storage or uninstalling erases it. No account, private server, analytics or advertising is required.

## Shop

Earn 2 coins per eligible action, up to 40 rewards per day, plus a daily gift of 10. Double rewards applies to earned coins and gifts. Purchased items apply immediately. Use the same control to disable an item and apply it again for free. Reset appearance restores default colors, background and skin. Tool toggles are independent.

The ten coin packs and one permanent skin in `iap_config/iap_products.json` require Play configuration. The local `iap_config/N339.json` is a disabled deployment template. The assigned endpoint https://api2.blwsmartware.net/N339.json controls billing access. Failures and disabled billing leave local features available. See [RELEASE.md](RELEASE.md) for endpoint replacement, signing, client-side purchase limitations and Play testing.

Launcher artwork and store icon are available in `assets/logo.png` and `docs/play-icon.png`. Original generation prompts are in `docs/artwork.txt`. Keep the upload keystore and key properties outside source distribution.

