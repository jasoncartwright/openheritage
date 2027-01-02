"""Checks a file against its schema, and says what is wrong in plain words."""

import difflib
import json
from functools import cache

from jsonschema import Draft202012Validator
from referencing import Registry, Resource

from .place import ROOT

SCHEMAS = ROOT / "schemas"
TYPES = {
    "string": "text",
    "number": "a number",
    "integer": "a whole number",
    "boolean": "true or false",
    "array": "a list",
    "object": "a group of fields in curly brackets",
    "null": "null",
}
LONG = 12  # list every choice up to this many


@cache
def _registry():
    files = [*SCHEMAS.glob("*.json"), *SCHEMAS.glob("vendor/*.json")]
    contents = [json.loads(path.read_text(encoding="utf-8")) for path in files]
    return Registry().with_resources((c.get("$id") or c["$schema"], Resource.from_contents(c)) for c in contents)


@cache
def load(name):
    return json.loads((SCHEMAS / f"{name}.schema.json").read_text(encoding="utf-8"))


@cache
def _validator(name):
    return Draft202012Validator(load(name), registry=_registry())


def problems(value, name):
    """Everything wrong with `value`, as (where, what) pairs in plain words."""
    errors = list(_validator(name).iter_errors(value))
    # The first rule of a GeoJSON or data package schema is the official one. It says less, so it only speaks alone.
    ours = [e for e in errors if list(e.absolute_schema_path)[:2] != ["allOf", 0] or name == "model"]
    if errors and not ours:
        return [(where(value, e.absolute_path), f"isn't valid here: {_shorten(e.message)}") for e in errors[:3]]
    found = [(where(value, e.absolute_path), words) for e in ours for words in _words(e)]
    return list(dict.fromkeys(found))


def where(value, path):
    """A readable address, such as: feature 3, evidence, heights."""
    names = {"features": "feature", "parts": "part", "stops": "stop", "movements": "movement", "moves": "move"}
    names |= {"sources": "source", "materials": "material"}
    steps, kind = [], None
    for step in path:
        value = value[step]
        if isinstance(step, int):
            label = _label(value) if kind else None
            steps.append(f"{kind or 'item'} {label or step + 1}")
            kind = None
        elif step in names and isinstance(value, list):
            kind = names[step]
        else:
            kind = None
            steps.append(step)
    if kind:
        steps.append(kind + "s")
    return ", ".join(s for s in steps if s != "model" or len(steps) == 1)


def _label(value):
    if not isinstance(value, dict):
        return None
    properties = value.get("properties") or {}
    return value.get("id") or properties.get("osm") or properties.get("openmap_local") or (f'"{value["name"]}"' if "name" in value else None)


def _words(error):
    value, rule, limit, schema = error.instance, error.validator, error.validator_value, error.schema
    hint = schema.get("description", "") if isinstance(schema, dict) else ""
    fields = schema.get("properties", {}) if isinstance(schema, dict) else {}
    if rule == "additionalProperties":
        if isinstance(limit, dict):
            return [_shorten(error.message)]
        return [_unknown(name, [f for f in fields if f != "$schema"]) for name in value if name not in fields]
    if rule == "required":
        missing = next(name for name in limit if f"'{name}' is a required" in error.message)
        about = _describe(fields.get(missing, {}))
        return [f"needs {missing!r}" + (f": {about}" if about else "")]
    if rule == "enum":
        return [f"{value!r} isn't one of the choices. {_choices(value, limit)}"]
    if rule == "const":
        return [f"should be {limit!r}, not {_shorten(value)}"]
    if rule == "type":
        kinds = " or ".join(TYPES[t] for t in ([limit] if isinstance(limit, str) else limit))
        return [f"should be {kinds}, not {_shorten(value)}. {hint}".strip()]
    if rule in ("oneOf", "anyOf"):
        wanted = [o["required"][0] for o in limit if set(o) == {"required"}]
        if len(wanted) == len(limit):
            both = all(name in value for name in wanted)
            return [
                f"has both {' and '.join(map(repr, wanted))}. Keep one" if both else f"needs {' or '.join(map(repr, wanted))}"
            ]
        return [f"{_shorten(value)} doesn't fit. {hint}".strip()]
    if rule == "not" and "required" in limit:
        return [f"can't have {' and '.join(map(repr, limit['required']))} together. Keep one"]
    if rule == "dependentRequired":
        return [_shorten(error.message)]
    size = {
        "minItems": "at least",
        "maxItems": "at most",
        "minimum": "at least",
        "maximum": "at most",
        "exclusiveMinimum": "more than",
    }
    if rule in size:
        items = " items" if rule.endswith("Items") else ""
        return [f"should be {size[rule]} {limit}{items}, not {len(value) if items else value}. {hint}".strip()]
    if rule in ("pattern", "minLength"):
        return [f"{value!r} isn't in the right form. {hint}".strip()]
    if rule == "uniqueItems":
        return ["lists the same thing twice"]
    return [_shorten(error.message)]


def _describe(schema):
    if "description" in schema:
        return schema["description"]
    if "$ref" in schema and "#/$defs/" in schema["$ref"]:
        file, name = schema["$ref"].split("#/$defs/")
        if file:
            return load(file.removesuffix(".json"))["$defs"][name].get("description", "")
    return ""


def _unknown(name, allowed):
    close = difflib.get_close_matches(name, allowed, 1)
    return f"doesn't have a field called {name!r}. " + (
        f"Did you mean {close[0]!r}?" if close else f"It can have: {', '.join(allowed)}"
    )


def nearest(name, known):
    """A hint for a name that doesn't exist."""
    close = difflib.get_close_matches(name, known, 3, 0.4)
    return f"The nearest are: {', '.join(close)}" if close else f"There are: {', '.join(known)}"


def _choices(value, allowed):
    allowed = [str(a) for a in allowed]
    if len(allowed) <= LONG:
        return f"Use: {', '.join(allowed)}"
    close = difflib.get_close_matches(str(value), allowed, 3, 0.4) or allowed[:LONG]
    return f"The nearest are: {', '.join(close)}. The full list is in schemas/"


def _shorten(value):
    text = value if isinstance(value, str) else json.dumps(value, ensure_ascii=False)
    return text if len(text) <= 160 else text[:157] + "..."
