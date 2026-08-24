# SPDX-FileCopyrightText: 2026 Duet LLC <contact@duet.llc>
#
# SPDX-License-Identifier: Apache-2.0

from std.atomic import Ordering
from std.builtin.coroutine import _coro_resume_fn
from std.testing import TestSuite, assert_equal, assert_raises, assert_true

from uring import Context, Params, Uring


struct _CallbackContext[origin: MutOrigin, //](TrivialRegisterPassable):
    comptime Callback = def(mut Bool) thin -> None

    var _callback: Self.Callback
    var _payload: Pointer[Bool, Self.origin]

    def __init__(out self, ref[Self.origin] completed: Bool):
        self._callback = Self._mark_completed
        self._payload = Pointer(to=completed)

    @staticmethod
    def _mark_completed(mut completed: Bool):
        completed = True


def test_uring_success() raises:
    _ = Uring(128, Params())


def test_uring_invalid_entries() raises:
    with assert_raises(contains="Invalid argument"):
        _ = Uring(65536, Params())


def test_uring_nop_completion() raises:
    var io = Uring(8, Params())
    var ctx = Context()
    var co = io.nop(ctx)
    var completed = False
    co._get_ctx[
        _CallbackContext[origin=origin_of(completed)]
    ]()[] = _CallbackContext(completed)
    _coro_resume_fn(co._handle)
    debug_assert["safe"](io._sq._head == 0)
    debug_assert["safe"](io._sq._tail == 1)
    io._submit()
    debug_assert["safe"](io._sq._head == 1)
    debug_assert["safe"](io._sq._ktail[].load[ordering=Ordering.ACQUIRE]() == 1)

    var tail = io._cq._ktail[].load[ordering=Ordering.ACQUIRE]()
    while not tail:
        tail = io._cq._ktail[].load[ordering=Ordering.ACQUIRE]()
    debug_assert["safe"](io._cq._head.load[ordering=Ordering.RELAXED]() == 0)
    debug_assert["safe"](tail == 1)

    io._complete()
    debug_assert["safe"](io._cq._head.load[ordering=Ordering.RELAXED]() == 1)
    var kernel_head = io._cq._khead[].load[ordering=Ordering.ACQUIRE]()
    co^._unsafe_force_deinit()
    assert_true(completed)
    assert_equal(kernel_head, 1)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run(quiet=True)
