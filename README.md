# Update 21.06.2026

Bu güncelleme ile oyunun mekanikleri stabilize edildi, ses sistemi entegre edildi ve kritik vuruş algılama sorunları giderildi.

**Hata gidermeler ve stabilizasyon**

- Atış mekaniğinde ok sayısının hatalı veya mükerrer azalmasına neden olan tetikleme sorunu giderildi; atış döngüsü daha kararlı hale getirildi.
- Elma (`AppleHitbox`) için vuruş toleransları ve `Layer/Mask` atamaları yeniden düzenlendi; okun elmanın içinden geçmesi sorunu çözüldü.
- Mankenin bel bölgesindeki vuruş boşluğu, hitbox sınırlarının optimize edilmesi ve vuruş bölgelerinin yeniden yapılandırılmasıyla giderildi.
- Kamera rotasyon birikimi kaynaklı crosshair kaymaları giderildi; Z ekseni kilitlenerek nişan alma hassasiyeti iyileştirildi.

**Ses ve işitsel deneyim**

- Ok fırlatma, elma vuruşu, gövde isabeti ve kafa vuruşu için `AudioStreamPlayer3D` entegrasyonu tamamlandı.
- İsabet sesleri 3D uzaydaki gerçek konumlarından duyulacak şekilde konumsal ses sistemine bağlandı.

**Geliştirmeler ve yeni yapılar**

- Okların ağaç, kaya ve zemin gibi çevre objelerine saplanabilmesi için `Collision Layer/Mask` sistemi kuruldu.
- Doğa objeleri fiziksel olarak saplanılabilir hale getirildi.
- `Game_Manager.gd` ve `Arrow.gd` üzerindeki vuruş mantığı temizlendi.
- Grup ve isim tabanlı hibrit kontrol sistemiyle daha yönetilebilir bir çarpışma yapısına geçildi.
- Projeye hedef tahtası sistemi için `TargetArchery.tscn` dahil edildi.
- Skor sistemi oturum bazlı yapıdan kalıcı highscore yapısına genişletildi.
- `FileAccess` ve JSON kullanılarak highscore verilerinin kalıcı kaydı eklendi.

**Devam eden geliştirme notu**

- `TargetArchery.tscn` görsel olarak yerindeydi, ancak fiziksel algılama ve çarpışma ince ayarları devam ediyordu.
- Çözüm notu olarak `StaticBody3D` düğümünün `CollisionShape3D` bileşeninin disabled olmadığından ve `Layer 4` ile eşleştiğinden emin olunması gerektiği not edildi.

**Ana menü arka planı**

- `assets/main_menu_background.png` dosyası eklendi ve ana menüye tam ekran arka plan olarak uygulandı.
- `TextureRect` üzerinde `STRETCH_KEEP_ASPECT_COVERED` modu kullanıldı.
- `expand_mode = EXPAND_IGNORE_SIZE` ayarıyla boyut kısıtlaması devre dışı bırakıldı.
- Root `Control` node'u `get_viewport().get_visible_rect().size` ile viewport boyutuna sabitlendi.
- Arka plan resmi yüklenemezse devreye girmesi için koyu fallback `ColorRect` bırakıldı.

**Ana menü yazı ve buton değişiklikleri**

- `"HEADSHOT FORBIDDEN"` başlığı beyaza alındı ve koyu gölge eklendi.
- `"Treffe den Apfel - nicht den Kopf"` tagline metni beyaz ve gölgeli hale getirildi.
- `"Spiel Starten"` butonu `"Starten"` olarak yeniden adlandırıldı.
- Starten butonu turuncudan koyu yeşile çevrildi; hover rengi doğa temasıyla uyumlu hale getirildi.

**Ana menü seçenekleri**

- Ok sayısı slider'ının maksimum değeri 7'ye çıkarıldı.
- Ok sayısı slider'ı için minimum 3, varsayılan 5 ve adım 1 olarak korundu.

**Tur sistemi**

- Oyun 3 turluk yapıya alındı.
- Her tur `current_round` ile takip edilmeye başlandı.
- Her turda elma ölçeği küçülecek şekilde `APPLE_SCALE_PER_ROUND = [1.0, 0.72, 0.50]` sistemi eklendi.
- Her turda ok sayısının azalması için `ARROWS_LOSS_PER_ROUND = 1` sistemi eklendi.
- Elma vurulduğunda tur tamamlanma ekranı açıldı.
- 3. tur tamamlandığında final kazanma ekranı ve final skor gösterimi eklendi.

**Mesafe sistemi**

- Menüden seçilen `Schussweite` ayarı `distance_preset` değişkenine bağlandı.
- Her mesafe preset'i için 3 tura ait Z ekseni mesafeleri `DISTANCE_PRESETS` içinde tutulmaya başlandı.
- Her tur başında `_apply_round_settings()` hem elma ölçeğini hem `TargetMan` Z pozisyonunu günceller hale getirildi.

**Skor ve puanlama sistemi**

- Skor turlar arasında birikimli olarak `total_score` içinde tutulmaya başlandı.
- Elma vuruşu pozitif puan sistemine bağlandı: `APPLE_SCORE_BASE * current_round`.
- Gövde, kol ve bacak vuruşları negatif puan cezasına bağlandı.
- Gövde vuruşu 25-30 HP hasar ve daha yüksek ceza, kol/bacak vuruşu 15-20 HP hasar ve daha düşük ceza verecek şekilde ayrıştırıldı.
- Can barı renk kodlaması eklendi: yüksek can yeşil, orta can sarı, düşük can kırmızı.
- Skor binlik noktalı formatta gösterilmeye başlandı.

