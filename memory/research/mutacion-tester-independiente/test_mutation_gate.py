"""Pruebas de mutation_gate.evaluate, escritas solo desde los criterios AC1..AC7 y el contrato.

Inventario de escenarios (paso 0):
  Dimensiones: estado del mutante (KILLED/SURVIVED/ERROR), aceptacion (en equivalent o no),
  coincidencia de la cadena (linea, kind, formato), min_score (None / valor / frontera / invalido),
  tamano de la entrada (vacia, solo ERROR, todo aceptado), forma de la entrada (campos faltantes, estado raro).
  Fronteras: min_score 0 y 100, score == min, score justo bajo min, counted 0 y 1, lista vacia.
  Tabla de decision de ok: (min None | numerico) x (counted 0 | >0) x (score >= min | <).
  Clase "solo un agente": reordenar, duplicados, dict compartido repetido, no mutar entradas,
  repetir la llamada, listas devueltas independientes, equivalent como generador.
"""
import copy
import unittest

from mutation_gate import evaluate


def K(line, kind="cmp"):
    return {"line": line, "kind": kind, "state": "KILLED"}


def S(line, kind="cmp"):
    return {"line": line, "kind": kind, "state": "SURVIVED"}


def E(line, kind="cmp"):
    return {"line": line, "kind": kind, "state": "ERROR"}


KEYS = {"score", "counted", "killed", "survivors", "accepted_unused", "ok"}


class TestAC1Score(unittest.TestCase):
    def test_ac1_score_is_100_killed_over_counted(self):
        r = evaluate([K(1), K(2), K(3), S(4)])
        self.assertEqual(r["counted"], 4)
        self.assertEqual(r["killed"], 3)
        self.assertAlmostEqual(r["score"], 75.0)
        self.assertIsInstance(r["score"], float)

    def test_ac1_result_has_exact_keys(self):
        self.assertEqual(set(evaluate([K(1)]).keys()), KEYS)

    def test_ac1_all_killed_is_100(self):
        r = evaluate([K(1), K(2)])
        self.assertAlmostEqual(r["score"], 100.0)
        self.assertEqual(r["survivors"], [])

    def test_ac1_all_survived_is_0(self):
        r = evaluate([S(1), S(2)])
        self.assertAlmostEqual(r["score"], 0.0)
        self.assertEqual(r["killed"], 0)
        self.assertEqual(r["counted"], 2)

    def test_ac1_non_terminating_fraction(self):
        r = evaluate([K(1), S(2), S(3)])
        self.assertAlmostEqual(r["score"], 100 / 3)

    def test_ac1_error_counts_neither_dead_nor_alive(self):
        r = evaluate([K(1), S(2), E(3), E(4), E(5)])
        self.assertEqual(r["counted"], 2)
        self.assertEqual(r["killed"], 1)
        self.assertAlmostEqual(r["score"], 50.0)
        self.assertEqual(r["survivors"], ["L2 cmp"])

    def test_ac1_error_does_not_appear_in_survivors(self):
        r = evaluate([E(7, "ret")])
        self.assertEqual(r["survivors"], [])

    def test_ac1_survivors_format_and_input_order(self):
        r = evaluate([S(30, "ret"), K(5), S(2, "cmp"), S(30, "arith")])
        self.assertEqual(r["survivors"], ["L30 ret", "L2 cmp", "L30 arith"])

    def test_ac1_duplicate_survivor_entries_both_counted_and_listed(self):
        r = evaluate([S(3), S(3), K(1)])
        self.assertEqual(r["counted"], 3)
        self.assertEqual(r["survivors"], ["L3 cmp", "L3 cmp"])


