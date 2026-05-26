extends Node3D

# Dışarıdan zorluk ayarıyla değiştirebileceğimiz maksimum can
var max_health: float = 100.0
var current_health: float = 100.0

func _ready() -> void:
	# Oyun başlarken canı fullüyoruz (Zorluk ayarından gelen veri yoksa 100)
	current_health = max_health

# Adama ok çarptığında çağrılacak fonksiyon
func take_damage(amount: float, is_headshot: bool) -> void:
	if is_headshot:
		# Kafadan vuruş yasak/ölümcül! Direkt tüm canı uçuruyoruz
		current_health = 0
		print("Kopfschuss! Oyun Bitti.")
		if has_node("/root/GameManager"):
			get_node("/root/GameManager").game_over(false) # False = Kaybetti (Kafadan vurdu)
		return
	
	# Gövdeden vuruşta canı düşür
	current_health -= amount
	print("Treffer! Verbleibende Gesundheit (Kalan Can): ", current_health)
	
	if current_health <= 0:
		current_health = 0
		print("Der Mann ist tot! (Adam öldü).")
		if has_node("/root/GameManager"):
			get_node("/root/GameManager").game_over(false) # Canı bittiği için kaybetti
