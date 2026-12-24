# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name Bundle
extends RefCounted
## Several MeshKits, one per surface, that end up as one mesh.

var kits: Dictionary[String, MeshKit] = {}
var rng := RandomNumberGenerator.new()
## A coat of paint: tints per surface, and surfaces that become another one.
var paint: Dictionary = {}
var swap: Dictionary = {}


func on(surface: String, tint: Color = Color.WHITE, vary: float = 0.06) -> MeshKit:
	if paint.has(surface):
		tint *= Color(str(paint[surface]))
	surface = str(swap.get(surface, surface))
	if not kits.has(surface):
		kits[surface] = MeshKit.new()
	var k: MeshKit = kits[surface]
	var v: float = 1.0 + rng.randf_range(-vary, vary)
	k.tint = Color(tint.r * v, tint.g * v, tint.b * v)
	k.rnd = rng.randf()
	k.uv_shift = Vector2(rng.randf(), rng.randf()) * 7.0
	k.turn_uv = false
	k.moss = 0.0
	return k


func move(xf: Transform3D) -> void:
	for s: String in kits:
		kits[s].xf = xf


func place(surface: String, xf: Transform3D, tint: Color = Color.WHITE) -> MeshKit:
	var k: MeshKit = on(surface, tint)
	k.xf = xf
	return k


func commit() -> ArrayMesh:
	var m := ArrayMesh.new()
	for s: String in kits:
		kits[s].commit_to(m, Forge.material(s))
	return m


func instance() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = commit()
	return mi
