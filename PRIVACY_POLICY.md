# Gizlilik Politikası — Kareli (`fatalsoft.kbulmaca`)

**Uygulama:** Kareli  
**Paket Adı:** `fatalsoft.kbulmaca`  
**Geliştirici:** FatalSoft Inc.  
**İletişim:** `fatalsoft.inc@gmail.com`  
**Son Güncelleme:** 11 Aralık 2026  

---

## Türkçe

**Özet:** Kareli misafir olarak tamamen çevrimdışı oynanır (giriş zorunlu değildir). Yalnızca kullanıcı kendi isteğiyle **Google ile Bağla** seçeneğini kullanırsa, ilerlemeyi bulutta yedeklemek için Firebase Authentication ve Cloud Firestore kullanılır.

1. **Toplanan Veriler:** Misafir modunda hiçbir kişisel veri toplanmaz. İsteğe bağlı Google girişi yapıldığında yalnızca kullanıcı kimliği (UID), ad, e-posta ve oyun yedeği cihazlar arası senkronizasyon amacıyla saklanır; üçüncü taraflara satılmaz.
   - **Liderlik Tablosu (isteğe bağlı, varsayılan kapalı):** Google ile giriş yapıp *Profil ve Ayarlar → Sıralamaya Katıl* seçeneğini açarsanız, ipucusuz çözdüğünüz Günün Bulmacası için seçtiğiniz oyuncu adı (belirlemediyseniz "Oyuncu XXXX" biçiminde bir takma ad), çözüm süreniz, yıldız sayınız ve kullanıcı kimliğiniz (UID) Cloud Firestore'a kaydedilir ve **diğer oyuncular tarafından görülebilir**. Google hesabınızdaki ad ve e-posta sıralamada gösterilmez. Katılımı kapattığınızda veya hesabınızı sildiğinizde tüm sıralama kayıtlarınız silinir.
2. **Yerel Depolama:** Bulmaca ilerlemeniz, yıldızlarınız, puan/altın bakiyeniz, Mini Sprint rekorunuz, İngilizce Kelime Defteri kayıtlarınız, çevrimdışı senkronizasyon sepetiniz ve oyun tercihleriniz cihazınızda yerel olarak (`SharedPreferences`) saklanır.
3. **Veri ve Hesap Silme:** Uygulama içindeki *Profil ve Ayarlar → Hesabı ve Bulut Verilerini Sil* seçeneğiyle Google bağlantılı bulut hesabınızı ve tüm verilerinizi anında kalıcı olarak silebilir veya `fatalsoft.inc@gmail.com` adresinden silme talep edebilirsiniz (`docs/delete-account.html`).
4. **Üçüncü Taraf Hizmetler:** Uygulamada reklam veya takip (tracking) SDK'sı bulunmamaktadır. Yalnızca kullanıcı isteğe bağlı Google girişi yaptığında Google Firebase Authentication ve Cloud Firestore bulut yedekleme için kullanılır. İleride isteğe bağlı ödüllü reklam eklenirse bu politika ve Google Play Veri Güvenliği beyanı önceden güncellenecektir.
5. **Çocukların Gizliliği:** 13 yaş altı çocuklar dahil hiçbir kullanıcıdan bilerek kişisel veri toplanmaz.
6. **İletişim:** Her türlü soru ve talebiniz için `fatalsoft.inc@gmail.com` adresinden bize ulaşabilirsiniz.

---

## English

**Summary:** Kareli is playable fully offline as a guest with no login required. Only if you optionally choose **Sign in with Google** to back up progress across devices, Firebase Authentication and Cloud Firestore store your account identifier and gameplay progress backup.

1. **Information We Collect:** In Guest Mode, zero personal information is collected or transmitted. If you optionally link a Google account, only your Firebase UID, display name, email address, and gameplay progress backup are stored solely for cross-device cloud sync; data is never sold to third parties.
   - **Leaderboard (optional, off by default):** If you are signed in and turn on *Profile & Settings → Join Leaderboard*, for each Daily Puzzle you solve without hints your chosen player name (or a generated alias such as "Oyuncu XXXX"), solve time, star count and Firebase UID are stored in Cloud Firestore and are **visible to other players**. Your Google account name and email are never shown. Turning the option off or deleting your account removes all of your leaderboard entries.
2. **On-Device Storage:** Game progress, scores, coins, Word Notebook entries, offline sync queue, and gameplay preferences are stored locally on your device (`SharedPreferences`).
3. **Account & Data Deletion:** Delete local data anytime via *Profile & Settings → Reset All Progress*, or permanently delete your Google-linked Firebase account and cloud backup via *Profile & Settings → Delete Account & Cloud Data* (or request deletion via `fatalsoft.inc@gmail.com` / `docs/delete-account.html`).
4. **Third-Party Services:** The app contains no third-party advertising or tracking SDKs. Google Firebase Authentication and Cloud Firestore are used strictly when a user opts into cloud backup. If optional rewarded ads are introduced later, this policy and the Google Play Data Safety form will be updated beforehand.
5. **Children's Privacy:** We do not knowingly collect personal data from children under 13 or any other users.
6. **Contact:** FatalSoft Inc. — `fatalsoft.inc@gmail.com`
