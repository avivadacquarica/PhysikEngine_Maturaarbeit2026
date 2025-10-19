extends Sprite2D

#erstellt veränderbar Variablen
@export var geschwindigkeit : float
@export var beschleunigung : float
@export var Input_winkel : float
@export var radius : float
@export var masse : float
@export var gravitation : bool #um Gravitation an/ab zu schalten

var winkel : float #berechneter Winkel aus Input_winkel

const time_speed := 1.0 #Faktor um wie viel delta verschnellert wird
const gravitaionskonstante := 9.81 #physikalische Gravitaionskonstante

var g : float #entscheidet ob Gravitation berücksichtigt wirt
var time = 0.0 

var my_node #damit die Impulserkennung sich nicht selbst erkennt und für debugging

var vx0 #horizontale und vertikale Komponente der Geschwindigkeit
var vy0

var vx #horizontale und vertikale Geschwindigkeiten beim Stoss
var vy 

var winkel_differenz #wikel zwischen der Stosslinie und der x-Achse

var impuls_möglich = true #damit nicht mehr als ein Impuls gleichzeitig entsteht
var impuls_timer
var waiting = 0.0

var old_v #um die alten Werte zu speichern, für den Stoss 
var old_a

func _ready() -> void:
	winkel = deg_to_rad(360 - Input_winkel) #eigentlicher Winkel berechnen 
	if gravitation == true: #Gravitation an und abschalten
		g = gravitaionskonstante
	else:
		g = 0
	my_node = get_node(get_path()) 
	impuls_timer = Timer.new()
	add_child(impuls_timer)
	impuls_timer.timeout.connect(_on_timer_timeout) #mit der Funktion verbinden
	old_v = geschwindigkeit
	old_a = winkel

func bewegung():
	vx0 = geschwindigkeit * cos(winkel) #Berechnung der Richtung für x Achse -> Dreieck
	vy0 = geschwindigkeit * sin(winkel) #Berechnung der Richtung für y Achse -> Dreieck
	position.x += (vx0) + (0.5 * beschleunigung * pow(time, 2)) #Berechnung Geschwindigkeit an bestimmtem Zeitpunkt
	position.y += (vy0) + (0.5 * g * pow(time, 2)) #Zusätzlich Beschleunigung durch Gravitation

func impuls_erkennung():
	var massepunkte = get_tree().get_nodes_in_group("massepunkt") #alle Massepunkte erkennen
	for massepunkt in massepunkte:
		if massepunkt != my_node: #sich selbst ausschliessen
			var distanz = abs(position - massepunkt.position)
			var abstand = sqrt(pow(distanz.x, 2) + pow(distanz.y, 2)) #macht aus vektor einen betrag
			var radien = abs(radius + massepunkt.radius)
			var differenz = abs(abstand - radien) #annäherung
			if abstand == radien or differenz < 2 or abstand < radien: #ob sie sich berühren oder in der nähe sind
				if impuls_möglich == true: #funktioniert nur, wenn der timer schon abgelaufen ist
					impuls(massepunkt) #aufrufen der impuls-funktion
					impuls_möglich = false
					impuls_timer.start(waiting)
				if massepunkt.impuls_möglich == true:
					massepunkt.impuls(self)
					massepunkt.impuls_möglich = false
					massepunkt.impuls_timer.start(waiting)
			old_v = geschwindigkeit #nach beiden Berechnungen, kann man auch hier die neuen Werte setzten
			old_a = winkel

func skalarprodukt(objekt):
	var punkt : Vector2
	var a : Vector2 
	var b : Vector2
	var old_x = old_v * cos(old_a)
	var old_y = old_v * sin(old_a)
	punkt.x = position.x + old_x + (0.5 * beschleunigung * pow(time, 2))
	punkt.y = position.y + old_y + (0.5 * g * pow(time, 2))
	a.x = punkt.x - position.x
	a.y = punkt.y - position.y
	b.x = objekt.position.x - position.x
	b.y = objekt.position.y - position.y
	var oben = (a.x * b.x) + (a.y * b.y) #die eigentliche skalarmultiplikation beginnt hier
	var a_betrag = a.length() #geschwindigkeitsbetrag
	var b_betrag = b.length()
	var unten = a_betrag * b_betrag
	var bruch = oben/unten
	var impuls_winkel = acos(bruch) 
	
	vx = cos(impuls_winkel) * a_betrag #berechnung der horizontalen und vertikalen Geschwindigkeit 
	vy = sin(impuls_winkel) * a_betrag
	
	if b.x < 0: #Vorzeichen anpassen, da dies vorhin weggefallen ist
		vx *= -1
	if b.y > 0:
		vy *= -1
	if is_nan(vx): #falls es einen Error gibt, z.B division mit 0, dass es trotzdem einen Wert zurückgibt
		vx = 0
	if is_nan(vy):
		vy = 0
	
	var bruch_2 = b.x/b_betrag #skalarmultiplikation der Stosslinie und der x-Achse
	winkel_differenz = acos(bruch_2)

func impuls(objekt):
	skalarprodukt(objekt)
	objekt.skalarprodukt(self)
	
	var e = 0.6 #elastizität des Stosses
	var oben = (masse * vx + objekt.masse * objekt.vx) - (objekt.masse * e *(vx - objekt.vx))
	var unten = (masse + objekt.masse)
	var vx_neu = oben/unten
	
	var v_neu = Vector2(vx_neu, vy) #neuer Geschwindigkeitsvektor
	geschwindigkeit = v_neu.length()
	
	var neuer_winkel = 0.0
	
	if position.y == objekt.position.y: #falls ein zentraler stoss statdfindet
		neuer_winkel = PI + winkel
		var oben_zentral = (masse * old_v) + objekt.masse * (2 * objekt.old_v - old_v)
		var unten_zentral = masse + objekt.masse
		geschwindigkeit = abs(oben_zentral / unten_zentral)
	elif position.x == objekt.position.x:
		neuer_winkel = PI + winkel
		var oben_zentral = (masse * old_v) + objekt.masse * (2 * objekt.old_v - old_v)
		var unten_zentral = masse + objekt.masse
		geschwindigkeit = abs(oben_zentral / unten_zentral)
	else:
		neuer_winkel =  atan((vy/vx_neu)) #berechnung des Impulswinkels
		if rad_to_deg(winkel_differenz) > 90: #anpassung falls es ein stumpfer Winkel ist
			winkel_differenz = PI - winkel_differenz
		if vx_neu > 0 and vy > 0: #für jede Möglichkeit den Winkel anpassen
			neuer_winkel += winkel_differenz
		if vx_neu < 0 and vy < 0:
			neuer_winkel += winkel_differenz + PI
		if vx_neu > 0 and vy < 0:
			neuer_winkel = 2*PI - (neuer_winkel - winkel_differenz)
		if vx_neu < 0 and vy > 0:
			neuer_winkel = PI - (neuer_winkel - winkel_differenz)
	
	winkel = neuer_winkel

func _physics_process(delta: float) -> void:
	time = delta * time_speed
	impuls_erkennung() #aufrufen beider funktionen
	bewegung()

func _on_timer_timeout() -> void:
	impuls_möglich = true
