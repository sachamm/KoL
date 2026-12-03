script "basty";
notify TQuilla;
since r26135;

import <bastille.ash>;
import <relay/BastilleRelay.ash>;

string __basty_version = "0.9";

/**
Win Bastille Battalion (BB) for some definition of "win".

"basty help" in the CLI for help or just "basty win" for default behaviour

Utilizes code for BB written by Ezandora

@author Sacha Mallais (TQuilla #2771003)
*/

int gkBastilleWinThreshold = 1900;

int bastyThreshold(string configured) {
	if (!create_matcher("^[1-9][0-9]{0,8}$", configured).find()) return gkBastilleWinThreshold;
	return configured.to_int();
}

boolean bastyLockScore(int cheese, int threshold, int games, boolean offered) {
	return offered && (cheese > threshold || games >= 5);
}

string bastyNormalize(string arguments) {
	return replace_all(create_matcher("^\\s+|\\s+$", arguments.to_lower_case()), "");
}

boolean bastyArgumentsValid(string arguments) {
	arguments = bastyNormalize(arguments);
	return arguments=="" || arguments=="win" || arguments=="help" || arguments=="version" || arguments=="threshold"
		|| create_matcher("^threshold\\s+[1-9][0-9]{0,8}$", arguments).find();
}

void printHelp() {
	print_html("<h2>basty</h2>");
	print_html("<br>Plays up to five Bastille Battalion games, locking a score above your threshold (default 1900), or the final game when offered. Does not compare the leaderboard.</br>");
	print_html("<h3>Commands:</h3>");
	print_html("<br/><strong style=\"color:blue;\">win</strong>: just do 'basty win' from the CLI to 'win' Bastille Battalion!");
	print_html("<strong style=\"color:blue;\">threshold <i>&lt;number&gt;</i></strong>: with no number, shows the threshold; a positive integer sets smm.basty.threshold without playing.");
}



boolean playBastille() {
	if (item_amount($item[Bastille Battalion control rig])<1 || get_property("_bastilleLockedInScore").to_int()>0
		|| get_property("_bastilleGames").to_int()>=5 || current_round()>0 || (handling_choice() && last_choice()!=1313)) return false;
	// use the item
	visit_url("/inv_use.php?pwd&which=3&whichitem=9928", true, false);

	int totalCheeseGained = 0;
	CheeseDataEntry [int] cheese_data;
	file_to_map("Bastille Cheese Data.txt", cheese_data);

	buffer pageText = runBastilleChoice(1313, 5);

	int breakout = 100;
	while (breakout > 0) {
		breakout -= 1;
		totalCheeseGained = get_property("_bastilleCheese").to_int();
		BastilleStateParse(pageText, false);
		if (__bastille_state.current_choice_adventure_id == 1313) {
			break;
		} else if (__bastille_state.current_choice_adventure_id == 1314) { // Main screen
			pageText = runBastilleChoice(__bastille_state.current_choice_adventure_id, 3); //look for cheese
			continue;
		} else if (__bastille_state.current_choice_adventure_id == 1319) { // Cheese
			string [int][int] buttons = pageText.group_string("<input  class=button type=submit value=\"(.*?)\">");
			int choiceWithTheMost = 0;
			int mostCheese = 0;
			int wishingWellOption = 0;
			foreach key in buttons {
				string button_text = buttons[key][1];
				float cheese_gained = calculateAverageCheeseGained(cheese_data, button_text);
				//print("option '" + button_text + "' gets " + cheese_gained + "cheese.");
				if (button_text == "Use the wishing well")
					wishingWellOption = key + 1;
				if (cheese_gained > mostCheese) {
					mostCheese = cheese_gained;
					choiceWithTheMost = key + 1;
				}
			}
			if (mostCheese <= 100 && wishingWellOption > 0 && totalCheeseGained >= 10) {
				choiceWithTheMost = wishingWellOption;
				print("USING WISHING WELL", "blue");
			}
			//print("choosing option " + choiceWithTheMost + ", which gets " + mostCheese + " cheese.");
			pageText = runBastilleChoice(__bastille_state.current_choice_adventure_id, choiceWithTheMost);
		} else if (__bastille_state.current_choice_adventure_id == 1315) { //Castle versus castle:
			//pageText = runBastilleChoice(__bastille_state.current_choice_adventure_id, random(3) + 1); //random fight choice
			pageText = runBastilleChoice(__bastille_state.current_choice_adventure_id, 2);
		} else if (__bastille_state.current_choice_adventure_id == 1316) {
			//GAME OVER
			print("GRAND TOTAL CHEESE: " + totalCheeseGained, "blue");
			if (bastyLockScore(totalCheeseGained, bastyThreshold(get_property("smm.basty.threshold")), to_int(get_property("_bastilleGames")), pageText.contains_text("Lock in your score"))) {
				print("locking in score", "red");
				pageText = runBastilleChoice(__bastille_state.current_choice_adventure_id, 1); //lock in score
				return get_property("_bastilleLockedInScore").to_int()>0;
			} else {// if (!pageText.contains_text("Lock in your score"))
				pageText = runBastilleChoice(__bastille_state.current_choice_adventure_id, 3); //stop playing
				return false;
			}
		} else {// we don't know what's going on
			abort("should never get here!");
		}

		totalCheeseGained = get_property("_bastilleCheese").to_int();
		print("total cheese: " + totalCheeseGained, "blue");
	}

	// we shouldn't get here
	print("playBastille: unexpected end", "red");
	return false;
}

void doBastille() {
	int bastilleGamesPlayed = to_int(get_property("_bastilleGames"));
	string epoch = today_to_string()+":"+my_ascensions();
	while (bastilleGamesPlayed < 5) {
		if (epoch != today_to_string()+":"+my_ascensions()) return;
		if (playBastille()) return;
		int after = to_int(get_property("_bastilleGames"));
		if (after<=bastilleGamesPlayed) {
			print("Bastille made no game-counter progress; stopping.", "orange");
			return;
		}
		bastilleGamesPlayed = after;
	}
}



void main(string arguments) {
	arguments = bastyNormalize(arguments);
	if (!bastyArgumentsValid(arguments)) {
		print("Unknown or invalid Bastille command. No games started.", "red");
		printHelp();
		return;
	}

	if (arguments == "version") {
		print("basty v" + __basty_version);
		return;
	} else if (arguments == "help") {
		printHelp();
		return;
	} else if (arguments.starts_with("threshold")) {
		string [int] argv = split_string(arguments, "\\s+");
		if (count(argv)==2) set_property("smm.basty.threshold", argv[1]);
		print("Bastille locks above "+bastyThreshold(get_property("smm.basty.threshold"))+" cheese, or the last game when offered.");
		return;
	}

	doBastille();
}



