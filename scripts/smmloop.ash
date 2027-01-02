script "smmloop";

// 1-day looping orchestrator. See docs/looping.md.
//
//   smmloop status | check          read-only readiness, karma, stock, stash & fence report
//   smmloop plan | dry [stage]      dry-run preview of leg1 -> ascend -> path -> leg2
//   smmloop run [leg1|ascend|path|leg2]   run the authorized loop stage(s)

import <smmLoopCore.ash>

void main(string command) {
	smmLoopCommand(command);
}
