## The places an owned item can be.

class_name Placement
extends RefCounted

## Where an owned item currently lives.
enum Location {
	STORED = 0,
	ON_COURT = 1,
	LOOSE_IN_VENUE = 2,
	IN_KIT = 3,
	IN_FEEDER = 4,
}
