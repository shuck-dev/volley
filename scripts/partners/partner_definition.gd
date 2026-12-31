## A partner the player can recruit.

class_name PartnerDefinition
extends Resource

## Identifies the partner in saves.
@export var key: StringName

## The partner's name as the player reads it.
@export var display_name: String

## Total soul the player must earn before the partner is offered.
@export var unlock_threshold: int

## Soul paid to recruit the partner.
@export var unlock_cost: int

## The scene instanced as the partner's paddle, where null spawns none.
@export var paddle_scene: PackedScene
