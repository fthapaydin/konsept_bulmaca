# eKare Bulmaca — Google & Facebook ile Giriş + Bulut Yedekleme Aktivasyon Rehberi

Uygulama içindeki **tüm Flutter kodu (Google + Facebook Auth), Çevrimdışı Senkronizasyon Sepeti (`SyncBasket`), akıllı yerel–bulut birleştirme (`ProfileMerger`), Gradle eklentisi, Hesap Silme ekranı ve Play Console web sayfaları** tamamen hazırdır.

Google & Facebook ile Giriş ve Firestore Bulut Yedekleme'yi canlıya almak için aşağıdaki kısa adımları tamamlamanız yeterlidir:

---

### 1. Firebase Projesi Oluşturun
1. https://console.firebase.google.com adresine gidin ve **Proje ekle** → ör. `eKare Bulmaca` oluşturun.
2. **Android uygulaması ekle** simgesine tıklayın:
   - **Android paket adı:** `com.fatalsoft.kbulmaca`
   - **Uygulama takma adı:** `eKare Bulmaca`
   - **SHA-1 Sertifika Parmak İzi (Upload Keystore — hazır):**
     ```text
     20:5E:E0:3B:93:84:35:7E:B4:C9:2E:9F:78:F0:19:88:2F:8E:D4:D8
     ```
   - *(Önerilen)* **SHA-256 Parmak İzi:**
     ```text
     5E:CB:61:5C:B6:DF:DA:AC:9A:62:06:25:A5:72:75:1A:2E:D0:08:3F:57:A1:1D:08:F3:7E:C4:89:3D:69:2E:AB
     ```
3. İndirilen **`google-services.json`** dosyasını projede şu klasöre kopyalayın:
   ```text
   android/app/google-services.json
   ```

### 2. Google Play App Signing SHA-1'i Ekleyin *(Play Store Kullanıcıları İçin Zorunlu!)*
- Google Play Console → **eKare Bulmaca** → **Test et ve yayınla → Kurulum → Uygulama imzalama** sayfasındaki **"Uygulama imzalama anahtarı sertifikası" SHA-1** değerini kopyalayıp Firebase → Proje Ayarları → Android uygulamanıza **ikinci SHA-1** olarak ekleyin.

### 3. Firebase Console'da Google, Facebook ve Firestore'u Açın
1. **Google:** **Authentication → Sign-in method → Google → Etkinleştir → Kaydet** (Destek e-postası: `fatalsoft.inc@gmail.com`).
2. **Facebook:**
   - https://developers.facebook.com adresinden yeni bir uygulama oluşturun (**Authenticate and request data from users with Facebook Login**).
   - **App Settings → Basic** ekranından **App ID** ve **App Secret** değerlerini alın; Privacy Policy URL alanına `https://fthapaydin.github.io/konsept_bulmaca/privacy-policy.html`, User Data Deletion URL alanına `https://fthapaydin.github.io/konsept_bulmaca/delete-account.html` yazın.
   - Firebase Console → **Authentication → Sign-in method → Facebook → Etkinleştir** diyerek **App ID** ve **App Secret** değerlerini yapıştırın ve Firebase'in verdiği **OAuth redirect URI** (`https://<proje-id>.firebaseapp.com/__/auth/handler`) adresini kopyalayın.
   - Meta Developers → **Facebook Login → Settings → Valid OAuth Redirect URIs** kutusuna bu adresi yapıştırıp kaydedin.
   - *(Not: Uygulama Facebook girişini doğrudan Firebase Auth OAuth akışıyla (`signInWithProvider`) çalıştırır; ek Facebook SDK veya `strings.xml` anahtarı gerekmez, APK boyutu artmaz ve takip/reklam SDK'sı eklenmez.)*
3. **Firestore Database → Veritabanı oluştur (Production mode, `eur3` Avrupa)** ve **Rules** sekmesine şu güvenli kuralı yapıştırın:
   ```javascript
   rules_version = '2';
   service cloud.firestore {
     match /databases/{database}/documents {
       match /users/{userId} {
         allow read, write: if request.auth != null && request.auth.uid == userId;
       }
     }
   }
   ```

### 4. Yeni İmzalı Sürümü Derleyin (Play Console `.aab` + Test `.apk`)
```powershell
powershell -ExecutionPolicy Bypass -File tools/build_release.ps1
```
Gradle `android/app/google-services.json` dosyasını otomatik algılar; Google & Facebook ile Giriş + Çevrimdışı Senkronizasyon Sepeti doğrudan aktifleşir!

> **Not:** `google-services.json` henüz eklenmediyse bile uygulama asla çökmez; kullanıcılar %100 çevrimdışı misafir modunda sorunsuz oynamaya devam eder.
