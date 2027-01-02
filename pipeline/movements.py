"""Parts of a building that move when a visitor presses a button on the map, such as a bridge that opens.

A building file says how in `model.movements`. site/public/js/movements.js moves them on the map, in the same way as here.
"""

import numpy as np

STEP = 5  # degrees between two poses in a glTF animation, which goes straight from one to the next


def onto(mesh, movement, name, feature):
    """A movement with its places and directions turned from those of the shape file onto the place's own.

    `name` is the building's id, and `feature` gives the name of the feature that a part is drawn as.
    """
    place = lambda at: (mesh.turn @ at + mesh.offset).round(3).tolist()
    way = lambda along: (mesh.turn @ along).round(5).tolist()
    moves = []
    for move in movement["moves"]:
        found = {"feature": feature(move["part"])}
        if "slide" in move:
            found["slide"] = way(move["slide"])
        else:
            turn = move["turn"]
            found["turn"] = {**turn, "at": place(turn["at"]), "axis": way(turn["axis"])}
        if "itself" in move:
            found["itself"] = {**move["itself"], "at": place(move["itself"]["at"])}
        moves.append(found)
    return {**movement, "building": name, "moves": moves}


def about(axis, degrees):
    """The matrix that turns by so many degrees about an axis, as rotate(degrees, axis) does in OpenSCAD."""
    x, y, z = np.array(axis, float) / np.linalg.norm(axis)
    across = np.array([[0, -z, y], [z, 0, -x], [-y, x, 0]])
    a = np.radians(degrees)
    return np.eye(3) + np.sin(a) * across + (1 - np.cos(a)) * across @ across


def pose(move, share):
    """Where a part is when so much of its movement is done: what to multiply its points by, and then to add."""
    if "slide" in move:
        return np.eye(3), np.array(move["slide"], float) * share
    turn, at = move["turn"], np.array(move["turn"]["at"], float)
    round_ = about(turn["axis"], turn["degrees"] * share)
    if "itself" not in move:
        return round_, at - round_ @ at
    own = np.array(move["itself"]["at"], float)
    spun = about(turn["axis"], move["itself"]["degrees"] * share)
    return spun, at + round_ @ (own - at) - spun @ own


def zero(move):
    """The point that a part turns about, or None for one that slides."""
    return None if "slide" in move else np.array(move.get("itself", move["turn"])["at"], float)


def steps(move):
    """How much of the movement is done at each pose of an animation."""
    if "slide" in move:
        return np.array([0.0, 1.0])
    most = max(abs(move["turn"]["degrees"]), abs(move.get("itself", move["turn"])["degrees"]))
    return np.linspace(0, 1, int(np.ceil(most / STEP)) + 1)


def quaternion(axis, degrees):
    """A turn as glTF writes it: x, y, z, w."""
    a = np.radians(degrees) / 2
    return [*(np.array(axis, float) / np.linalg.norm(axis) * np.sin(a)), np.cos(a)]
