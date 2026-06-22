# Headshot Forbidden

Godot Engine 4.6+ ile geliştirilen VR/PC test modlu okçuluk oyunu.

Temel kural: Elmayı vur, adamı koru.  
Kafa vuruşu yasak. Adam ölürse kaybedersin. Elmayı vurursan kazanırsın.

UI dili ağırlıklı Almanca tutulmuştur.

---

## Teknik Bilgiler

- Oyun motoru: Godot Engine 4.6+
- Render modu: Compatibility / Forward+
- Hedef platform: VR OpenXR ve PC test modu
- Test kontrolü:
  - Mouse hareketi: kamera bakışı
  - Sol tık / Space: ok fırlatma
  - ESC: oyun içi pause menüsü

---

## Kurulum Notları

`Game_Manager.gd` mutlaka Autoload olarak eklenmelidir.

Godot içinde:

```text
Project > Project Settings > Globals > Autoload
Path: res://Game_Manager.gd
Name: GameManager
Add
Bundan sonra global erişim yolu:

/root/GameManager
Main.tscn içinde ayrıca sahneye eklenmiş ikinci bir GameManager node’u bırakılmamalıdır. Autoload olan yeterlidir.

Fizik Katmanları
Katman	Ad	Kullanım
Layer 1	Environment	Zemin, duvar, statik çevre
Layer 2	Player_VR	Kamera, VR eller/kontrolcüler
Layer 3	Arrow	Fırlatılan ok
Layer 4	Target_Hitboxes	Adam gövdesi, kafa, elma hitbox’ları
Önemli mevcut ayar:

Arrow collision_layer = 4     # Layer 3
Arrow collision_mask = 9      # Layer 1 + Layer 4
Yani ok hem zemini hem hedef hitbox’larını görür.

Ana Sahneler
MainMenu.tscn
Ana menü sahnesidir.

İçerik:

MainMenu
  Background
  Title
  MenuButtons
	StartButton
	SettingsButton
	ExitButton
  DifficultyPanel
	ArrowCountSlider
	AppleSizeSlider
	ManHealthSlider
main_menu.gd runtime’da layout’u toparlar. Editor’daki bozuk anchor/offset değerleri oyun açılırken kod tarafından düzeltilir.

Menü ayarları:

Pfeile: toplam ok sayısı
Apfelgröße: elma hitbox/görsel ölçeği
Tod nach Körpertreffern: adamın kaç gövde vuruşunda öleceği
Ayarlar slider oynatıldıkça otomatik olarak /root/GameManager içine kaydedilir.

Optionen panelinde × kapatma butonu vardır. Kapatınca ana menü butonları geri gelir.

Starten butonu seçili ayarlarla direkt Main.tscn sahnesine geçer. (Buton adı “Spiel Starten” → “Starten” olarak güncellendi — bkz. Update 17.06.2026)

Main.tscn
Ana oyun sahnesidir.

İçerik:

Node3D
  XROrigin3D
	XRCamera3D
	  ArrowSpawn
	RightHand_Arrow
	LeftHand_Bow
  TargetMan
  DirectionalLight3D
  WorldEnvironment
  Ground
  UI
	PauseMenu
	  ColorRect
	  VBoxContainer
		ResumeButton
		RestartButton
		QuitButton
  BullseyeTarget
UI bir CanvasLayer’dır.
PauseMenu oyun başında kapalıdır. ESC’ye basınca ekranın ortasında açılır.

Pause davranışı:

Weiter: oyuna döner
Neustarten: mevcut sahneyi yeniden başlatır
Hauptmenü: MainMenu.tscn sahnesine döner
TargetMan.tscn
Hedef sistemidir.

Önemli node’lar:

TargetMan
  HeadHitbox
  BodyHitbox
  AppleHitbox
Gruplar:

HeadHitbox  -> hitbox_head
BodyHitbox  -> hitbox_body
AppleHitbox -> hitbox_apple
Hitbox’lar StaticBody3D olarak ayarlanmıştır. Bu sayede ok üzerindeki RigidBody3D.body_entered sinyaliyle temas algılanır.

Arrow.tscn
Ok sahnesidir.

İçerik:

Arrow             RigidBody3D
  ArrowMesh
  CollisionShape3D
  RayCast3D
Önemli ayarlar:

Contact Monitor: On
Max Contacts Reported: 8
Continuous CD: On önerilir
Collision Layer: Layer 3
Collision Mask: Layer 1 + Layer 4
Ok collision shape’i küçük tutulmalıdır. Önerilen başlangıç:

CylinderShape3D
Radius: 0.02 - 0.04
Height: 0.7 - 1.4
Büyük collision shape kafa vuruşlarını haksız kolaylaştırır.

ArcheryTarget.tscn
Ek hedef tahtası sistemidir. Klasik okçuluk hedefi mantığıyla çalışır ve isabetin merkeze yakınlığına göre farklı puanlar verir.

İçerik:

BullseyeTarget (Node3D)
  Node
  CenterHitbox
	CollisionShape3D
  InnerHitbox
	CollisionShape3D
  OuterHitbox
	CollisionShape3D

Gruplar / İsim Kontrolleri:
CenterHitbox  -> target_center (Bullseye)
InnerHitbox   -> target_inner (İç Halka)
OuterHitbox   -> target_outer (Dış Halka)

Hitbox’lar StaticBody3D olarak ayarlanmıştır. Bu sayede ok üzerindeki RigidBody3D.body_entered sinyaliyle temas algılanır.
Önemli Not: Sistemin düzgün çalışması ve okların içinden geçmemesi için her bir Hitbox'ın (Center, Inner, Outer) sağ panelden Collision Layer ayarının Layer 4 (Target_Hitboxes) olarak seçili olduğundan emin olunmalıdır.

Script Mimarisi
Game_Manager.gd
Global oyun kurallarını yönetir.

Sorumlulukları:

Ok sayısı
Adamın kalan canı/gövde vuruş hakkı
Elma ölçeği
Kazanma/kaybetme durumu
HUD oluşturma
Can barı güncelleme
Sonuç ekranı gösterme
Mevcut oyun akışı:

AppleHitbox vuruldu -> kazanma ekranı
HeadHitbox vuruldu -> kaybetme ekranı
BodyHitbox vuruldu -> can barı düşer
Body hit sayısı limite ulaşırsa -> kaybetme ekranı
Ok biter ve elma vurulmamışsa -> kaybetme ekranı
Can sistemi artık klasik 100 HP yerine seçilen gövde vuruş sayısına göre çalışır.

Örnek:

Tod nach Körpertreffern = 4
Adam 4 gövde vuruşunda ölür. Can barı da 4 parçalık davranır.

PlayerTest.gd
PC test ve ok fırlatma kontrolünü yönetir.

Sorumlulukları:

Mouse ile kamera döndürme
Sol tık / Space ile ok fırlatma
ESC pause menüsü
Ok bittiğinde veya oyun bittiyse yeni ok fırlatmayı engelleme
Önerilen test ayarları:

@export var shoot_power: float = 18.0
Ok çok uzağa gidiyorsa shoot_power düşürülmelidir. Gerekirse ok oluşturulduktan sonra:

arrow_instance.gravity_scale = 1.6
kullanılabilir.

Arrow.gd
Okun uçuş yönünü ve çarpışma algısını yönetir.

Debug çıktıları çarpışma testinde önemlidir:

Arrow ready. layer=4 mask=9
Arrow collided with: BodyHitbox groups=[hitbox_body]
HIT DETECTED: body
Bu loglar görülüyorsa çarpışma sistemi çalışıyor demektir.

Bugünkü Güncellemeler
Ana menü responsive hale getirildi.
Bozulan anchor/offset değerleri runtime layout koduyla toparlandı.
Menü görsel olarak kart/kutu formuna alındı.
Optionen paneli gerçek ayar paneline dönüştürüldü.
Ok sayısı, elma büyüklüğü ve adamın kaç gövde okunda öleceği slider ile ayarlanabilir hale geldi.
Los Geht’s ara butonu kaldırıldı.
Starten butonu direkt seçili ayarlarla oyuna geçiyor.
Game_Manager.gd Autoload/Singleton yapısına taşındı.
Ayarlar artık gerçekten oyuna aktarılıyor.
Oyun içi HUD eklendi:
Can barı
Kalan ok sayısı
Kazanma/kaybetme ekranı eklendi.
Ok biterse kaybetme durumu eklendi.
Adam ölürse kaybetme durumu eklendi.
Elma vurulursa kazanma durumu eklendi.
Çarpışma debug logları eklendi.
Ok çarpışmalarının çalıştığı doğrulandı:
HeadHitbox
BodyHitbox
AppleHitbox
Çarpışma Kontrol Rehberi
Oyunda ok attıktan sonra Output’ta şunlardan biri görünmeli:

Arrow collided with: BodyHitbox
HIT DETECTED: body
Arrow collided with: HeadHitbox
HIT DETECTED: head
Arrow collided with: AppleHitbox
HIT DETECTED: apple
Hiçbir şey yazmıyorsa kontrol edilecekler:

Arrow.tscn > Arrow > Contact Monitor açık mı?
Max Contacts Reported en az 4 veya 8 mi?
Arrow mask içinde Layer 1 ve Layer 4 açık mı?
Target hitbox’ları Layer 4’te mi?
Ground Layer 1’de mi?
Arrow collision shape çok büyük/küçük mü?
Ok çok hızlı gidip objenin içinden geçiyor mu? Gerekirse continuous_cd = true.
Bilinen Sorunlar / Yapılacaklar
1. Ok yere saplanmıyor
+Şu an hedef hitbox çarpışmaları algılanıyor, ancak zemin teması her zaman düzgün saplanma üretmiyor olabilir.

Kontrol edilecekler:

Ground gerçekten Layer 1’de mi?
Arrow mask Layer 1’i görüyor mu?
Output’ta Arrow collided with: Ground geliyor mu?
Arrow.gd içinde environment/ground çarpınca _stick_to_target(body) çalışıyor mu?
Çok hızlı oklar için continuous_cd = true aktif mi?
Gerekirse zemin çarpışması için body.name == "Ground" özel case olarak ayrıca ele alınmalı.

2. ✅ ÇÖZÜLDÜ — Adam modeli ile hitbox/görüntü eşleşmiyor
HeadHitbox, BodyHitbox, LeftArmHitbox, RightArmHitbox, LeftLegHitbox, RightLegHitbox node’ları oluşturuldu ve modele yerleştirildi.
Bölge bazlı vuruş sistemi (apple / head / arm / leg / body) Arrow.gd içinde aktif.

3. Erkek / kadın hedef seçimi
Opsiyonel özellik.

Plan:

Menüye hedef tipi seçimi eklenebilir.
TargetMan.tscn yerine hedef sahnesi dinamik yüklenebilir.
Örnek:
TargetMale.tscn
TargetFemale.tscn
GameManager içinde:

var selected_target_scene: String
tutulabilir.

4. ✅ ÇÖZÜLDÜ — Oyun hissi kalibrasyonu (mesafe)
Schussweite sistemi eklendi. 5 preset × 3 tur kombinasyonu `DISTANCE_PRESETS` sabitiyle yönetiliyor.
Oyuncu menüden mesafeyi seçiyor; her tur hedef otomatik konumlanıyor.
Mevcut varsayılan: Mittel → Tur 1: −9.0, Tur 2: −14.0, Tur 3: −20.0

Hâlâ açık:
- Ok hızı (`shoot_power = 18.0`) ve gravity scale kalibrasyonu sürebilir.
- Elma boyutu slider ile ayarlanabiliyor ama tur başına otomatik küçülme de var (×0.72, ×0.50).

5. Vuruş geri bildirimi
İleride eklenebilir:

Elma vurulunca ses/efekt
Gövde vurulunca kırmızı flash
Kafa vurulunca yasak uyarısı
Can barı animasyonu
Ok saplanma efekti

6. VR kontrol tamamlama
PC test modu çalışıyor. Gerçek VR tarafı için ileride:

Sağ controller trigger ile ok atma
Sol elde yay pozisyonu
Controller ray/orientation doğrulaması
OpenXR input map temizliği
VR kamera yüksekliği kalibrasyonu
kontrol edilmeli.

.e.vam Edecek Kişi İçin Kısa Özet
Projenin merkezi artık Game_Manager.gd Autoload scriptidir. Menü slider değerleri buraya yazılır, oyun sahnesi açılınca setup_game() bu değerleri kullanır.

Çarpışma sistemi Arrow.gd üzerinden çalışır. Ok body_entered ile hangi hitbox’a değdiğini algılar ve GameManager.handle_hit() çağırır.

En önemli debug çıktıları:

Arrow ready. layer=4 mask=9
Arrow collided with: BodyHitbox
HIT DETECTED: body
Bunlar görünüyorsa temel sistem çalışıyor demektir. Bundan sonraki ana iş koddan çok kalibrasyondur: hitbox boyutları, ok collision shape’i, hedef mesafesi ve ok fiziği.
-----------------------------------------------------------------------------------
09.06.2026
## Son Güncellemeler
### Pause Menü
* ESC menüsü düzeltildi.
* Resume, Restart ve Main Menu butonları çalışır hale getirildi.
* Mouse görünürlüğü ve UI etkileşimi düzeltildi.

### Ok Sistemi
* Ground collision düzeltildi.
* Okun zeminin içinden geçmesi sorunu giderildi.
* RayCast yönü yeniden ayarlandı.
* ArrowMesh ve CollisionShape hizalandı.
* Ok saplanma sistemi iyileştirildi.

### Hedef Vuruşları
* Ok artık Body, Head ve Apple hitbox'larına saplanıyor.
* Çarpışma sonrası ok kaybolmuyor.
* Hedef üzerinde görünür şekilde kalıyor.

### Sonuç Ekranı
* Kafa ve elma vuruşlarında sonuç ekranı gecikmeli gösteriliyor.
* Oyuncu okun nereye saplandığını gördükten sonra kazanma/kaybetme ekranı açılıyor.

!!!Tespit Edilen Hata:
	bazen ok atarken bir kez mause a tıklanmasına rağmen ok sayısı birden fazla azalıyor hata tekrar kontrol edilip düzeltilmeli

-----------------------------------------------------------------------------------
## Update 17.06.2026

### Pause Menüsü Yeniden Tasarımı
Pause menüsü sıfırdan görsel olarak yeniden tasarlandı. Tüm stil kodu `PlayerTest.gd` içinde `_ready()` sırasında runtime'da uygulanır.

**Arka plan:**
- Tam ekranı kaplayan yarı saydam siyah katman: `Color(0.0, 0.0, 0.0, 0.55)`
- Menü elemanlarının üzerine oturduğu koyu kart (Panel): `Color(0.07, 0.08, 0.10, 0.96)`
- Kartın üst kenarında turuncu vurgu bordürü (3 px) + köşe yarıçapı 10 px + gölge (shadow_size = 20)

**Başlık:**
- "PAUSE" yazısı, altın sarısı `Color(1.0, 0.85, 0.35)`, font 20 pt, kart içinde ortalı

**Butonlar (260 × 46 px, font 15 pt):**

| Buton       | Normal Renk              | Hover Rengi              |
|-------------|--------------------------|--------------------------|
| Weiter      | `Color(0.62, 0.28, 0.04)` | `Color(0.82, 0.40, 0.06)` |
| Neustarten  | `Color(0.15, 0.17, 0.20)` | `Color(0.24, 0.27, 0.32)` |
| Hauptmenü   | `Color(0.15, 0.17, 0.20)` | `Color(0.30, 0.12, 0.12)` |

**Davranış:**
- ESC → `_toggle_pause_menu()` → `pause_open` flag ile kontrol
- Weiter: mouse yakalanır, menü kapanır, oyun devam eder
- Neustarten: sahne yeniden yüklenir (`reload_current_scene`)
- Hauptmenü: `MainMenu.tscn`'e geçilir, mouse serbest bırakılır

---

### Schussweite Seçeneği — "Can Sayısı" Sisteminin Kaldırılması
Önceki versiyonda Optionen panelinde `ManHealthSlider` "Tod nach Körpertreffern" (kaç gövde vuruşunda ölür) ayarını kontrol ediyordu.

Bu sistem **kaldırıldı** ve yerine **Schussweite (atış mesafesi)** seçeneği getirildi:

- Slider artık `distance_preset` değişkenini (0–4) kontrol eder.
- Can sistemi sabit `100 HP` üzerinden çalışır; gövde vuruşu random 25–30 HP, kol/bacak 15–20 HP düşürür.
- Mesafe değerleri her tur için `DISTANCE_PRESETS` sabitinden okunur (bkz. Mesafe Sistemi tablosu).

Slider etiketleri `DISTANCE_NAMES` dizisinden alınır:
```gdscript
const DISTANCE_NAMES: Array = ["Sehr kurz", "Kurz", "Mittel", "Lang", "Sehr lang"]
```
-----------------------------------------------------------------------------------
## Update 21.06.2026

Bu güncelleme ile oyunun mekanikleri stabilize edilmiş, ses sistemi entegre edilmiş ve kritik vuruş algılama sorunları giderilmiştir.

### Hata Gidermeler ve Stabilizasyon
* **Atış Mekaniği:** Ok sayısının hatalı veya mükerrer azalmasına (çift azalma) neden olan tetikleme sorunu giderildi; atış döngüsü artık çok daha kararlı.
* **Hitbox Güvenilirliği:** Elma (`AppleHitbox`) için vuruş toleransları ve `Layer/Mask` atamaları yeniden düzenlenerek "ok geçmesi" sorunu çözüldü.
* **Vuruş Bölgesi Hassasiyeti:** Mankenin bel bölgesindeki vuruş boşluğu, hitbox sınırlarının optimize edilmesi ve vuruş bölgelerinin yeniden yapılandırılmasıyla giderildi; artık her temas tam geri bildirim veriyor.
* **Arayüz (Crosshair) Stabilizasyonu:** Kamera rotasyon birikimi (drift) kaynaklı kaymalar giderildi; Z ekseni kilitlenerek nişan alma hassasiyeti kusursuzlaştırıldı.

### Ses ve İşitsel Deneyim
* **Konumsal Ses Sistemi:** Ok fırlatma, elma vuruşu, gövde isabet ve kafa vuruşu için `AudioStreamPlayer3D` entegrasyonu tamamlandı. Artık her isabet, 3D uzaydaki gerçek konumundan duyulabiliyor.

### Geliştirmeler ve Yeni Yapılar
* **Çevre Etkileşimi:** Okların ağaç, kaya ve zemin gibi çevre objelerine saplanabilmesi için `Collision Layer/Mask` sistemi kuruldu; doğa objeleri artık fiziksel olarak "saplanılabilir" hale getirildi.
* **Kod Mimarisi:** `Game_Manager.gd` ve `Arrow.gd` üzerindeki vuruş mantığı temizlendi; grup ve isim tabanlı hibrit kontrol sistemiyle daha yönetilebilir bir yapıya geçildi.
* **Yeni Hedef Sahnesi:** Projeye `TargetArchery.tscn` dahil edilerek hedef tahtası sistemi genişletildi.
* **Skor / Highscore Sistemi:** Oturum bazlı skorun ötesine geçilerek, `FileAccess` (JSON) ile verilerin kalıcı olarak kaydedildiği bir Highscore sistemi eklendi.

---

### ⚠️ Devam Eden Geliştirme Notları
* **TargetArchery.tscn Fizik:** Yeni eklenen hedef sahnemiz görsel olarak yerinde, ancak fiziksel algılama (çarpışma) üzerinde ince ayarlar devam ediyor.
	* *Çözüm Notu:* `StaticBody3D` düğümünün `CollisionShape3D` bileşeninin `Disabled` olmadığından ve `Layer 4` ile eşleştiğinden emin olunmalıdır.
---

### Ana Menü Arka Planı
- `assets/main_menu_background.png` dosyası eklendi ve ana menüye tam ekran arka plan olarak uygulandı.
- `TextureRect` ile `STRETCH_KEEP_ASPECT_COVERED` modu kullanıldı: resim en-boy oranı korunarak ekranı tamamen kaplar, kenarlar kırpılmaz.
- `expand_mode = EXPAND_IGNORE_SIZE` ayarıyla boyut kısıtlaması devre dışı bırakıldı.
- Root Control node'u `get_viewport().get_visible_rect().size` ile viewport boyutuna sabitlendi; bu sayede editördeki anchor sorunları runtime'da düzelir.
- Arka plan ColorRect (koyu fallback rengi) hâlâ kodda bırakıldı — resim yüklenemezse devreye girer.

### Ana Menü Yazı ve Buton Değişiklikleri
- Başlık `"HEADSHOT FORBIDDEN"` rengi beyaza alındı ve koyu gölge (`shadow_offset 2px`) eklendi — arka plan resmi üzerinde her koşulda okunur.
- Tagline `"Treffe den Apfel — nicht den Kopf"` de beyaz + gölgeyle görünür hale getirildi.
- `"Spiel Starten"` butonu `"Starten"` olarak yeniden adlandırıldı.
- Starten butonu rengi turuncudan **koyu yeşile** (`Color(0.15, 0.38, 0.18)`) çevrildi — doğa/çimen temasıyla uyumlu.
- Hover rengi: `Color(0.22, 0.52, 0.25)`.

### Ana Menü Seçenek Slider Sınırı
- Ok sayısı slider'ının maksimum değeri **7**'ye çıkarıldı (`arrow_count_slider.max_value = 7`).
- Minimum: 3, varsayılan: 5, adım: 1.

---

### Tur (Round) Sistemi
Oyun 3 turdan oluşur. Her tur `current_round` ile takip edilir.

```
max_rounds = 3
```

Her turda iki şey değişir:

| Tur | Elma Ölçeği (çarpan) | Ok Sayısı Değişimi |
|-----|----------------------|--------------------|
| 1   | ×1.00 (tam)          | Seçilen miktar      |
| 2   | ×0.72 (küçük)        | −1 ok               |
| 3   | ×0.50 (çok küçük)    | −2 ok               |

Sabitleri (`Game_Manager.gd`):
```gdscript
const ARROWS_LOSS_PER_ROUND: int = 1
const APPLE_SCALE_PER_ROUND: Array = [1.0, 0.72, 0.50]
```

Tur tamamlandığında (elma vuruldu) `_show_round_complete_screen()` açılır; "Weiter →" butonuyla bir sonraki tura geçilir.  
3. tur tamamlanırsa `_show_final_win_screen()` açılır ve final skoru gösterilir.

---

### Mesafe (Schussweite) Sistemi
Menüden seçilen "Schussweite" ayarı `distance_preset` değişkenine (0–4) kaydedilir.  
Her preset için 3 tura ait mesafe değerleri aşağıdaki tabloda yer almaktadır (Z ekseni, negatif = uzak):

| Preset       | Tur 1  | Tur 2  | Tur 3  |
|--------------|--------|--------|--------|
| Sehr kurz    | −4.0   | −6.0   | −8.0   |
| Kurz         | −6.0   | −9.0   | −13.0  |
| Mittel       | −9.0   | −14.0  | −20.0  |
| Lang         | −13.0  | −20.0  | −28.0  |
| Sehr lang    | −18.0  | −27.0  | −38.0  |

Her tur başında `_apply_round_settings()` hem elma ölçeğini hem TargetMan Z pozisyonunu günceller.

---

### Skor / Puanlama Sistemi
Skor turlar arası **birikimli** olarak `total_score` içinde tutulur.  
Oyun yeniden başlarsa (`_restart_game`) sıfırlanır; tur geçişinde korunur.

#### Pozitif Puan — Elma Vuruşu
```
APPLE_SCORE_BASE = 1000
bonus = APPLE_SCORE_BASE × current_round
```
| Tur | Elma Puanı |
|-----|------------|
| 1   | +1.000     |
| 2   | +2.000     |
| 3   | +3.000     |

#### Negatif Puan — Hasar Cezaları
Her gövde veya kol/bacak vuruşu skoru düşürür. Skor sıfırın altına inebilir (eksi puan).

```
penalty = int(hasar_miktarı × ceza_çarpanı)
total_score = total_score − penalty
```

| Vuruş Bölgesi | Hasar Aralığı    | Ceza Çarpanı | Tahmini Ceza   |
|---------------|------------------|--------------|----------------|
| Gövde (Body)  | 25.0 – 30.0 HP   | ×4.0         | −100 – −120 pkt |
| Kol/Bacak     | 15.0 – 20.0 HP   | ×2.0         | −30 – −40 pkt   |

#### Can Barı Renk Kodlaması (HUD)
| Can Oranı   | Renk        |
|-------------|-------------|
| > %50       | Yeşil       |
| %25 – %50   | Sarı        |
| < %25       | Kırmızı     |

#### Oyun Sonu Koşulları
| Durum                              | Sonuç       | Mesaj               |
|------------------------------------|-------------|---------------------|
| Elma vuruldu (3. tur)              | Kazandın    | Final skor gösterilir |
| Elma vuruldu (1. veya 2. tur)      | Tur geçişi  | "Weiter →" butonu   |
| Kafa vuruldu                       | Kaybettin   | "Kopfschuss verboten!" |
| Adam canı sıfırlandı               | Kaybettin   | "Der Mann ist tot!" |
| Tüm oklar bitti, elma vurulmadı    | Kaybettin   | "Keine Pfeile mehr!" |

#### Skor Formatlama
Skor binlik noktalı Almanca formatta gösterilir. Negatif değerler `−` işaretiyle başlar.  
Örnek: `1.250`, `-100`, `3.000`

---

### Hitbox Sistemi — Spesifikleştirilmiş Vuruş Bölgeleri
`Arrow.gd` içindeki `_on_body_entered` fonksiyonu beş ayrı vuruş bölgesini tanır. Algılama hem `body.name` hem de `body.is_in_group()` ile çift katmanlı kontrol edilir:

| Vuruş Tipi | Tanınan Node Adları                          | Grup Adı      | Etki                        |
|------------|----------------------------------------------|---------------|-----------------------------|
| `apple`    | `AppleHitbox`                                | `hitbox_apple`| Tur kazanıldı               |
| `head`     | `HeadHitbox`                                 | `hitbox_head` | Anlık ölüm — oyun bitti     |
| `arm`      | `LeftArmHitbox`, `RightArmHitbox`, `ArmHitbox` | `hitbox_arm`  | 15–20 HP hasar, ×2 ceza     |
| `leg`      | `LeftLegHitbox`, `RightLegHitbox`, `LegHitbox` | `hitbox_leg`  | 15–20 HP hasar, ×2 ceza     |
| `body`     | `BodyHitbox`                                 | `hitbox_body` | 25–30 HP hasar, ×4 ceza     |

**Önemli:** Kollar ve bacaklar gövdeden ayrı değerlendirilir — daha düşük hasar ve daha düşük skor cezası alır. Bu sayede oyuncu "adam nereye vurursa eşit ceza" yerine gerçekçi bölge bazlı bir sistem deneyimler.

**Ok saplanma:** Her vuruşta `_stick_to_target(body)` çağrılır — ok hedefe fiziksel olarak yapışır (linear/angular velocity sıfırlanır, parent body'ye reparent edilir).

**Gecikme:** Kafa ve elma vuruşlarında oyuncunun oku görebilmesi için 0.8 saniyelik `await` uygulanır, sonra `handle_hit()` çağrılır.

Hitbox'lar `TargetMan.tscn` içinde `StaticBody3D` olarak tanımlanmıştır. Ok üzerindeki `RigidBody3D.body_entered` sinyali bu static body'leri algılar.

---

### Çevre Dekorasyonu — Kenney Nature Kit
`assets/kenney_nature-kit/` klasöründen GLB modelleri `EnvironmentSpawner.gd` ile sahneye dinamik olarak yerleştirilir.

Toplam ~230 obje; ok koridoru (`|x| < 3.5`, `-42 < z < 2`) boş bırakılır.

| Grup          | Adet | Ölçek Aralığı |
|---------------|------|---------------|
| Arka çam      | 42   | 3.5 – 6.5     |
| Sol ağaçlar   | 28   | 3.5 – 6.5     |
| Sağ ağaçlar   | 28   | 3.5 – 6.5     |
| Hedef arkası  | 20   | 3.5 – 5.5     |
| Kayalar       | 42   | 2.0 – 4.5     |
| Çalılar       | 40   | 2.0 – 3.8     |
| Kütükler      | 20   | 2.0 – 3.8     |
| Mantarlar     | 24   | 1.8 – 3.0     |
| Çiçekler      | 20   | 1.8 – 3.0     |

`EnvironmentSpawner` node'u `Main.tscn` içinde `Node3D` altında bulunur ve `script = EnvironmentSpawner.gd` olarak atanmıştır.

---

### Çim Dokusu
- Kullanılan dosya: `assets/grass_texture1.jpg`
- `StandardMaterial3D` ile `Ground/MeshInstance3D`'e uygulanmıştır.
- UV karo ayarı: `uv1_scale = Vector3(4500, 4500, 1)` — küçük ve sık çim görünümü için.
- Import ayarı: `mipmaps/generate = true`

---

### Ok İkonu (HUD)
- Dosya: `assets/arrowIcon.png`
- HUD'da sol üst panelde, can barının altında `HBoxContainer` içinde sıralı ikon olarak gösterilir.
- Aktif ok: tam opasite `Color(1, 1, 1, 1.0)`
- Kullanılmış ok: soluk `Color(0.3, 0.3, 0.32, 0.40)`
- Boyut: `22×22 px`, `STRETCH_KEEP_ASPECT_CENTERED`, mipmap aktif

---

### Bilinen Sorunlar (Güncel)

- **Tagline kırpılması:** Tagline metni küçük ekranlarda sağdan kesilebilir — offset genişliği `±320` yapıldı, farklı çözünürlüklerde izlenmeli.
- **Gökyüzü texture sorunu:** `assets/skybox.png` dosyası PanoramaSkyMaterial olarak uygulandığında ortam ışığını bozduğu (zemin ve modeller üzerinde hatalı renk tonlaması oluşturduğu) için devre dışı bırakıldı. Şu an varsayılan `ProceduralSkyMaterial` kullanılıyor, custom ambient light ayarlarıyla tekrar denenebilir.
- **TargetArchery.tscn Fizik Algılaması:** Yeni eklenen hedef tahtası sahnesi görsel olarak yerinde ancak fizik motoru tarafından "çarpışılabilir" olarak tam algılanamıyor. `StaticBody3D` ve `CollisionShape3D` mask/layer ayarlarının incelenmesi gerekiyor.

---

### Tavsiyeler ve Geliştirme Fikirleri

- **Yay Hareket Mekaniği (Sway/Bobbing):** Mouse hareketlerine veya karakterin nefes almasına bağlı olarak yayın ekranda sağa, sola, aşağı ve yukarı doğru hafifçe hareket etmesini (sway) sağlayacak bir mekanik eklenebilir. Bu detay, nişan alma hissiyatını çok daha doğal ve gerçekçi kılacaktır.
- **Ara Eğlence Roundları:** Tur geçişlerinde (örneğin 1→2 arası) "bonus round" niyetine şişe vurma veya hareketli ok hedef tahtasına atış gibi mini bölümler eklenebilir. Bu roundlar normal can/ölüm sistemi dışında tutulup yalnızca ekstra puan kazandırabilir.
- **Çimen Texture Seçeneği:** Farklı çimen görünümleri için iki adet beğenilen texture `assets/` klasöründe hazır bulunuyor (`grass_texture1.jpg` ve `grass_texture.jpg`). İleride menüye "Boden" seçeneği eklenerek zemin dokusu runtime'da değiştirilebilir hale getirilebilir.
- **VR Entegrasyonunu Tamamlama:** Oyun şu an PC test modunda kusursuz çalışıyor. Gerçek VR deneyimi için OpenXR entegrasyonu tamamlanmalı: sağ controller trigger ile ok atma, sol elde yay tutma pozisyonu, controller orientation'dan ok yönü hesaplama, VR kamera yüksekliği kalibrasyonu ve OpenXR input map temizliği yapılmalı.
