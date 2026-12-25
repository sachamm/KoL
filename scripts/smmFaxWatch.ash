// How completion.fax reads clan chat (#166). visit_url() cannot: KoLmafia drops
// every newchatmessages.php and submitnewchat.php request before sending it and
// returns "" (GenericRequest.shouldIgnore, "Disallow anything to do with
// chat"). What it does offer is chatbotScript: while its own chat is open, it
// calls that script with (sender, message, channel) for every clan message,
// private message and event. Shared by smmCompletion.ash and the hook
// smmFaxChat.ash. Tested offline in tests/ash/smmCompletionTest.ash.
//
// Only the kind of each message is kept, never its words or its sender.
import <smmSweepZones.ash>

string kSmmCChatHook = "smmFaxChat.ash";
string kSmmCChatWasKey = "smm.completion.chatScriptWas"; // chatbotScript before the watch
string kSmmCHeardKey = "_smm.completion.chatHeard";      // kinds heard, "on" first; "" = not watching
string kSmmCChatTest = "smmDaily is watching clan chat for the fax question.";

string smmCChatPlain(string text) {
	string plain = create_matcher("<[^>]*>", text).replace_all("");
	return replace_string(replace_string(replace_string(plain, "&#39;", "'"), "&quot;", "\""), "&amp;", "&").to_string();
}

string smmCChatName(string name) {
	return replace_string(name.to_lower_case(), "_", " ").to_string();
}

// A reply that clearly agrees. Anything else from a clanmate holds the fax.
boolean smmCChatAgrees(string text) {
	return create_matcher("(?i)^\\s*(ok|okay|k|kk|sure|yes|yep|yeah|yup|go|go ahead|go for it|fine|fine by me|np|no problem|no prob|sounds good|all good|of course|ty|thanks)\\s*[.!]*\\s*$", smmCChatPlain(text)).find();
}

// What one message means for the fax. channel is "/clan" and the like, "" for a
// private message to us, "Events" for anything without a sender. A clan line
// KoLmafia could not take apart comes as an event with its channel tag still on.
//   test = our own local test event, echo = our own line (its words may differ:
//   chat effects rewrite them), ok = a clear yes, hold = any other clan
//   message, private, unreadable, event, other
string smmCChatKind(string sender, string text, string channel, string me) {
	string plain = smmCChatPlain(text);
	if (sender == "" || channel == "Events") {
		if (plain.contains_text(kSmmCChatTest)) return "test";
		return channel == "/clan" || plain.contains_text("[clan]") ? "unreadable" : "event";
	}
	boolean mine = smmCChatName(sender) == smmCChatName(me);
	if (channel == "") return mine ? "other" : "private";
	if (channel != "/clan") return "other";
	if (mine) return "echo";
	return smmCChatAgrees(text) ? "ok" : "hold";
}

// The kinds heard so far with one more message; "" stays "" (not watching).
string smmCChatHeard(string heard, string sender, string text, string channel, string me) {
	return heard == "" ? "" : smmCWithEntry(heard, smmCChatKind(sender, text, channel, me));
}

// The hook's work. KoLmafia runs one chat script at a time, so no kind is lost.
void smmCChatHear(string sender, string text, string channel) {
	string heard = get_property(kSmmCHeardKey);
	string more = smmCChatHeard(heard, sender, text, channel, my_name());
	if (more != heard) set_property(kSmmCHeardKey, more);
}

// Why clan chat cannot be read, "" when it can. listed = players KoL lists in
// clan chat, me = whether we are one of them, hooked = the hook's test passed.
string smmCChatBlock(boolean hooked, int listed, boolean me) {
	if (!hooked) return "clan chat could not be read: KoLmafia did not pass a test event to scripts/" + kSmmCChatHook;
	if (listed == 0) return "clan chat could not be read: KoL sent no list of who is in it";
	if (!me) return "clan chat could not be read: KoL does not list this character in it (open KoLmafia's chat and /listen clan)";
	return "";
}

// Why a reply keeps the fax as it is, "" when none does.
string smmCFaxObjection(string heard) {
	if (smmCHasEntry(heard, "unreadable")) return "a clan chat message could not be read";
	if (smmCHasEntry(heard, "private")) return "a private message came in during the minute (see chat)";
	if (smmCHasEntry(heard, "hold")) return "a clanmate said something other than a clear ok (see clan chat)";
	return "";
}

// Whether the fax may change, from the kinds heard since the question: "" when
// our own question was seen and nobody objected; otherwise why not.
string smmCFaxVerdict(string heard) {
	string objection = smmCFaxObjection(heard);
	if (objection != "") return objection;
	return smmCHasEntry(heard, "echo") ? "" : "our question did not show up in clan chat, so nobody could answer it";
}
