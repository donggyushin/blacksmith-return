@tool
extends EditorPlugin

const Packer := preload("packer.gd")

var _packer: EditorImportPlugin


func _enter_tree() -> void:
	_packer = Packer.new()
	add_import_plugin(_packer)


func _exit_tree() -> void:
	remove_import_plugin(_packer)
	_packer = null
