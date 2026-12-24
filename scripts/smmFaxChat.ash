// chatbotScript while completion.fax waits for the clan's answer (#166).
// KoLmafia calls it for every chat message. It notes what kind of message came,
// sends nothing, and does nothing outside that wait.
import <smmFaxWatch.ash>

void main(string sender, string message, string channel) {
	smmCChatHear(sender, message, channel);
}
