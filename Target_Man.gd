extends Node3D

# Maximale Gesundheit, die über die Schwierigkeit von außen angepasst werden kann.
var max_health: float = 100.0
var current_health: float = 100.0

func _ready() -> void:
	# Beim Spielstart Gesundheit auffüllen; ohne Schwierigkeitswert bleibt sie bei 100.
	current_health = max_health

# Wird aufgerufen, wenn ein Pfeil den Mann trifft.
func take_damage(amount: float, is_headshot: bool) -> void:
	if is_headshot:
		# Kopfschüsse sind verboten und tödlich; die Gesundheit fällt sofort auf 0.
		current_health = 0
		print("Kopfschuss! Spiel vorbei.")
		if has_node("/root/GameManager"):
			get_node("/root/GameManager").game_over(false) # False = verloren durch Kopfschuss.
		return
	
	# Bei Körpertreffern Gesundheit reduzieren.
	current_health -= amount
	print("Treffer! Verbleibende Gesundheit: ", current_health)
	
	if current_health <= 0:
		current_health = 0
		print("Der Mann ist tot!")
		if has_node("/root/GameManager"):
			get_node("/root/GameManager").game_over(false) # Verloren, weil die Gesundheit leer ist.
