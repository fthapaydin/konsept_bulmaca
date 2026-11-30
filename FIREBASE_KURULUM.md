# eKare Bulmaca — Firebase (Google & Facebook Giriş + Bulut Yedekleme)

Firebase altyapısı **`ekare-kbulmaca`** projesi altında oluşturulmuştur:

- **Firebase Proje ID:** `ekare-kbulmaca`
- **Firebase Console:** https://console.firebase.google.com/project/ekare-kbulmaca/overview
- **Android Paket Adı:** `fatalsoft.kbulmaca`
- **Android App ID:** `1:510425224989:android:245d5e8f6127faf42bf3f4`
- **Cloud Firestore:** `(default)` — `eur3` (Avrupa) bölgesi, `firestore.rules` canlı yayında
- **Kayıtlı SHA Sertifikaları:**
  - Upload Release SHA-1: `20:5E:E0:3B:93:84:35:7E:B4:C9:2E:9F:78:F0:19:88:2F:8E:D4:D8`
  - Upload Release SHA-256: `5E:CB:61:5C:B6:DF:DA:AC:9A:62:06:25:A5:72:75:1A:2E:D0:08:3F:57:A1:1D:08:F3:7E:C4:89:3D:69:2E:AB`
  - Yerel Debug SHA-1: `45:FB:FD:CE:53:8E:D4:8D:70:15:B5:28:F3:83:AF:99:1E:A3:BF:2F`

---

### 1. Authentication Sağlayıcılarını Açma (Tek Seferlik)
https://console.firebase.google.com/project/ekare-kbulmaca/authentication/providers

1. **Google:** **Başlayın → Google → Etkinleştir → Destek e-postası seç → Kaydet**.
2. **Facebook *(İsteğe Bağlı)*:**
   - https://developers.facebook.com üzerinden Meta uygulamanızdan **App ID** ve **App Secret** alın.
   - Privacy Policy URL: `https://fthapaydin.github.io/konsept_bulmaca/privacy-policy.html`
   - Data Deletion URL: `https://fthapaydin.github.io/konsept_bulmaca/delete-account.html`
   - Firebase Console → **Authentication → Sign-in method → Facebook → Etkinleştir** → App ID + App Secret yapıştır → Kaydet.
   - Meta Developers → **Facebook Login → Settings → Valid OAuth Redirect URIs** alanına şu adresi ekleyin:
     ```text
     https://ekare-kbulmaca.firebaseapp.com/__/auth/handler
     ```

### 2. Google Play App Signing SHA-1'i Ekleyin *(Play Store Yayınından Sonra Zorunlu)*
Play Console → **Test et ve yayınla → Kurulum → Uygulama imzalama** sayfasındaki **"Uygulama imzalama anahtarı sertifikası" SHA-1** değerini alıp CLI ile ekleyin:
```powershell
firebase apps:android:sha:create 1:510425224989:android:245d5e8f6127faf42bf3f4 <PLAY_SIGNING_SHA1> --project ekare-kbulmaca
```

### 3. `google-services.json` Yenileme & İmzalı Derleme
Sağlayıcı veya SHA eklendikten sonra yapılandırmayı güncelleyip derleyin:
```powershell
Remove-Item -Force android/app/google-services.json -ErrorAction SilentlyContinue
firebase apps:sdkconfig ANDROID 1:510425224989:android:245d5e8f6127faf42bf3f4 --project ekare-kbulmaca --out android/app/google-services.json
powershell -ExecutionPolicy Bypass -File tools/build_release.ps1
```
*(Not: `android/app/google-services.json` `.gitignore` içindedir; yerel makinede saklanır ve `build_release.ps1` derlemesine otomatik dahil edilir.)*
