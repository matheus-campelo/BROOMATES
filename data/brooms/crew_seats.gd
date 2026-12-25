class_name CrewSeats
extends Resource
## Who sits where on any broom and what each seat commands (GDD 3.2, CONTRACTS 4). One
## file for every model: an upgrade changes how the broom flies and what it carries,
## never who may play.

## The one seat of the free training (GDD 3.6), which does the pair's whole job.
@export var solo: Array[BroomSeatData] = []
@export var group_2: Array[BroomSeatData] = []
@export var group_3: Array[BroomSeatData] = []
@export var group_4: Array[BroomSeatData] = []
## The pair's seats in the other two flights: opposed diagonals and split cardinals.
@export var diagonal: Array[BroomSeatData] = []
@export var split: Array[BroomSeatData] = []