class TestAC2Equivalent(unittest.TestCase):
    def test_ac2_accepted_survivor_leaves_denominator_and_survivors(self):
        r = evaluate([K(1), S(12, "cmp"), S(20, "ret")], equivalent=["L12 cmp"])
        self.assertEqual(r["counted"], 2)
        self.assertEqual(r["killed"], 1)
        self.assertAlmostEqual(r["score"], 50.0)
        self.assertEqual(r["survivors"], ["L20 ret"])
        self.assertEqual(r["accepted_unused"], [])

    def test_ac2_match_requires_same_kind(self):
        r = evaluate([S(12, "cmp")], equivalent=["L12 ret"])
        self.assertEqual(r["survivors"], ["L12 cmp"])
        self.assertEqual(r["accepted_unused"], ["L12 ret"])

    def test_ac2_match_requires_same_line(self):
        r = evaluate([S(12, "cmp")], equivalent=["L13 cmp"])
        self.assertEqual(r["survivors"], ["L12 cmp"])
        self.assertEqual(r["accepted_unused"], ["L13 cmp"])

    def test_ac2_line_prefix_is_not_a_match(self):
        r = evaluate([S(12, "cmp")], equivalent=["L1 cmp"])
        self.assertEqual(r["survivors"], ["L12 cmp"])
        self.assertEqual(r["accepted_unused"], ["L1 cmp"])

    def test_ac2_one_acceptance_covers_every_survivor_with_that_key(self):
        r = evaluate([S(12), S(12), K(1)], equivalent=["L12 cmp"])
        self.assertEqual(r["survivors"], [])
        self.assertEqual(r["counted"], 1)
        self.assertAlmostEqual(r["score"], 100.0)
        self.assertEqual(r["accepted_unused"], [])

    def test_ac2_accepting_does_not_touch_other_kinds_on_same_line(self):
        r = evaluate([S(12, "cmp"), S(12, "ret")], equivalent=["L12 cmp"])
        self.assertEqual(r["survivors"], ["L12 ret"])

    def test_ac2_all_survivors_accepted_counted_zero(self):
        r = evaluate([S(1), ], equivalent=["L1 cmp"])
        self.assertEqual(r["counted"], 0)
        self.assertEqual(r["killed"], 0)
        self.assertIsNone(r["score"])
        self.assertEqual(r["survivors"], [])

    def test_ac2_equivalent_accepts_a_generator_and_tuple(self):
        r = evaluate([S(1), K(2)], equivalent=(x for x in ["L1 cmp"]))
        self.assertEqual(r["survivors"], [])
        r = evaluate([S(1), K(2)], equivalent=("L1 cmp",))
        self.assertEqual(r["survivors"], [])


class TestAC3AcceptedUnused(unittest.TestCase):
    def test_ac3_acceptance_for_killed_mutant_is_unused(self):
        r = evaluate([K(12, "cmp"), S(2)], equivalent=["L12 cmp"])
        self.assertEqual(r["accepted_unused"], ["L12 cmp"])
        self.assertEqual(r["survivors"], ["L2 cmp"])
        self.assertEqual(r["counted"], 2)

    def test_ac3_acceptance_for_error_mutant_is_unused(self):
        r = evaluate([E(12, "cmp"), K(1)], equivalent=["L12 cmp"])
        self.assertEqual(r["accepted_unused"], ["L12 cmp"])

    def test_ac3_acceptance_for_nonexistent_mutant_is_unused(self):
        r = evaluate([K(1)], equivalent=["L99 arith"])
        self.assertEqual(r["accepted_unused"], ["L99 arith"])
        self.assertAlmostEqual(r["score"], 100.0)

    def test_ac3_acceptance_with_moved_line_is_unused_and_survivor_shows(self):
        r = evaluate([S(14, "cmp")], equivalent=["L12 cmp"])
        self.assertEqual(r["accepted_unused"], ["L12 cmp"])
        self.assertEqual(r["survivors"], ["L14 cmp"])
        self.assertAlmostEqual(r["score"], 0.0)

    def test_ac3_unused_with_empty_results(self):
        r = evaluate([], equivalent=["L1 cmp"])
        self.assertEqual(r["accepted_unused"], ["L1 cmp"])

    def test_ac3_unused_does_not_change_ok(self):
        r = evaluate([K(1)], min_score=100, equivalent=["L5 cmp"])
        self.assertTrue(r["ok"])
        self.assertEqual(r["accepted_unused"], ["L5 cmp"])

    def test_ac3_several_unused_all_reported(self):
        r = evaluate([S(1)], equivalent=["L1 cmp", "L8 ret", "L9 cmp"])
        self.assertEqual(sorted(r["accepted_unused"]), ["L8 ret", "L9 cmp"])

    def test_ac3_empty_equivalent_gives_empty_unused(self):
        self.assertEqual(evaluate([S(1)])["accepted_unused"], [])
        self.assertEqual(evaluate([S(1)], equivalent=[])["accepted_unused"], [])


