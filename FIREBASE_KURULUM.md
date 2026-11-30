# Kareli — Firebase (Google ile Giriş + Bulut Yedekleme + Canlı Günlük Bulmaca)

Firebase altyapısı **`ekare-kbulmaca`** projesi altında canlı olarak kuruludur:

- **Firebase Proje ID:** `ekare-kbulmaca`
- **Firebase Console:** https://console.firebase.google.com/project/ekare-kbulmaca/overview
- **Android Paket Adı:** `fatalsoft.kbulmaca`
- **Android App ID:** `1:510425224989:android:245d5e8f6127faf42bf3f4`
- **Authentication:** Google ile Giriş aktif (`default_web_client_id` gömülü)
- **Cloud Firestore:** `(default)` — `eur3` (Avrupa) bölgesi, `firestore.rules` canlı yayında (`users/{userId}` + `daily_puzzles/{dateKey}`)
- **Kayıtlı SHA Sertifikaları:**
  - Upload Release SHA-1: `20:5E:E0:3B:93:84:35:7E:B4:C9:2E:9F:78:F0:19:88:2F:8E:D4:D8`
  - Upload Release SHA-256: `5E:CB:61:5C:B6:DF:DA:AC:9A:62:06:25:A5:72:75:1A:2E:D0:08:3F:57:A1:1D:08:F3:7E:C4:89:3D:69:2E:AB`
  - Yerel Debug SHA-1: `45:FB:FD:CE:53:8E:D4:8D:70:15:B5:28:F3:83:AF:99:1E:A3:BF:2F`

---

### 1. Google Play App Signing SHA-1'i Ekleyin *(Play Store Yayınından Sonra Zorunlu)*
Play Console → **Test et ve yayınla → Kurulum → Uygulama imzalama** sayfasındaki **"Uygulama imzalama anahtarı sertifikası" SHA-1** değerini alıp CLI ile ekleyin:
```powershell
firebase apps:android:sha:create 1:510425224989:android:245d5e8f6127faf42bf3f4 <PLAY_SIGNING_SHA1> --project ekare-kbulmaca
```

### 2. Canlı Günlük Bulmacaları & Arşivi Firestore'a Toplu Yükleme
Günün Bulmacası ve Günlük Arşiv yalnızca internet bağlantısı varken açılır ve Firestore `daily_puzzles/{YYYY-MM-DD}` koleksiyonundan okunur. 45 günlük yeni bulmaca üretip tek komutla Firestore'a yüklemek için:
```powershell
python tools/generate_firebase_dailies.py --start 2026-11-16 --days 45
# Firebase Console -> Proje Ayarları -> Hizmet Hesapları -> "Yeni özel anahtar oluştur" ile JSON anahtarını indirin (Git'e EKLEMEYİN!)
node tools/seed_daily_puzzles.mjs --key C:\yol\ekare-kbulmaca-adminsdk.json
```
*(Gelecek tarihli belgeler `dateKey <= bugun` sorgusuyla otomatik gizlenir; günü geldiğinde uygulama güncellemesi gerekmeden tüm oyuncularda açılır.)*

### 3. `google-services.json` Yenileme & İmzalı Derleme
```powershell
Remove-Item -Force android/app/google-services.json -ErrorAction SilentlyContinue
firebase apps:sdkconfig ANDROID 1:510425224989:android:245d5e8f6127faf42bf3f4 --project ekare-kbulmaca --out android/app/google-services.json
powershell -ExecutionPolicy Bypass -File tools/build_release.ps1
```
*(Not: `android/app/google-services.json` `.gitignore` içindedir; yerel makinede saklanır ve `build_release.ps1` derlemesine otomatik dahil edilir.)*
