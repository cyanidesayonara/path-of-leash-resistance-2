class_name QuitGuard
extends Node
## Keeps quitting from hanging. Godot 4.7 never comes out of its shutdown
## while a low-priority job is queued, and shaders still being compiled in the
## background are such jobs (tests/tools/test_quit_guard.py shows both). So
## the last thing out of the tree queues one more and waits for it: the queue
## is first in, first out. Main adds it first, so it leaves last.


func _exit_tree() -> void:
	var last := WorkerThreadPool.add_task(Time.get_ticks_msec, false, "the last one out")
	WorkerThreadPool.wait_for_task_completion(last)
