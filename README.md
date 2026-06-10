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

Spiel Starten artık ayrı bir “Los Geht’s” butonuna ihtiyaç duymaz; seçili ayarlarla direkt Main.tscn sahnesine geçer.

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
Spiel Starten direkt seçili ayarlarla oyuna geçiyor.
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

2. Adam modeli ile hitbox/görüntü eşleşmiyor
Şu an hitbox’lar çalışıyor ama görsel model ile collision hacimleri birebir oturmuyor olabilir.

Yapılacaklar:

HeadHitbox küçültülecek ve gerçek kafa hizasına alınacak.
BodyHitbox gerçek gövdeyi daha iyi kapsayacak.
Adamın boyu/görsel ölçeği artırılacak.
Elma konumu kafaya göre yeniden kalibre edilecek.
+Ok collision shape’i küçültülerek haksız kafa vuruşları azaltılacak.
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

4. Oyun hissi kalibrasyonu
Ayarlanacak değerler:

Ok hızı
Ok gravity scale
Hedef mesafesi
Elma boyutu
Kafa hitbox boyutu
Gövde hitbox boyutu
Önerilen başlangıç:

shoot_power = 18.0
arrow gravity_scale = 1.6
TargetMan z = -3.2 veya -4.0
5. Vuruş geri bildirimi
İleride eklenebilir:

Elma vurulunca ses/efekt
Gövde vurulunca kırmızı flash
Kafa vurulunca yasak uyarısı
Can barı animasyonu
Ok saplanma efekti
Kazanma/kaybetme paneline daha iyi görsel tasarım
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
