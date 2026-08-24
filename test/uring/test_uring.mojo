# SPDX-FileCopyrightText: 2026 Duet LLC <contact@duet.llc>
#
# SPDX-License-Identifier: Apache-2.0

from std.builtin._coroutine import _coro_resume_fn
from std.testing import TestSuite, assert_raises, assert_true

from uring import Context, Params, Uring


struct _CompletionObserver[origin: MutOrigin, //](TrivialRegisterPassable):
    comptime Observe = def(mut Bool) thin -> None

    var _observe: Self.Observe
    var _observed: Pointer[Bool, Self.origin]

    def __init__(out self, ref[Self.origin] observed: Bool):
        self._observe = Self._record
        self._observed = Pointer(to=observed)

    @staticmethod
    def _record(mut observed: Bool):
        observed = True


def test_uring_success() raises:
    _ = Uring(128, Params())


def test_uring_invalid_entries() raises:
    with assert_raises(contains="Invalid argument"):
        _ = Uring(65536, Params())


def test_uring_nop_completion() raises:
    var io = Uring(8, Params())
    var ctx = Context()
    var co = io.nop(ctx)
    var observed = False
    co._get_ctx[
        _CompletionObserver[origin=origin_of(observed)]
    ]()[] = _CompletionObserver(observed)
    _coro_resume_fn(co._handle)
    io._submit()
    io._complete()
    co^._unsafe_force_deinit()
    assert_true(observed)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run(quiet=True)
