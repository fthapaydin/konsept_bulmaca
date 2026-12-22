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
  - Play Uygulama İmzalama (18.12.2026'da eklendi; klasik, kuantum sonrası ve önceki anahtar):
    - SHA-1: `DC:A9:EE:F7:77:93:78:93:4D:28:5F:3C:58:75:21:7D:A4:43:BE:2D`
    - SHA-1: `9A:D9:69:C1:D4:59:10:D5:89:86:CA:24:82:B4:C9:CD:30:B2:C1:0A`
    - SHA-1: `F9:09:A7:0F:92:0E:86:9D:35:31:6A:F4:3A:36:88:FE:DD:AF:E5:C8`
    - SHA-256: `38:A5:A4:95:CB:0A:22:08:CB:AF:06:F2:67:14:59:43:ED:02:DA:34:08:AB:76:93:18:9E:C2:8F:97:F8:28:7C`
    - SHA-256: `CF:91:84:B2:F1:A3:67:FC:19:15:D9:75:D4:20:70:B5:ED:42:0B:09:F6:E8:A3:A6:86:CD:28:50:F0:05:75:9D`
    - SHA-256: `01:CD:0F:BE:27:F1:FD:1A:83:C9:E9:0A:B2:AF:15:B4:C6:E4:78:40:43:E4:47:FA:61:6C:5E:6E:48:CC:45:1C`

---

### 1. Google Play App Signing SHA-1'i Ekleyin *(Yapıldı — 18.12.2026)*
Play Console'daki tüm uygulama imzalama parmak izleri yukarıdaki listede kayıtlı. İmzalama anahtarı ileride yeniden yükseltilirse yeni değerleri aynı komutla ekleyin.

Play Console → **Test et ve yayınla → Kurulum → Uygulama imzalama** sayfasındaki **"Uygulama imzalama anahtarı sertifikası" SHA-1** değerini alıp CLI ile ekleyin:
```powershell
firebase apps:android:sha:create 1:510425224989:android:245d5e8f6127faf42bf3f4 <PLAY_SIGNING_SHA1> --project ekare-kbulmaca
```

### 2. Canlı Günlük Bulmacaları & Arşivi Firestore'a Toplu Yükleme
Günün Bulmacası ve Günlük Arşiv yalnızca internet bağlantısı varken açılır. Önce Firestore `daily_puzzles/{YYYY-MM-DD}` koleksiyonuna, o günün belgesi yoksa uygulamayla gelen `assets/puzzles/calendar.json` takvimine bakılır. 45 günlük yeni bulmaca üretip tek komutla Firestore'a yüklemek için:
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
