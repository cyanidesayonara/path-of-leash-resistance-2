extends TestCase
## The playtest card over the game folds once it has been read: at 1280x720
## it stood over the human.


func test_a_read_card_folds_and_opens_again() -> void:
	var panel := FeelCardPanel.new()
	panel.show_card("Do: this.", "The card: F1")
	check(panel.shown().contains("Do: this."), "whole at first")
	panel._process(FeelCardPanel.READ_FOR + 0.1)
	check_eq(panel.shown(), "The card: F1", "folded once read")
	panel.fold(false)
	check(panel.shown().contains("Do: this."), "opened again")
	panel._process(1.0)
	check(panel.shown().contains("Do: this."), "for another read")
	panel.free()


func test_a_card_without_a_short_line_stays() -> void:
	var panel := FeelCardPanel.new()
	panel.show_card("Do: this.")
	panel._process(FeelCardPanel.READ_FOR * 2.0)
	check(panel.shown().contains("Do: this."), "it stays")
	panel.free()
