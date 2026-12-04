// Stable image identifiers from av-snapshot's tattoo register. Native item
// and shop data supply acquisition costs; image names are not item images.
import <smmUtils.ash>

boolean smmCTattooPageValid(string page) {
    string lower=page.to_lower_case();
    return lower.contains_text("change your tattoo") && lower.contains_text("these are the tattoos you have unlocked:");
}

boolean [string] smmCTattoos(string page) {
    boolean [string] tattoos;
    if (!smmCTattooPageValid(page)) return tattoos;
    int start=page.to_lower_case().index_of("these are the tattoos you have unlocked:");
    matcher images=create_matcher("(?i)<img\\b[^>]*\\bsrc\\s*=\\s*[\"']?(?:https?://[^/\"' >]+)?/?otherimages/sigils/([a-z0-9_]+)\\.gif",page.substring(start));
    while (images.find()) tattoos[images.group(1).to_lower_case()]=true;
    return tattoos;
}

string [item] smmTattooKits() {
    string [item] kits;
    kits[$item[Spacegate Initiative tattoo unit]]="sgtat";
    kits[$item[FantasyRealm tattoo kit]]="frtat";
    kits[$item[Bastille Battalion tattoo kit]]="bbatttat";
    kits[$item[Party Tattoo&trade; gift certificate]]="partytat";
    kits[$item[Guzzlr tattoo kit]]="guzzlrtat2";
    kits[$item[super-heated leaf]]="al_tat";
    kits[$item[jolly roger tattoo kit]]="tstat";
    kits[$item[virtual cybertattoo]]="cybertat";
    kits[$item[bear tattoo]]="beartat";
    kits[$item[bull tattoo]]="bulltat";
    return kits;
}

boolean smmTattooMissing(item kit,string page) {
    string image=smmTattooKits()[kit];
    return image!="" && smmCTattooPageValid(page) && !smmCTattoos(page)[image];
}
