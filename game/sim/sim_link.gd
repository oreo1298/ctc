# SPDX-FileCopyrightText: 2026 Siegefall contributors
# SPDX-License-Identifier: MIT
class_name SimLink
extends RefCounted
## A rope, chain or hinge between two parts, or between a part and the world.
##
## "hang"  the lower part swings about the upper anchor as if on a taut rope
## "rope"  the two anchors stay within a length of each other
## "hinge" the parts turn about a shared point; nothing to see or cut
## "axle"  a hinge that turns by itself, `spin` radians a second
##         (anticlockwise, like every angle in a castle file), for as long
##         as what carries it stands
##
## Ropes are cut by anything that flies through them and burn; chains take
## more persuading and do not burn.

const BURN_TICKS: int = 75

var id: int = -1
var type: String = "hang"
var chain: bool = false
var a: SimPart = null
var b: SimBody = null
## Anchors in each part's local px (world px when the part is null).
var local_a: Vector2 = Vector2.ZERO
var local_b: Vector2 = Vector2.ZERO
var length_px: float = 0.0
var toughness: float = 1.0
var burning: int = -1
var cut: bool = false
var spin: float = 0.0

var _joint: RID
var _anchor: StaticBody2D = null


func anchor_a() -> Vector2:
	return a.transform * local_a if a != null else local_a


func anchor_b() -> Vector2:
	return b.transform * local_b


func visible_line() -> bool:
	return type != "hinge" and type != "axle"


## Wind in the sails: keeps an axle turning at its own pace.
func turn(blowing: float = 1.0) -> void:
	b.sleeping = false
	b.angular_velocity = move_toward(b.angular_velocity, spin * blowing, 0.03)


func attach(sim: Node) -> void:
	var first: PhysicsBody2D = a
	if first == null:
		_anchor = StaticBody2D.new()
		_anchor.collision_layer = 0
		_anchor.collision_mask = 0
		_anchor.position = local_a
		sim.add_child(_anchor)
		first = _anchor
	_joint = PhysicsServer2D.joint_create()
	PhysicsServer2D.joint_disable_collisions_between_bodies(_joint, not visible_line())
	var pa: Vector2 = anchor_a()
	if type == "rope":
		RapierPhysicsServer2D.joint_make_rope(
			_joint, pa, anchor_b(), length_px, first.get_rid(), b.get_rid()
		)
	else:
		PhysicsServer2D.joint_make_pin(_joint, pa, first.get_rid(), b.get_rid())


func detach() -> void:
	cut = true
	if _joint.is_valid():
		PhysicsServer2D.free_rid(_joint)
		_joint = RID()
	if _anchor != null:
		_anchor.get_parent().remove_child(_anchor)
		_anchor.free()
		_anchor = null
	if b != null and not b.gone:
		b.sleeping = false
	if a != null and not a.gone:
		a.sleeping = false
