"""Says a date written in the Extended Date/Time Format (EDTF) in words."""

import re

MONTHS = "January February March April May June July August September October November December".split()


def in_words(date):
    """`1765~` becomes "About 1765", `1886/1889` becomes "1886 to 1889" and `-2500~` becomes "About 2500 BC"."""
    start, _, end = date.partition("/")
    if start == "..":
        return f"Until {_one(end)}"
    words = _one(start).removeprefix("the ")
    if end == "..":
        words = f"from {words}"
    elif end:
        last = _one(end).removeprefix("the ")
        for shared in (" century BC", " millennium BC", " century", " millennium", " BC"):
            if words.endswith(shared) and last.endswith(shared):
                words = words.removesuffix(shared)
                break
        words = f"{words} to {last}"
    return words[:1].upper() + words[1:]


def when(date):
    """`1938` becomes "in 1938", and `2025-10-22` becomes "on 22 October 2025"."""
    words = in_words(date)
    return f"{'on' if re.match(r'[0-9]+ [A-Z][a-z]', words) else 'in'} {words}"


def _one(date):
    if date.startswith("["):
        first, last = date[1:-1].split("..")
        if first and last:
            return f"between {_one(first)} and {_one(last)}"
        return f"{_one(first)} or later" if first else f"{_one(last)} or earlier"
    plain, doubt = re.fullmatch(r"(.*?)([~?%]?)", date).groups()
    return {"": "", "~": "about ", "?": "perhaps ", "%": "perhaps about "}[doubt] + _plain(plain, doubt in ("~", "%"))


def _plain(date, about):
    before = date.startswith("-")
    year, month, day = (date.removeprefix("-").split("-") + ["", ""])[:3]
    era = " BC" if before else ""
    if year.endswith("XXX"):
        return f"the {_ordinal(int(year[0]) + 1)} millennium{era}"
    if year.endswith("XX"):
        return f"the {_ordinal(int(year[:2]) + 1)} century{era}"
    if year.endswith("X"):
        return f"the {int(year[:3])}0s{era}"
    number = int(year)
    if before and not (about and number % 10 == 0):  # there is a year 0, so -0054 is 55 BC, but about 2500 BC is only about
        number += 1
    elif number == 0:
        number, era = 1, " BC"
    year = f"{number}{era}" if era or number >= 1000 else f"AD {number}"
    if month.isdigit() and 1 <= int(month) <= 12:
        year = f"{MONTHS[int(month) - 1]} {year}"
        if day.isdigit():
            year = f"{int(day)} {year}"
    return year


def _ordinal(number):
    ending = "th" if 10 <= number % 100 <= 20 else {1: "st", 2: "nd", 3: "rd"}.get(number % 10, "th")
    return f"{number}{ending}"
