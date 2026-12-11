extends Node
## Gorevler: kademeli hedefler. Ilerleme GameState istatistiklerinden okunur,
## alinan kademe GameState.quest_state icinde kaydedilir.

const DEFS := [
	{"id": "earn", "title": "Zengin Ol", "metric": "total_earned", "targets": [1000.0, 10000.0, 100000.0, 1000000.0, 10000000.0, 100000000.0, 1000000000.0, 10000000000.0, 100000000000.0], "secs": 300.0, "min": 100.0},
	{"id": "buy", "title": "Yatırımcı", "metric": "purchases", "targets": [5.0, 15.0, 30.0, 60.0, 100.0, 160.0, 250.0, 400.0], "secs": 240.0, "min": 150.0},
	{"id": "customers", "title": "Müşteri Dostu", "metric": "customers", "targets": [10.0, 40.0, 100.0, 250.0, 600.0, 1200.0, 2500.0], "secs": 240.0, "min": 150.0},
	{"id": "level", "title": "Yükselen Girişimci", "metric": "level", "targets": [3.0, 5.0, 8.0, 12.0, 16.0, 20.0, 25.0, 30.0], "secs": 420.0, "min": 300.0},
	{"id": "taps", "title": "Elleri Çalıştır", "metric": "taps", "targets": [25.0, 100.0, 300.0, 800.0, 2000.0], "secs": 150.0, "min": 80.0},
]


func get_def(id: String) -> Dictionary:
	for d in DEFS:
		if d["id"] == id:
			return d
	return {}


func _metric(name: String) -> float:
	match name:
		"total_earned":
			return GameState.total_earned
		"level":
			return float(GameState.level)
		_:
			return float(GameState.stats.get(name, 0))


func tier_of(id: String) -> int:
	return int(GameState.quest_state.get(id, 0))


func target_of(d: Dictionary, tier: int) -> float:
	var t: Array = d["targets"]
	if tier < t.size():
		return float(t[tier])
	return float(t[t.size() - 1]) * pow(2.5, float(tier - t.size() + 1))


func get_view(id: String) -> Dictionary:
	var d := get_def(id)
	var tier := tier_of(id)
	var target := target_of(d, tier)
	var value := _metric(d["metric"])
	var reward := maxf(float(d["min"]) * float(tier + 1), GameState.income_per_second() * float(d["secs"]))
	var desc := ""
	match id:
		"earn":
			desc = "Toplam $%s kazan" % GameConfig.format_number(target)
		"buy":
			desc = "%d yükseltme satın al" % int(target)
		"customers":
			desc = "%d müşteriye hizmet ver" % int(target)
		"level":
			desc = "Seviye %d'e ulaş" % int(target)
		"taps":
			desc = "Markete %d kez dokun" % int(target)
	return {
		"title": d["title"], "desc": desc, "value": value, "target": target,
		"ratio": clampf(value / maxf(target, 1.0), 0.0, 1.0), "reward": reward,
		"claimable": value >= target, "money": d["metric"] == "total_earned",
	}


func claim(id: String) -> bool:
	var v := get_view(id)
	if not v["claimable"]:
		return false
	var reward: float = v["reward"]
	GameState.money += reward
	GameState.total_earned += reward
	GameState.quest_state[id] = tier_of(id) + 1
	GameState.notify.emit("Görev tamamlandı! +$%s" % GameConfig.format_number(reward), "star")
	GameState.save_game()
	GameState.stats_changed.emit()
	return true


func claimable_count() -> int:
	var n := 0
	for d in DEFS:
		if get_view(d["id"])["claimable"]:
			n += 1
	return n
