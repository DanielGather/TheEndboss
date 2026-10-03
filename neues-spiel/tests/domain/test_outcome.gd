extends GutTest


## Beispiel für "Plan oder Fehler": ein Erfolg mit Pflichtfeldern. Nur `create()` erzeugt ihn,
## deshalb gibt es keinen Plan ohne Betrag. Ein Fehlschlag ist ein einfaches `Outcome.failure`.
class SamplePlan:
	extends Outcome

	var spent_amount: int = 0

	func _init() -> void:
		super(true, "", "")

	static func create(planned_amount: int) -> SamplePlan:
		var plan := SamplePlan.new()
		plan.spent_amount = planned_amount
		return plan


func _plan_spending(available_amount: int, price: int) -> Outcome:
	if available_amount < price:
		return Outcome.failure(ErrorCodes.RECIPE_MISSING_MATERIALS, "Zu wenig Material.")
	return SamplePlan.create(price)


func test_success_has_neither_code_nor_message() -> void:
	var outcome := Outcome.success()

	assert_true(outcome.is_ok)
	assert_eq(outcome.code, "")
	assert_eq(outcome.message, "")


func test_failure_carries_code_and_message() -> void:
	var outcome := Outcome.failure("SAMPLE_FAILED", "Das ging schief.")

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, "SAMPLE_FAILED")
	assert_eq(outcome.message, "Das ging schief.")


func test_plan_subclass_is_a_success_that_carries_its_fields() -> void:
	var outcome := _plan_spending(10, 4)

	assert_true(outcome.is_ok)
	assert_eq(outcome.code, "")
	var plan := outcome as SamplePlan
	assert_not_null(plan)
	assert_eq(plan.spent_amount, 4)


func test_failed_planning_is_a_plain_outcome_without_plan_fields() -> void:
	var outcome := _plan_spending(3, 4)

	assert_false(outcome.is_ok)
	assert_eq(outcome.code, ErrorCodes.RECIPE_MISSING_MATERIALS)
	assert_null(outcome as SamplePlan)
