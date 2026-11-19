class_name SimulationBatch
extends RefCounted
## Rechnet Zellen der Simulations-Tabelle im Hintergrund (PRD Balancing-Simulation 3: die
## Oberfläche friert nicht ein): jeder Durchlauf ist eine Aufgabe des `WorkerThreadPool`, die
## Kerne teilen sich die Arbeit. Die Durchläufe lesen die Inhalte nur und haben je ihren eigenen
## Zufall (Seed = Nummer des Durchlaufs), das Ergebnis hängt also nicht von der Reihenfolge ab.
## Die Oberfläche fragt den Stand je Bild ab (`get_done_runs`, `take_finished_cells`).


## Eine Zelle: die Figur in einer Spalte, ihre Durchläufe und deren Ergebnisse.
class Cell:
	## Die Zeile der Figur in der Tabelle.
	var row: int
	## Die Spalte in der Tabelle.
	var column_index: int
	var column: SimulationColumn
	var fighter: SimulatedFighter
	var runs: int
	var results: Array[SimulationRunResult] = []
	## Fertige Durchläufe (auch die ohne Ergebnis, weil der Inhalt fehlt).
	var done_runs: int = 0
	var is_taken: bool = false

	static func create(
		cell_row: int,
		cell_column_index: int,
		cell_column: SimulationColumn,
		cell_fighter: SimulatedFighter,
		cell_runs: int
	) -> Cell:
		var cell := Cell.new()
		cell.row = cell_row
		cell.column_index = cell_column_index
		cell.column = cell_column
		cell.fighter = cell_fighter
		cell.runs = cell_runs
		return cell


var _content: GameContent
var _cells: Array[Cell] = []
## Je Aufgabe: welche Zelle und welcher Durchlauf (Seed).
var _task_cells: PackedInt32Array = PackedInt32Array()
var _task_seeds: PackedInt32Array = PackedInt32Array()
var _mutex: Mutex = Mutex.new()
var _done_runs: int = 0
var _is_cancelled: bool = false
var _group_id: int = -1


## Startet die Durchläufe aller Zellen im Hintergrund.
static func start(content: GameContent, cells: Array[Cell]) -> SimulationBatch:
	var batch := SimulationBatch.new()
	batch._content = content
	batch._cells = cells
	for cell_index in cells.size():
		for run_index in cells[cell_index].runs:
			batch._task_cells.append(cell_index)
			batch._task_seeds.append(run_index)
	batch._group_id = WorkerThreadPool.add_group_task(batch._run_task, batch._task_cells.size())
	return batch


## Wie viele Durchläufe es insgesamt sind.
func get_total_runs() -> int:
	return _task_cells.size()


## Wie viele Durchläufe schon fertig sind.
func get_done_runs() -> int:
	_mutex.lock()
	var done := _done_runs
	_mutex.unlock()
	return done


## Die Zellen, deren Durchläufe alle fertig sind und die noch niemand genommen hat.
func take_finished_cells() -> Array[Cell]:
	var finished: Array[Cell] = []
	_mutex.lock()
	for cell in _cells:
		if not cell.is_taken and cell.done_runs == cell.runs:
			cell.is_taken = true
			finished.append(cell)
	_mutex.unlock()
	return finished


## Sind alle Aufgaben fertig (oder nach `cancel` übersprungen)?
func is_finished() -> bool:
	return _group_id == -1 or WorkerThreadPool.is_group_task_completed(_group_id)


## Wurde abgebrochen?
func is_cancelled() -> bool:
	_mutex.lock()
	var cancelled := _is_cancelled
	_mutex.unlock()
	return cancelled


## Bricht ab: Noch nicht begonnene Durchläufe werden übersprungen, laufende rechnen zu Ende.
func cancel() -> void:
	_mutex.lock()
	_is_cancelled = true
	_mutex.unlock()


## Wartet, bis alle Aufgaben fertig sind, und gibt sie frei. Einmal nach `is_finished` oder beim
## Schließen aufrufen.
func wait() -> void:
	if _group_id == -1:
		return
	WorkerThreadPool.wait_for_group_task_completion(_group_id)
	_group_id = -1


func _run_task(task_index: int) -> void:
	_mutex.lock()
	var is_cancelled := _is_cancelled
	_mutex.unlock()
	if is_cancelled:
		return
	var cell := _cells[_task_cells[task_index]]
	var result := cell.column.run_once(cell.fighter, _content, _task_seeds[task_index])
	_mutex.lock()
	if result != null:
		cell.results.append(result)
	cell.done_runs += 1
	_done_runs += 1
	_mutex.unlock()
