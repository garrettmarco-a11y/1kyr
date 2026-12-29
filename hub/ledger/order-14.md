# Order 14: Test runner: wait for the first frame and for tests that wait

- Type: code
- Maker: builder-1

# Order: Test runner: wait for the first frame and for tests that wait

- Type: code
- Spec: hub/specs/play-screen.md (section 13.1, "The runner")

## Goal
`tests/run_tests.gd` can run tests of scenes. A scene added to the root by a test gets `_ready`, focus and key events work, and a test method may use `await`. Tests that do not wait behave as before.

Today the runner calls the tests inside `_initialize`, before the root is in the tree. Add one `await process_frame` before the first test, and `await` each test method's result. A test can reach the tree through `Engine.get_main_loop()`.

## Scope
- `tests/run_tests.gd`
- `tests/test_runner.gd` (new)
- the `.uid` files Godot makes for them

Change nothing else: other orders are being built at the same time.

## Done when
- `tests/test_runner.gd` has passing tests showing that: a node added to the root gets `_ready` before `add_child` returns; a test that awaits two frames is waited for and its result is used; a `Button` in the tree can take the focus; a key event pushed to the root window reaches the control with the focus.
- The tests remove the nodes they add.
- The report shows, with throwaway tests that are not committed, that a waiting test which returns a message is counted as failed, that the exit code is then 1, and that a test script which does not load still counts as failed.
- The output format is unchanged: one `pass` or `FAIL` line for each test, then `<n> passed, <n> failed`. The exit code is 0 only if at least one test ran and none failed.
- All existing tests still run and pass, and the number of tests from existing files is the same as before.
- The checks in the top-level README are run and their output is in the report.
