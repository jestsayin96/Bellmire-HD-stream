class_name Bank
extends Node
## System 25 (sup-nov27-2340, WORK_PLAN GAME BUILD DIRECTIVE 2 Dec 2026):
## Per-viewer bank. Deposit and withdraw gold; banked gold sits in h["bank"],
## NOT in h["gold"], so drop_bag (S161) never touches it - death-safe by design.
## Between-stream interest accrues at INTEREST_RATE per real-time day, applied
## on first access after enough time has passed, capped at INTEREST_CAP per tick.

const MIN_AMOUNT := 1
const INTEREST_RATE := 0.01        # 1 % per real-time day
const INTEREST_CAP := 500          # ceiling on a single interest payout
const INTEREST_PERIOD := 86400.0   # one real-time day in seconds

var town: Node

func setup(t: Node) -> void:
	town = t
	print("BANK on: System 25 (per-viewer bank, death-safe)")

# ---------------------------------------------------------------- helpers

func _roster() -> Roster:
	return town.roster if town else null

func _hero(user_id: String) -> Dictionary:
	var r := _roster()
	if r == null:
		return {}
	return r.get_hero(user_id)

# ---------------------------------------------------------------- public API

## Current bank balance (interest applied first).
func balance(user_id: String) -> int:
	var h := _hero(user_id)
	if h.is_empty():
		return 0
	_tick_interest(h)
	return int(h.get("bank", 0))

## Deposit gold from purse into the bank. Returns the town's answer.
## An empty string means the hero was not found (caller should refuse).
func deposit(user_id: String, amount: int) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	_tick_interest(h)
	if amount < MIN_AMOUNT:
		return "Deposit at least %d gold." % MIN_AMOUNT
	var purse := int(h.get("gold", 0))
	if purse < amount:
		return "%s has %d gold in the purse - not enough to deposit %d." \
			% [h["name"], purse, amount]
	h["gold"] = purse - amount
	h["bank"] = int(h.get("bank", 0)) + amount
	h["bank_at"] = Time.get_unix_time_from_system()
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _line := LorePool.pick("bank_lines", "deposit",
			{"name": h["name"], "amount": amount},
			"%s deposits %d gold at the bank." % [h["name"], amount])
		town.chronicle_line(_line, "bank")
	return "%s deposits %d gold. Bank: %d, purse: %d." \
		% [h["name"], amount, int(h["bank"]), int(h["gold"])]

## Withdraw gold from the bank into the purse. Returns the town's answer.
func withdraw(user_id: String, amount: int) -> String:
	var h := _hero(user_id)
	if h.is_empty():
		return ""
	_tick_interest(h)
	if amount < MIN_AMOUNT:
		return "Withdraw at least %d gold." % MIN_AMOUNT
	var banked := int(h.get("bank", 0))
	if banked < amount:
		return "%s has %d gold in the bank - not enough to withdraw %d." \
			% [h["name"], banked, amount]
	h["bank"] = banked - amount
	h["gold"] = int(h.get("gold", 0)) + amount
	h["bank_at"] = Time.get_unix_time_from_system()
	var r := _roster()
	if r:
		r.changed.emit(user_id)
	# FX-40 wire: route through LorePool for variant Chronicle lines
	if town and town.has_method("chronicle_line"):
		var _line := LorePool.pick("bank_lines", "withdraw",
			{"name": h["name"], "amount": amount},
			"%s withdraws %d gold from the bank." % [h["name"], amount])
		town.chronicle_line(_line, "bank")
	return "%s withdraws %d gold. Bank: %d, purse: %d." \
		% [h["name"], amount, int(h["bank"]), int(h["gold"])]

# ---------------------------------------------------------------- interest

## Apply interest if at least one full day has passed since the last tick.
## Called on every deposit / withdraw / balance check.
func _tick_interest(h: Dictionary) -> void:
	var banked := int(h.get("bank", 0))
	if banked <= 0:
		return
	var now := Time.get_unix_time_from_system()
	var at := float(h.get("bank_at", 0.0))
	if at <= 0.0:
		# first access since the field existed - seed the clock, no payout
		h["bank_at"] = now
		return
	var elapsed := now - at
	if elapsed < INTEREST_PERIOD:
		return   # less than a day - no interest yet
	var days := elapsed / INTEREST_PERIOD
	var earned := mini(int(float(banked) * INTEREST_RATE * days), INTEREST_CAP)
	if earned > 0:
		h["bank"] = banked + earned
		# FX-40 wire: route through LorePool for variant Chronicle lines
		if town and town.has_method("chronicle_line"):
			var _hname := String(h.get("name", "a depositor"))
			var _line := LorePool.pick("bank_lines", "interest",
				{"name": _hname, "amount": earned},
				"The bank pays %s %d gold in interest." % [_hname, earned])
			town.chronicle_line(_line, "bank")
	h["bank_at"] = now


## FX-27 prep: per-hero snapshot for the hub Bank panel. Returns the fields
## the hub paintBank() reads (currently just bank_balance; purse 'gold' is
## already on the hero dict directly). Non-destructive — no interest tick
## side effect because balance() already does one when called. Safe for
## headless snapshots.
func hero_snapshot(user_id: String) -> Dictionary:
	return {"bank_balance": balance(user_id)}