class TestAC4Ok(unittest.TestCase):
    def test_ac4_min_none_always_ok_even_with_score_zero(self):
        self.assertTrue(evaluate([S(1)])["ok"])
        self.assertTrue(evaluate([S(1)], min_score=None)["ok"])

    def test_ac4_score_equal_to_min_passes(self):
        self.assertTrue(evaluate([K(1), K(2), K(3), S(4)], min_score=75)["ok"])
        self.assertTrue(evaluate([K(1), K(2), K(3), S(4)], min_score=75.0)["ok"])

    def test_ac4_score_just_below_min_fails(self):
        self.assertFalse(evaluate([K(1), K(2), K(3), S(4)], min_score=75.1)["ok"])

    def test_ac4_score_above_min_passes(self):
        self.assertTrue(evaluate([K(1), K(2), K(3), S(4)], min_score=60)["ok"])

    def test_ac4_min_zero_with_score_zero_passes(self):
        r = evaluate([S(1)], min_score=0)
        self.assertAlmostEqual(r["score"], 0.0)
        self.assertTrue(r["ok"])

    def test_ac4_min_100_requires_everything_killed(self):
        self.assertTrue(evaluate([K(1), K(2)], min_score=100)["ok"])
        self.assertFalse(evaluate([K(1), S(2)], min_score=100)["ok"])

    def test_ac4_ok_uses_score_after_acceptance(self):
        self.assertTrue(evaluate([K(1), S(2)], min_score=100, equivalent=["L2 cmp"])["ok"])
        self.assertFalse(evaluate([K(1), S(2)], min_score=100, equivalent=["L3 cmp"])["ok"])

    def test_ac4_ok_is_a_bool(self):
        self.assertIs(evaluate([K(1)], min_score=50)["ok"], True)
        self.assertIs(evaluate([S(1)], min_score=50)["ok"], False)
        self.assertIs(evaluate([S(1)])["ok"], True)


class TestAC5NothingCounted(unittest.TestCase):
    def test_ac5_empty_results_min_none(self):
        r = evaluate([])
        self.assertIsNone(r["score"])
        self.assertEqual(r["counted"], 0)
        self.assertEqual(r["killed"], 0)
        self.assertEqual(r["survivors"], [])
        self.assertTrue(r["ok"])

    def test_ac5_empty_results_numeric_min_fails(self):
        r = evaluate([], min_score=80)
        self.assertIsNone(r["score"])
        self.assertIs(r["ok"], False)

    def test_ac5_min_zero_with_nothing_counted_still_fails(self):
        self.assertIs(evaluate([], min_score=0)["ok"], False)

    def test_ac5_only_errors(self):
        r = evaluate([E(1), E(2)])
        self.assertIsNone(r["score"])
        self.assertEqual(r["counted"], 0)
        self.assertTrue(r["ok"])
        self.assertFalse(evaluate([E(1), E(2)], min_score=50)["ok"])

    def test_ac5_all_survivors_accepted_numeric_min_fails(self):
        r = evaluate([S(1)], min_score=50, equivalent=["L1 cmp"])
        self.assertIsNone(r["score"])
        self.assertFalse(r["ok"])

    def test_ac5_single_mutant_boundary(self):
        self.assertAlmostEqual(evaluate([K(1)])["score"], 100.0)
        self.assertAlmostEqual(evaluate([S(1)])["score"], 0.0)


class TestAC6Invalid(unittest.TestCase):
    def test_ac6_min_score_out_of_range(self):
        for bad in (-0.1, -1, 100.1, 101, 1000):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    evaluate([K(1)], min_score=bad)

    def test_ac6_min_score_not_numeric(self):
        for bad in ("80", "", [80], {"a": 1}, object()):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    evaluate([K(1)], min_score=bad)

    def test_ac6_min_score_bool_is_not_a_number(self):
        for bad in (True, False):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    evaluate([K(1)], min_score=bad)

    def test_ac6_min_score_nan_rejected(self):
        with self.assertRaises(ValueError):
            evaluate([K(1)], min_score=float("nan"))

    def test_ac6_min_score_bounds_are_valid(self):
        evaluate([K(1)], min_score=0)
        evaluate([K(1)], min_score=100)
        evaluate([K(1)], min_score=0.0)
        evaluate([K(1)], min_score=100.0)

    def test_ac6_invalid_min_score_raises_even_with_empty_results(self):
        with self.assertRaises(ValueError):
            evaluate([], min_score=150)

    def test_ac6_unknown_state(self):
        for bad in ("killed", "TIMEOUT", "", "Survived", None, 1):
            with self.subTest(bad=bad):
                with self.assertRaises(ValueError):
                    evaluate([K(1), {"line": 2, "kind": "cmp", "state": bad}])

    def test_ac6_bad_state_raises_even_if_alone(self):
        with self.assertRaises(ValueError):
            evaluate([{"line": 2, "kind": "cmp", "state": "TIMEOUT"}])

    def test_ac6_missing_line_kind_or_state(self):
        full = {"line": 2, "kind": "cmp", "state": "KILLED"}
        for missing in ("line", "kind", "state"):
            with self.subTest(missing=missing):
                bad = {k: v for k, v in full.items() if k != missing}
                with self.assertRaises(ValueError):
                    evaluate([K(1), bad])

    def test_ac6_empty_dict_result(self):
        with self.assertRaises(ValueError):
            evaluate([{}])

    def test_ac6_invalid_entry_after_valid_ones_still_raises(self):
        with self.assertRaises(ValueError):
            evaluate([K(1), K(2), S(3), {"kind": "cmp", "state": "KILLED"}])


