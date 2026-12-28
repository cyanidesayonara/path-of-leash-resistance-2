extends TestCase
## End-of-walk ResultsCard and toggleable ControlsLegend (backlog 40).


func test_results_card_formats_stars_quips_and_visibility() -> void:
	check_eq(ResultsCard.format_stars(3), "* * *", "three stars")
	check_eq(ResultsCard.format_stars(1), "* - -", "one star")
	check_eq(ResultsCard.format_stars(0), "- - -", "zero stars")
	check(ResultsCard.quip_for(false, 0).contains("phone"), "failed quip mentions phone")
	check(ResultsCard.quip_for(true, 3).contains("Best walk"), "three-star quip")
	var card := ResultsCard.new()
	check(not card.visible, "hidden initially")
	card.show_result(true, "Around the Neighborhood", 3, 6, 6, 0, 3)
	check(card.shown and card.visible, "visible after show_result")
	card.hide_card()
	check(not card.shown and not card.visible, "hides cleanly")
	card.free()


func test_controls_legend_toggles() -> void:
	var leg := ControlsLegend.new()
	check(leg.visible, "visible by default")
	check(not leg.toggle(), "toggle hides")
	check(leg.toggle(), "toggle shows again")
	leg.free()
