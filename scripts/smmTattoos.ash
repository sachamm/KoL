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

string [string] smmTattooOutfits(string [int] lines) {
    string [string] outfits;
    foreach i, line in lines {
        string [int] fields=line.split_string("\t");
        if (count(fields)<4 || !fields[0].is_integer() || fields[0].to_int()<=0 || fields[1]=="") continue;
        matcher image=create_matcher("^([a-zA-Z0-9_]+)\\.gif$",fields[2]);
        if (image.find() && image.group(1)!="none") outfits[fields[1]]=image.group(1).to_lower_case();
    }
    return outfits;
}

string [string] smmTattooOutfits() { return smmTattooOutfits(file_to_array("data/outfits.txt")); }

boolean smmTattooOutfitOwned(string name) {
    item [int] pieces=outfit_pieces(name);
    if (count(pieces)==0) return false;
    int [item] required;
    foreach i, it in pieces required[it]+=1;
    foreach it, quantity in required
        if (it==$item[none] || !can_equip(it) || item_amount(it)+equipped_amount(it)<quantity) return false;
    return true; // no mall, storage pulls, folding, or implicit sourcing
}