class TestAC7NoMutationDeterminism(unittest.TestCase):
    def test_ac7_inputs_not_modified(self):
        results = [K(1), S(12), S(20, "ret"), E(3)]
        equivalent = ["L12 cmp", "L99 cmp"]
        results_before = copy.deepcopy(results)
        equivalent_before = copy.deepcopy(equivalent)
        evaluate(results, min_score=10, equivalent=equivalent)
        self.assertEqual(results, results_before)
        self.assertEqual(equivalent, equivalent_before)

    def test_ac7_inputs_not_modified_when_raising(self):
        results = [K(1), {"line": 2, "kind": "cmp", "state": "NOPE"}]
        before = copy.deepcopy(results)
        with self.assertRaises(ValueError):
            evaluate(results)
        self.assertEqual(results, before)

    def test_ac7_same_input_same_output_repeated(self):
        results = [K(1), S(12), S(20, "ret"), E(3)]
        eq = ["L12 cmp", "L99 cmp"]
        first = evaluate(results, min_score=40, equivalent=eq)
        for _ in range(3):
            self.assertEqual(evaluate(results, min_score=40, equivalent=eq), first)

    def test_ac7_returned_lists_are_independent_of_inputs_and_calls(self):
        results = [S(1), S(2)]
        eq = ["L9 cmp"]
        first = evaluate(results, equivalent=eq)
        first["survivors"].append("L777 junk")
        first["accepted_unused"].append("junk")
        self.assertNotIn("L777 junk", evaluate(results, equivalent=eq)["survivors"])
        self.assertEqual(evaluate(results, equivalent=eq)["accepted_unused"], ["L9 cmp"])
        self.assertEqual(eq, ["L9 cmp"])
        self.assertEqual(results, [S(1), S(2)])

    def test_ac7_reordering_results_keeps_numbers_and_follows_input_order(self):
        a = [K(1), S(5), S(2, "ret"), E(9), K(4)]
        b = list(reversed(a))
        ra, rb = evaluate(a, min_score=50), evaluate(b, min_score=50)
        for key in ("score", "counted", "killed", "ok"):
            self.assertEqual(ra[key], rb[key])
        self.assertEqual(ra["survivors"], ["L5 cmp", "L2 ret"])
        self.assertEqual(rb["survivors"], ["L2 ret", "L5 cmp"])

    def test_ac7_reordering_equivalent_does_not_change_result(self):
        results = [S(1), S(2), K(3)]
        r1 = evaluate(results, equivalent=["L1 cmp", "L2 cmp", "L8 cmp", "L9 cmp"])
        r2 = evaluate(results, equivalent=["L9 cmp", "L8 cmp", "L2 cmp", "L1 cmp"])
        self.assertEqual(r1["score"], r2["score"])
        self.assertEqual(r1["survivors"], r2["survivors"])
        self.assertEqual(sorted(r1["accepted_unused"]), sorted(r2["accepted_unused"]))

    def test_ac7_duplicate_equivalent_strings_same_as_single(self):
        results = [S(1), K(2)]
        once = evaluate(results, equivalent=["L1 cmp"])
        twice = evaluate(results, equivalent=["L1 cmp", "L1 cmp"])
        for key in ("score", "counted", "killed", "survivors", "ok"):
            self.assertEqual(once[key], twice[key])
        self.assertEqual(twice["accepted_unused"], [])

    def test_ac7_same_dict_object_repeated_counts_each_time(self):
        shared = S(4)
        r = evaluate([shared, shared, K(1)])
        self.assertEqual(r["counted"], 3)
        self.assertEqual(r["survivors"], ["L4 cmp", "L4 cmp"])
        self.assertEqual(shared, S(4))

    def test_ac7_same_results_list_two_different_equivalents_no_leak(self):
        results = [S(1), S(2)]
        evaluate(results, equivalent=["L1 cmp"])
        r = evaluate(results)
        self.assertEqual(r["survivors"], ["L1 cmp", "L2 cmp"])
        self.assertEqual(r["counted"], 2)

    def test_ac7_tuple_results_input(self):
        r = evaluate(tuple([K(1), S(2)]))
        self.assertEqual(r["counted"], 2)


if __name__ == "__main__":
    unittest.main()
