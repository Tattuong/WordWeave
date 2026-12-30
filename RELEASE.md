# WordWeave Android release

- The application ID is `com.WordWeaveMNG.WordWeave`. The initial version is 1.0.0+1. Increase the build number for every subsequent upload.
- The assigned MNG endpoint is https://api2.blwsmartware.net/N339.json. The local file `iap_config/N339.json` is an offline template with `disable` set to 1. The live response can differ from the template. A nonempty `id` must match the application ID.
- The app reads the switch at startup, resume, Shop entry and checkout. A failed request, missing or invalid response, 6-second timeout or disabled switch blocks new billing. Google Play products need to be available on the testing account. The local Shop remains accessible.
- In Play Console create the ten repeatable one-time products `ww_pack_1` to `ww_pack_10` and the permanent product `ww_amber`. Check values in iap_config/iap_products.json. Configure prices, supported regions, active purchase options and test on an internal track. Test cancellation, pending payment, repeated checkout, interrupted delivery and restore with license testers.
- Billing uses client-side order checks and a local token digest for duplicate delivery prevention. There is no server validation, cryptographic receipt validation, cross-device coin sync or automatic refund reconciliation. Local data is vulnerable to device modification. Review those limitations before enabling paid products.
- Back up android/app/upload-keystore.jks and android/key.properties securely and separately. They are excluded from the source archive and Git. To build a signed release from the ZIP, restore both and set storeFile to the absolute key path. Run `flutter build appbundle --release` and `flutter build apk --release --target-platform android-arm64`. Verify with jarsigner and apksigner, then check the upload certificate in Play Console.
- Before distribution, complete listing copy, screenshots, privacy policy, Data safety, audience, content rating and review the current Play requirements for the developer account. No upload or purchase is performed by the project generator.

## Đổi mã MNG

Từ thư mục gốc của app, chạy `dart run tool/set_mng.dart Nxxx` với Nxxx thay bằng mã đã cấp. Lệnh đổi URL trong lib/config.dart, cập nhật catalog và đổi tên file JSON trên máy. Lệnh không tải dữ liệu lên máy chủ. Kiểm tra lại cấu hình từ xa và build lại APK, AAB sau khi đổi.
