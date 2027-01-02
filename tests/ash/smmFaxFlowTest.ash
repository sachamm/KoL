// The real fax task bodies, with no game actions, GUI or elapsed wall time.
import <smmFaxFlowUnderTest.ash>

int checks;
int failures;
void check(boolean ok, string what) {
	checks += 1;
	if (!ok) { failures += 1; print("FAIL " + what + " got" + trace, "red"); }
}
void fresh(string heard, string answer) {
	clear(smmDTestProps);
	smmDSet("chatbotScript", "prior.ash");
	trace = "";
	elapsed = 0;
	listed = true;
	loseChatDuringPrompt = false;
	approval = "yes";
	replies = heard;
	cancellation = answer;
}
void main() {
	smmDTestMode = true;
	fresh("on|echo", "");
	headlessRun = true;
	testStart();
	testFinish();
	check(trace == "" && smmDGet(kSmmCFaxAllowedKey) == "", "headless runs never ask or consume the decision");
	headlessRun = false;
	foreach answer in $strings[no, timeout] {
		fresh("on|echo", "");
		approval = answer;
		testStart();
		testFinish();
		check(trace == " approve", answer + " never starts chat");
	}
	fresh("on|echo|ok", "");
	testStart();
	check(trace == " approve clan fetch@72 announce" && smmDGet(kSmmCFaxKey) == "", "fetch before leaving phase zero, fight still pending");
	check(smmDGet("chatbotScript") == "prior.ash", "chat restored before other tasks");
	testFinish();
	check(trace == " approve clan fetch@72 announce fight " + wanted, "fight held copy without a second request");

	foreach kind in $strings[hold, private, unreadable] {
		foreach answer in $strings[yes, no, timeout] {
			fresh("on|echo|" + kind, answer);
			testStart();
			string expected = " approve clan cancel@72" + (answer == "no" ? " fetch@72 announce" : "");
			check(trace == expected && smmDGet("chatbotScript") == "prior.ash", kind + " cancellation answer " + answer);
		}
	}
	fresh("on|echo|hold|private", "no");
	testFinish();
	check(trace == " approve clan cancel@72 fetch@72 announce fight " + wanted, "standalone asks once for all replies and fights");
	fresh("on|echo", "");
	testStart();
	smmDSet("photocopyMonster", "");
	testFinish();
	check(trace == " approve clan fetch@72 announce", "no replay if the copy vanished");
	fresh("on|hold", "no");
	testStart();
	check(trace == " approve clan" && smmDGet(kSmmCFaxKey) == "held back", "no override without an echo");
	fresh("on|echo|private", "no");
	listed = false;
	testStart();
	check(trace == " approve clan" && smmDGet(kSmmCFaxKey) == "held back", "no override after losing chat");
	fresh("on|echo|hold", "no");
	loseChatDuringPrompt = true;
	testStart();
	check(trace == " approve clan cancel@72" && smmDGet(kSmmCFaxKey) == "held back", "losing chat during the dialog blocks a switch even on No");
	fresh("on|echo", "");
	smmCChatWatchOn();
	approval = "no";
	testStart();
	check(smmDGet("chatbotScript") == "prior.ash", "a decline restores a stale chat hook before phase five");
	if (failures == 0) print("PASS smmFaxFlowTest: " + checks + " checks");
	else print("FAILED smmFaxFlowTest: " + failures + " of " + checks);
}
