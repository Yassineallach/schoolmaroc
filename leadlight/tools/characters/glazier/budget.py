"""The model is low in triangles by nature, so all of it goes into the game as it is."""
FOLDED = True
HIDDEN, LINED, KEEP, ORNAMENTS, ROOM = set(), "", {}, 1.0, {}
FACE = {"Eyes", "Brows", "Mouth"}  # these keep their expressions
