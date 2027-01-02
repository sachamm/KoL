// Game boundary for smmFaxFlowTest. The production functions are extracted
// by smmdaily-tests.sh, with preferences redirected to smmDTestProps.
import <smmDailyTasks.ash>

string trace;
string replies;
string approval;
string cancellation;
int elapsed;
boolean listed;
boolean loseChatDuringPrompt;
monster wanted = $monster[spooky vampire];

boolean headlessRun;
boolean faxHeadless() { return headlessRun; }
monster faxTargetNow(boolean report) { return wanted; }
monster faxTarget(boolean [monster] missing, string task) { return wanted; }
boolean [monster] faxLocket() { boolean [monster] have; have[$monster[fluffy bunny]] = true; return have; }
void faxTower() {}
void faxNote(string stage, string outcome, int players, boolean me) {}
string faxReady() { smmCChatWatchOn(); return ""; }
boolean [string] faxMembers() { boolean [string] players; if (listed) players["me"] = true; return players; }
boolean faxPresent(boolean [string] players) { return players contains "me"; }

boolean faxPrompt(string prompt, boolean fallback) {
	boolean cancel = prompt.starts_with("Cancel the fax switch?");
	trace += cancel ? " cancel@" + elapsed : " approve";
	if (cancel && loseChatDuringPrompt) listed = false;
	string answer = cancel ? cancellation : approval;
	return answer == "timeout" ? fallback : answer == "yes";
}
void faxChat(string message) {
	if (message.starts_with("Hi all")) {
		trace += " clan";
		smmDSet(kSmmCHeardKey, replies);
	} else trace += " announce";
}
void faxWait(int seconds) { elapsed += seconds; }
boolean faxCommand(string command) {
	if (command != "chat") trace += " " + command;
	return true;
}
int faxAmount(item it) { return smmDGet("photocopyMonster") == "" ? 0 : 1; }
boolean faxFetch(monster target) {
	trace += " fetch@" + elapsed;
	smmDSet("photocopyMonster", target.to_string());
	return true;
}
void faxFight(monster foe, int held) { trace += " fight " + foe; }
