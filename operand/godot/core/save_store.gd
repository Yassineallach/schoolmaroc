## Saves files off the main thread (docs/02-design.md §14, Save).
##
## - put(path, data): the data is turned into JSON at once (a snapshot of the state as it is
##   now), then a worker thread compresses and writes it, so a tap never waits for the disk.
##   Several puts to one path before the worker gets to it collapse into the newest.
## - Every file is written to "<path>.tmp" and renamed over the old one, so an app killed
##   mid-write keeps the previous save.
## - Each put gets a sequence number; a write older than the newest one already written for
##   that path is skipped, so a slow write can never put back stale data.
## - remove(path) cancels anything pending for the path before deleting it, so a finished run
##   is never brought back by a save still in the queue.
## - flush() writes everything pending right now on the calling thread (app paused or closing).
## - Files are zstd-compressed; read(path) also reads the plain JSON of older versions.
extends RefCounted

const COMPRESSION := FileAccess.COMPRESSION_ZSTD

var threaded := true
var writes := 0                 # files actually written (for tests)
var _pending := {}              # path → [seq, json text]
var _seq := {}                  # path → newest sequence number handed out
var _written := {}              # path → sequence number of the newest write on disk
var _lock := Mutex.new()        # guards _pending / _seq
var _io := Mutex.new()          # one file operation at a time
var _wake := Semaphore.new()
var _thread: Thread = null
var _stop := false


func _init(use_thread := true) -> void:
	threaded = use_thread
	if threaded:
		_thread = Thread.new()
		_thread.start(_run)


## Queues data (anything JSON can hold) to be written to path.
func put(path: String, data) -> void:
	var text := JSON.stringify(data)
	_lock.lock()
	var n: int = _seq.get(path, 0) + 1
	_seq[path] = n
	_pending[path] = [n, text]
	_lock.unlock()
	if threaded:
		_wake.post()
	else:
		flush()


## Writes everything pending now, on this thread.
func flush() -> void:
	_lock.lock()
	var jobs := _pending
	_pending = {}
	_lock.unlock()
	for path in jobs:
		_write(path, jobs[path][0], jobs[path][1])


## Deletes a file and drops anything queued for it.
func remove(path: String) -> void:
	_lock.lock()
	_pending.erase(path)
	var n: int = _seq.get(path, 0) + 1
	_seq[path] = n
	_lock.unlock()
	_io.lock()
	_written[path] = n         # any older write still in flight is now stale
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path)
	_io.unlock()


func exists(path: String) -> bool:
	_lock.lock()
	var queued := _pending.has(path)
	_lock.unlock()
	return queued or FileAccess.file_exists(path)


## Reads a saved file: compressed, or plain JSON from older versions. null when missing or broken.
func read(path: String):
	_lock.lock()
	var queued = _pending.get(path)
	_lock.unlock()
	if queued != null:
		return JSON.parse_string(queued[1])
	if not FileAccess.file_exists(path):
		return null
	var text := ""
	var f := FileAccess.open_compressed(path, FileAccess.READ, COMPRESSION)
	if f != null:
		text = f.get_as_text()
		f.close()
	else:
		text = FileAccess.get_file_as_string(path)
	if text == "":
		return null
	return JSON.parse_string(text)


## Stops the worker after writing what is left.
func close() -> void:
	if _thread == null:
		flush()
		return
	_lock.lock()
	_stop = true
	_lock.unlock()
	_wake.post()
	_thread.wait_to_finish()
	_thread = null
	flush()


func _run() -> void:
	while true:
		_wake.wait()
		_lock.lock()
		var stop := _stop
		_lock.unlock()
		flush()
		if stop:
			return


func _write(path: String, n: int, text: String) -> void:
	_io.lock()
	if n > _written.get(path, 0):
		var tmp := path + ".tmp"
		var f := FileAccess.open_compressed(tmp, FileAccess.WRITE, COMPRESSION)
		if f != null:
			f.store_string(text)
			f.close()
			DirAccess.rename_absolute(tmp, path)
			_written[path] = n
			writes += 1
	_io.unlock()
