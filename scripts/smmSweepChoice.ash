// choiceAdventureScript while completion.locket adventures (#166). KoLmafia
// calls it for every choice before it looks at choiceAdventure<n>. It answers
// only what KoLmafia cannot, and does nothing outside the sweep.
import <smmSweepZones.ash>

void main(int choice, string page) {
	smmCAnswerChoice(choice, page);
}
