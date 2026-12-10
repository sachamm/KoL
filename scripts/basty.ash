script "basty";
notify TQuilla;
since r26135;

import <bastille.ash>;
import <relay/BastilleRelay.ash>;
import <smmResourcePlanner.ash>; // smmGameDate()

string __basty_version = "1.0";

/**
Win Bastille Battalion (BB) for some definition of "win".

"basty help" in the CLI for help or just "basty win" for default behaviour

Utilizes code for BB written by Ezandora

@author Sacha Mallais (TQuilla #2771003)
*/

int gkBastilleWinThreshold = -1;

int bastyThreshold(string configured) {
	if (!create_matcher("^-?[1-9][0-9]{0,8}$", configured).find()) return gkBastilleWinThreshold;
	return configured.to_int();
}

boolean bastyLockScore(int cheese, int threshold, int games, boolean offered) {
	return offered && threshold>1 && (cheese > threshold || games >= 5);
}

boolean bastyLockScore(int cheese, int threshold, int games, boolean offered, int leader, boolean known) {
	if (threshold>1) return bastyLockScore(cheese,threshold,games,offered);
	if (!offered || !known || leader<0 || cheese<0 || threshold==0) return false;
	if (threshold==1) return cheese>leader || games>=5;
	return cheese>leader && (threshold==-1 || cheese>=-threshold);
}

record BastyLeaderboard {
	boolean valid;
	int highScore;
	string [int] player;
	int [int] cheese;
};

string bastyPlainText(string html) {
	return replace_all(create_matcher("^\\s+|\\s+$",entity_decode(replace_all(create_matcher("(?s)<[^>]*>",html),""))),"");
}

BastyLeaderboard bastyLeaderboard(string page) {
	BastyLeaderboard board; board.highScore=-1;
	int start=page.to_lower_case().index_of("cheesemasters:");
	if (start<0) return board;
	// The first table after this heading is today. Yesterday is a separate
	// table and can have a higher score; never take a maximum over the page.
	matcher table=create_matcher("(?is)<table\\b[^>]*>(.*?)</table>",substring(page,start));
	if (!table.find()) return board;
	matcher rows=create_matcher("(?is)<tr\\b[^>]*>(.*?)</tr>",table.group(1));
	boolean header;
	int high;
	while (rows.find()) {
		string [int,int] cells=group_string(rows.group(1),"(?is)<td\\b[^>]*>(.*?)</td>");
		if (count(cells)!=3) return board;
		string name=bastyPlainText(cells[0][1]);
		string score=bastyPlainText(cells[2][1]);
		if (!header && name=="Player" && score=="Cheese") { header=true; continue; }
		if (!header || name=="") return board;
		matcher amount=create_matcher("^([0-9][0-9,]*) curds?$",score);
		if (!amount.find()) return board;
		string digits=replace_string(amount.group(1),",","");
		if (digits.length()>9) return board;
		int cheese=digits.to_int();
		int index=count(board.player);
		board.player[index]=name; board.cheese[index]=cheese;
		high=max(high,cheese);
	}
	board.valid=header;
	if (header) board.highScore=high;
	return board;
}

BastyLeaderboard bastyReadLeaderboard() {
	BastyLeaderboard board; board.highScore=-1;
	if (item_amount($item[Bastille Battalion control rig])<1 || current_round()>0 || (handling_choice() && last_choice()!=1313)) return board;
	int games=get_property("_bastilleGames").to_int();
	int turns=total_turns_played(); int adventures=my_adventures();
	try {
		string setup=visit_url("inv_use.php?pwd&which=3&whichitem=9928",true,false);
		if (handling_choice() && last_choice()==1313 && replace_string(setup,"&amp;","&").contains_text("whichchoice=1313&option=6"))
			board=bastyLeaderboard(run_choice(6));
	} finally {
		if (handling_choice() && last_choice()==1313) run_choice(8);
	}
	if (total_turns_played()!=turns || my_adventures()!=adventures || get_property("_bastilleGames").to_int()!=games)
		abort("Bastille leaderboard inspection changed a resource counter.");
	if (current_round()>0 || handling_choice()) abort("Bastille leaderboard inspection left an unfinished encounter.");
	return board;
}

void bastyListLeaderboard() {
	BastyLeaderboard board=bastyReadLeaderboard();
	if (!board.valid) { print("Bastille's current leaderboard could not be read; no games started.","orange"); return; }
	print("Today's Bastille high score: "+board.highScore+" cheese", "blue");
	foreach i, name in board.player print((i+1)+". "+name+": "+board.cheese[i]+" cheese");
}

string bastyNormalize(string arguments) {
	return replace_all(create_matcher("^\\s+|\\s+$", arguments.to_lower_case()), "");
}

boolean bastyArgumentsValid(string arguments) {
	arguments = bastyNormalize(arguments);
	return arguments=="" || arguments=="win" || arguments=="help" || arguments=="version" || arguments=="threshold" || arguments=="list"
		|| create_matcher("^threshold\\s+-?[1-9][0-9]{0,8}$", arguments).find();
}

void printHelp() {
	print_html("<h2>basty</h2>");
	print_html("<br>Plays up to five Bastille Battalion games. By default, reads today's leaderboard before each game and locks only a score that beats it.</br>");
	print_html("<h3>Commands:</h3>");
	print_html("<br/><strong style=\"color:blue;\">win</strong>: just do 'basty win' from the CLI to 'win' Bastille Battalion!");
	print_html("<strong style=\"color:blue;\">list</strong>: reads today's high scores without playing.");
	print_html("<strong style=\"color:blue;\">threshold <i>&lt;number&gt;</i></strong>: shows or sets smm.basty.threshold without playing. -1 (default): beat today's high score. Below -1: also reach the absolute threshold. 1: beat the high score or lock the final game. Above 1: exceed a fixed threshold or lock the final game. An unreadable leaderboard stops automatic modes before a game.");
}



boolean playBastille() {
	if (item_amount($item[Bastille Battalion control rig])<1 || get_property("_bastilleLockedInScore").to_int()>0
		|| get_property("_bastilleGames").to_int()>=5 || current_round()>0 || (handling_choice() && last_choice()!=1313)) return false;
	int threshold=bastyThreshold(get_property("smm.basty.threshold"));
	BastyLeaderboard board;
	if (threshold<=1) {
		board=bastyReadLeaderboard();
		if (!board.valid) { print("Cannot read today's Bastille leaderboard; no game started.","orange"); return false; }
		print("Bastille score to beat: "+board.highScore+" cheese", "blue");
	}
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
			if (bastyLockScore(totalCheeseGained, threshold, to_int(get_property("_bastilleGames")), pageText.contains_text("Lock in your score"),board.highScore,board.valid)) {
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
	string epoch = smmGameDate()+":"+my_ascensions();
	while (bastilleGamesPlayed < 5) {
		if (epoch != smmGameDate()+":"+my_ascensions()) return;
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
	} else if (arguments == "list") {
		bastyListLeaderboard();
		return;
	} else if (arguments.starts_with("threshold")) {
		string [int] argv = split_string(arguments, "\\s+");
		if (count(argv)==2) set_property("smm.basty.threshold", argv[1]);
		print("Bastille threshold mode: "+bastyThreshold(get_property("smm.basty.threshold"))+" (basty help describes the modes).");
		return;
	}

	doBastille();
}



