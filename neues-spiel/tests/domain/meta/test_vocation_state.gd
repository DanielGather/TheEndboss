extends GutTest

# Neu (PRD Berufungen und Passivbaum 4.1, Etappe 2): der Stand der Berufung (gewählte Berufung und
# vergebene Knoten in der Reihenfolge der Vergabe) als Wertobjekt mit Dokument-Form.


func test_an_empty_state_has_no_vocation() -> void:
	var state := VocationState.create_empty()

	assert_false(state.has_vocation())
	assert_eq(state.vocation_id, &"")
	assert_eq(state.node_ids, PackedStringArray())


func test_the_document_form_goes_there_and_back() -> void:
	var state := VocationState.create(&"pyromant", PackedStringArray(["zuendfunke", "heisse_hand"]))

	var document := state.to_dict()
	var read := VocationState.from_dict(SaveFixture.through_json(document))

	assert_eq(document, {"vocation": "pyromant", "nodes": ["zuendfunke", "heisse_hand"]})
	assert_not_null(read)
	if read != null:
		assert_eq(read.vocation_id, &"pyromant")
		assert_eq(read.node_ids, state.node_ids)
		assert_true(read.has_vocation())


func test_with_node_ids_keeps_the_vocation_and_the_original() -> void:
	var state := VocationState.create(&"pyromant")

	var changed := state.with_node_ids(PackedStringArray(["zuendfunke"]))

	assert_eq(changed.vocation_id, &"pyromant")
	assert_eq(changed.node_ids, PackedStringArray(["zuendfunke"]))
	assert_eq(state.node_ids, PackedStringArray())


func test_a_document_of_the_wrong_form_is_not_read() -> void:
	for document: Variant in [
		"pyromant",
		{},
		{"vocation": "pyromant"},
		{"vocation": 3, "nodes": []},
		{"vocation": "pyromant", "nodes": "zuendfunke"},
		{"vocation": "pyromant", "nodes": [1]},
		{"vocation": "pyromant", "nodes": [], "extra": 1},
	]:
		assert_null(VocationState.from_dict(document), str(document))
