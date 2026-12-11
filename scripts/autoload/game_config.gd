extends Node
## Oyun sabitleri ve veri tanimlari (raflar, isletmeler, calisanlar) + yardimci fonksiyonlar.

const SAVE_PATH := "user://idle_empire_save.json"
const SAVE_VERSION := 1
const AUTOSAVE_INTERVAL := 15.0
const START_MONEY := 40.0

const OFFLINE_MAX_SECONDS := 8.0 * 3600.0
const OFFLINE_EFFICIENCY := 0.5
const OFFLINE_MIN_SECONDS := 60.0

const COST_GROWTH := 1.16
const MILESTONE_EVERY := 10
const REGISTER_BONUS := 0.12   # kasa seviyesi basina +%12 gelir
const LEVEL_BONUS := 0.05      # oyuncu seviyesi basina +%5 gelir
const REGISTER_BASE_COST := 75.0
const REGISTER_COST_GROWTH := 1.85

# group: "shelf" (raf) veya "business" (isletme)
var GENERATORS: Array[Dictionary] = [
	{"id": "fruit", "group": "shelf", "name": "Meyve Reyonu", "short": "Meyve", "unlock_cost": 0.0, "upgrade_cost": 12.0, "income": 0.6, "req_level": 1, "color": Color(0.93, 0.36, 0.36)},
	{"id": "dairy", "group": "shelf", "name": "Süt Ürünleri", "short": "Süt", "unlock_cost": 120.0, "upgrade_cost": 90.0, "income": 3.5, "req_level": 1, "color": Color(0.55, 0.78, 0.96)},
	{"id": "bakery", "group": "shelf", "name": "Fırın Reyonu", "short": "Fırın", "unlock_cost": 1200.0, "upgrade_cost": 900.0, "income": 22.0, "req_level": 2, "color": Color(0.96, 0.65, 0.30)},
	{"id": "drinks", "group": "shelf", "name": "İçecek Reyonu", "short": "İçecek", "unlock_cost": 10000.0, "upgrade_cost": 7500.0, "income": 150.0, "req_level": 3, "color": Color(0.25, 0.78, 0.72)},
	{"id": "snacks", "group": "shelf", "name": "Atıştırmalık", "short": "Atıştır.", "unlock_cost": 85000.0, "upgrade_cost": 60000.0, "income": 1000.0, "req_level": 4, "color": Color(0.70, 0.50, 0.90)},
	{"id": "frozen", "group": "shelf", "name": "Donmuş Gıda", "short": "Dondurma", "unlock_cost": 700000.0, "upgrade_cost": 500000.0, "income": 7500.0, "req_level": 5, "color": Color(0.40, 0.70, 1.0)},
	{"id": "cafe", "group": "business", "name": "Market Kafe", "short": "Kafe", "unlock_cost": 5000000.0, "upgrade_cost": 3000000.0, "income": 45000.0, "req_level": 6, "color": Color(0.75, 0.50, 0.35)},
	{"id": "pharmacy", "group": "business", "name": "Eczane", "short": "Eczane", "unlock_cost": 60000000.0, "upgrade_cost": 40000000.0, "income": 600000.0, "req_level": 9, "color": Color(0.30, 0.78, 0.50)},
	{"id": "electronics", "group": "business", "name": "Elektronik Mağaza", "short": "Elektronik", "unlock_cost": 800000000.0, "upgrade_cost": 500000000.0, "income": 8000000.0, "req_level": 12, "color": Color(0.35, 0.45, 0.95)},
]

var WORKERS: Array[Dictionary] = [
	{"id": "cashier", "name": "Kasiyer", "base_cost": 150.0, "growth": 1.5, "bonus": 0.04, "max": 25},
	{"id": "stocker", "name": "Reyon Görevlisi", "base_cost": 1000.0, "growth": 1.55, "bonus": 0.06, "max": 20},
	{"id": "manager", "name": "Müdür", "base_cost": 30000.0, "growth": 2.0, "bonus": 0.20, "max": 10},
]


func get_generator(id: String) -> Dictionary:
	for g in GENERATORS:
		if g["id"] == id:
			return g
	return {}


func get_worker(id: String) -> Dictionary:
	for w in WORKERS:
		if w["id"] == id:
			return w
	return {}


## 1.23K, 4.50M ... seklinde buyuk sayi bicimi.
func format_number(n: float) -> String:
	if n < 0.0:
		return "-" + format_number(-n)
	if n < 1000.0:
		return str(int(n))
	var suffixes := ["K", "M", "B", "T", "Qa", "Qi", "Sx", "Sp", "Oc", "No"]
	var idx := -1
	var v := n
	while v >= 1000.0 and idx < suffixes.size() - 1:
		v /= 1000.0
		idx += 1
	return "%.2f%s" % [v, suffixes[idx]]


## Saniyelik gelir icin (kucuk degerlerde 1 ondalik).
func format_rate(n: float) -> String:
	if n < 100.0:
		return "%.1f" % n
	return format_number(n)


func format_duration(seconds: float) -> String:
	var s := int(seconds)
	var h := s / 3600
	var m := (s % 3600) / 60
	if h > 0:
		return "%d sa %d dk" % [h, m]
	if m > 0:
		return "%d dk" % m
	return "%d sn" % s
