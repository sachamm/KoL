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

// Outfit name -> tattoo image, for outfits whose image is a plain <name>.gif.
string [string] smmTattooOutfits(string [string] images) {
    string [string] outfits;
    foreach name, file in images {
        matcher image=create_matcher("^([a-zA-Z0-9_]+)\\.gif$",file);
        if (name!="" && image.find() && image.group(1)!="none") outfits[name]=image.group(1).to_lower_case();
    }
    return outfits;
}

// From KoLmafia's own outfit functions, never file_to_array("data/outfits.txt"):
// that returns 0 lines when KoLmafia runs in a folder reached through a
// junction, as the live install does (#689).
string [string] smmTattooOutfits() {
    string [string] images;
    foreach id, name in all_normal_outfits() images[name]=outfit_tattoo(name);
    return smmTattooOutfits(images);
}

// "" when the map can be used. An empty map means nothing could be read, not
// that no outfit tattoo is missing.
string smmTattooOutfitsProblem(string [string] outfits) {
    return count(outfits)>0 ? "" : "KoLmafia's outfit list is unreadable: missing outfit tattoos are unknown.";
}

boolean smmTattooOutfitOwned(string name, int [item] held) {
    item [int] pieces=outfit_pieces(name);
    if (count(pieces)==0) return false;
    int [item] required;
    foreach i, it in pieces required[it]+=1;
    foreach it, quantity in required if (it==$item[none] || held[it]<quantity) return false;
    return true;
}

// Wearable pieces already in inventory or equipped.
int [item] smmTattooPiecesHeld(string name) {
    int [item] held; // no mall, storage pulls, folding, or implicit sourcing
    foreach i, it in outfit_pieces(name) if (it!=$item[none] && can_equip(it)) held[it]=item_amount(it)+equipped_amount(it);
    return held;
}

boolean smmTattooOutfitOwned(string name) { return smmTattooOutfitOwned(name,smmTattooPiecesHeld(name)); }

// Outfits to claim: tattoo not unlocked yet and every piece held.
string [string] smmTattooClaims(string [string] outfits, boolean [string] unlocked, int [item] held) {
    string [string] claims;
    foreach name, image in outfits if (!(unlocked contains image) && smmTattooOutfitOwned(name,held)) claims[name]=image;
    return claims;
}

string [string] smmTattooClaims(string [string] outfits, boolean [string] unlocked) {
    int [item] held;
    foreach name in outfits foreach it, quantity in smmTattooPiecesHeld(name) held[it]=quantity;
    return smmTattooClaims(outfits,unlocked,held);
}
