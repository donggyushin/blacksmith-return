class_name Passage
extends CanvasLayer
## 맵에서 맵으로 넘어가는 길. 맵 json 의 exits([{"at", "near", "to"}])에 다가가면 화면이 어두워지고 다음 맵이 열립니다.
## 싸우는 중에는 열리지 않습니다. 짐과 체력, 이미 본 안내는 다음 맵으로 들고 갑니다.

const DARK := 0.55
const UNMADE := "(밖의 길은 아직 만드는 중입니다)"      # exits 의 to 가 비어 있으면 어두워진 채 이 한 줄로 끝납니다

## 지난 맵에서 들고 온 것. 게임을 막 켰으면 비어 있습니다.
static var brought := {}

var world: Fight
var busy := false
var _black := ColorRect.new()


func _ready() -> void:
	layer = 6
	_black.color = Color.BLACK
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.set_anchors_preset(Control.PRESET_FULL_RECT)
	_black.modulate.a = 0.0
	add_child(_black)
	if not brought.is_empty():
		_black.modulate.a = 1.0
		create_tween().tween_property(_black, "modulate:a", 0.0, DARK * 1.6)


func step(exits: Array) -> void:
	if busy or world.fighting or not world.hero.alive():
		return
	for exit: Dictionary in exits:
		if Rules.span(world.hero.position - Vector2(exit.at[0], exit.at[1])) < exit.near:
			_go(exit.to)
			return


func _go(to: String) -> void:
	busy = true
	var tween := create_tween()
	tween.tween_property(_black, "modulate:a", 1.0, DARK)
	tween.tween_callback(carry.bind(to, world.hero.hp) if to != "" else _unmade)


func _unmade() -> void:
	var line := Label.new()
	line.text = UNMADE
	line.add_theme_font_size_override("font_size", 24)
	line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	line.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	line.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(line)


## 짐과 hp 만큼의 체력을 들고 바로 to 맵을 엽니다. 화면은 이미 어두워져 있어야 합니다.
func carry(to: String, hp: float) -> void:
	busy = true
	brought = {"map": to, "hp": hp, "cells": world.hero.bag.cells.duplicate(true), "quick": world.hero.bag.quick.duplicate(), "gold": world.hero.bag.gold, "owned": world.hero.owned.duplicate(), "done": world.coach.done}
	get_tree().reload_current_scene()


## 들고 온 짐을 주인공에게 돌려줍니다.
func unpack(hero: Hero) -> void:
	if brought.is_empty():
		return
	hero.hp = brought.hp
	hero.bag.cells.assign(brought.cells.duplicate(true))
	hero.bag.quick.assign(brought.quick)
	hero.bag.gold = brought.gold
	if not world.unarmed():      # 무기를 빼앗긴 맵에서는 들고 온 것도 없습니다
		hero.owned.assign(brought.owned)
	hero.bag.changed.emit()
	world.coach.done = brought.done
