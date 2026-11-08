"""Compuerta de mutacion: puntaje de mutantes muertos con equivalentes aceptados."""
import math

_STATES = ("KILLED", "SURVIVED", "ERROR")


def _check_min_score(min_score):
    if min_score is None:
        return
    if isinstance(min_score, bool) or not isinstance(min_score, (int, float)):
        raise ValueError("min_score debe ser numerico")
    if math.isnan(min_score) or not 0 <= min_score <= 100:
        raise ValueError("min_score fuera de [0, 100]")


def evaluate(results, min_score=None, equivalent=()):
    _check_min_score(min_score)
    accepted = set(equivalent)
    rows = []
    for item in results:
        if not isinstance(item, dict) or not all(k in item for k in ("line", "kind", "state")):
            raise ValueError("resultado sin line/kind/state")
        state = item["state"]
        if not isinstance(state, str) or state not in _STATES:
            raise ValueError("state invalido: %r" % (state,))
        rows.append(("L%s %s" % (item["line"], item["kind"]), state))

    killed = 0
    survivors = []
    survived_keys = set()
    for key, state in rows:
        if state == "KILLED":
            killed += 1
        elif state == "SURVIVED":
            survived_keys.add(key)
            if key not in accepted:
                survivors.append(key)

    counted = killed + len(survivors)
    score = 100.0 * killed / counted if counted else None
    if min_score is None:
        ok = True
    else:
        ok = score is not None and score >= min_score
    unused = sorted(k for k in accepted if k not in survived_keys)
    return {
        "score": score,
        "counted": counted,
        "killed": killed,
        "survivors": survivors,
        "accepted_unused": unused,
        "ok": ok,
    }