**Oyun sonu koşulları**

- 3. turda elma vurulursa final kazanma ekranı gösteriliyor.
- 1. veya 2. turda elma vurulursa tur geçiş ekranı gösteriliyor.
- Kafa vuruşu kaybetme koşulu olarak korundu.
- Adamın canı sıfırlanırsa kaybetme koşulu eklendi.
- Tüm oklar biter ve elma vurulmazsa kaybetme koşulu eklendi.

**Hitbox sistemi**

- `Arrow.gd` içinde elma, kafa, gövde, kol ve bacak vuruş bölgeleri ayrı ayrı tanınır hale getirildi.
- Algılama hem `body.name` hem de `body.is_in_group()` ile çift katmanlı hale getirildi.
- Kollar ve bacaklar gövdeden ayrı değerlendirildi; daha düşük hasar ve daha düşük skor cezası aldı.
- Her vuruşta okun hedefe fiziksel olarak yapışması için `_stick_to_target(body)` akışı korundu.
- Kafa ve elma vuruşlarında oyuncunun oku görebilmesi için 0.8 saniyelik gecikmeli sonuç akışı kullanıldı.

**Çevre dekorasyonu**

- `assets/kenney_nature-kit/` klasöründeki GLB modelleri `EnvironmentSpawner.gd` ile sahneye dinamik olarak yerleştirildi.
- Ok koridoru boş bırakılarak ağaç, kaya, çalı, kütük, mantar ve çiçek grupları haritaya dağıtıldı.
- `EnvironmentSpawner` node'u `Main.tscn` içinde `Node3D` altına bağlandı.

**Görsel ve HUD varlıkları**

- `assets/grass_texture1.jpg` zemine çim dokusu olarak uygulandı.
- `assets/arrowIcon.png` HUD'da kalan ok sayısını göstermek için kullanıldı.
- Aktif ok ikonları tam opak, kullanılmış ok ikonları soluk gösterilecek şekilde ayarlandı.

# Update 28.06.2026

Bu güncelleme ile kalan yapılacaklar temizlendi; yay germe hissi, saplanma efektleri, dinamik puan hedefleri ve oyun sonu akışı tamamlandı.

**Mekanik kontrol ve temizlik**

- Ok sayısı çift azalma problemi tekrar kontrol edildi.
- Atış girdisinin `PlayerTest.gd` içinde fizik döngüsünde işlendiği ve ok azaltmanın tek noktadan yapıldığı doğrulandı.
- `project.godot` içindeki `shoot` input listesine sızmış `null` kayıt temizlendi.

**Yay germe SFX**

- Yay germe sesi eklendi.
- Ses dış asset gerektirmeden `AudioStreamGenerator` ile çalışma anında üretiliyor.
- Sol tık veya touchpad basılı tutuldukça gerilim sesi yükseliyor.
- Güç oranına göre sesin volume ve pitch değerleri artıyor.
- Pause menüsü açılırsa germe sesi, güç barı ve görsel ok çekme durumu temizleniyor.

**Saplanma VFX/SFX**

- `Arrow.gd` içine çevre çarpışma türü algılama eklendi.
- Ağaç ve kütükler `wood`, kaya ve taşlar `stone`, diğer yüzeyler `ground` olarak ayrıştırıldı.
- Ok ağaç, taş, zemin veya hedefe çarptığında çarpışma sesi çalıyor.
- Çarpılan yüzeye göre küçük 3D kırıntı efektleri üretiliyor.
- Dinamik hedef vuruşlarında daha parlak renkli parçacık efekti kullanılıyor.
- Godot loglarında görünen `!is_inside_tree()` uyarısı giderildi; yeni oluşturulan ses, efekt ve puan popup node'ları önce sahneye eklenip sonra `global_position` alıyor.

**Dinamik hedef sistemi**

- Dart/hedef tahtası `Main.tscn` içinden kaldırıldı.
- `ArcheryTarget.tscn` rafa kaldırılmış bağımsız sahne olarak bırakıldı.
- `DynamicTarget.gd` eklendi.
- `DynamicTargetSpawner.gd` eklendi.
- Haritaya çalışma anında puan veren hareketli/parlayan hedefler dağıtılıyor.
- Hedefler kendi collision shape, parlak küre mesh'i, skor halkası ve 3D puan etiketiyle koddan kuruluyor.
- Dinamik hedefler vurulduğunda skor ekleniyor, kısa puan popup'ı çıkıyor, hedef sahneden kaldırılıyor.
- Ek asset veya manuel Inspector ayarı gerekmiyor.

**Game Over ve skor akışı**

- Oklar tamamen bittiğinde oyun sonu ekranı toplam skoru gösteriyor.
- Oyun sonu ekranında `Yeniden Başla` ve `Ana Menü` seçenekleri hazırlandı.
- Oyundaki metinler Almancalaştırıldı.
- Tur tamamlama ve final kazanma ekranlarında skor metinleri sadeleştirildi.

**README temizliği**
- README eski teknik dokümantasyon formatından çıkarıldı.
- Dosya yalnızca `Update 21.06.2026` ve `Update 28.06.2026` başlıkları kalacak şekilde sadeleştirildi.

**Yapılması gereken:** VR entegrasyonu.
