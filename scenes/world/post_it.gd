class_name PostIt
extends SignBoard
## A note that Barnabé, of class 42, left where he learned something (GDD 1.2.1).
##
## Tree: PostIt (post_it.tscn), a SignBoard whose body is the note and who signs it

const SIGNED: String = "\nBarnabé, T. 42"

@export_multiline var words: String:
	set(value):
		words = value
		body = tr(words) + tr(SIGNED)
