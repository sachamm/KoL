import <smmUtils.ash>
// A pay phone for the tests: KoLmafia keeps no character properties while logged
// out, so KoLUtils reads rufusTestState once rufusCallTestAction is set. Page
// texts and property changes follow KoLmafia's own Rufus fixtures (#604).
int rufusFakeCalls;
int rufusFakeChoice;
boolean rufusFakeNoLodestone; // Rufus's answer to a finished quest gives no lodestone

string rufusFakeCall(int choice) {
	rufusFakeCalls += 1;
	rufusFakeChoice = choice;
	if (rufusTestState["questRufus"] == "step1") {
		if (rufusFakeNoLodestone) return "nothing happens";
		rufusTestState["questRufus"] = "unstarted";
		rufusTestState["rufusQuestType"] = "";
		rufusTestState["rufusQuestTarget"] = "";
		rufusTestState["Rufus's shadow lodestone"] = "1";
		return "You acquire an item: <b>Rufus's shadow lodestone</b>";
	}
	rufusTestState["questRufus"] = "started";
	rufusTestState["rufusQuestType"] = choice == 1 ? "entity" : choice == 2 ? "artifact" : "items";
	rufusTestState["rufusQuestTarget"] = choice == 1 ? "shadow spire" : choice == 2 ? "shadow bucket" : "shadow brick";
	return rufusQuestResponse(choice) + ".<p>\"Okay, good, thanks.\"";
}

void rufusFakeStart(string stage, string type) {
	clear(rufusTestState);
	rufusCallTestAction = "rufusFakeCall";
	rufusFakeCalls = 0;
	rufusFakeChoice = 0;
	rufusFakeNoLodestone = false;
	rufusTestState["questRufus"] = stage;
	rufusTestState["rufusQuestType"] = type;
	rufusTestState["rufusQuestTarget"] = type == "" ? "" : type == "entity" ? "shadow spire" : "shadow bucket";
	rufusTestState["closed-circuit pay phone"] = "1";
}

void rufusFakeEnd() {
	rufusCallTestAction = "";
	clear(rufusTestState);
}
