// Read-only discovery; eligibility is the Trophy Hut's response, never guessed
// from character statistics. Owned entries follow Mafia's TrophyRequest parser.
record SmmTrophySnapshot {
    boolean ownedValid;
    boolean hutValid;
    string [int] owned;
    boolean [int] available;
};

SmmTrophySnapshot smmTrophyParse(string ownedPage,string hutPage) {
    SmmTrophySnapshot result;
    result.ownedValid=ownedPage.to_lower_case().contains_text("trophies") && !ownedPage.contains_text("name=loginname");
    result.hutValid=hutPage.to_lower_case().contains_text("trophy hut") && !hutPage.contains_text("name=loginname");
    if (result.ownedValid) {
        matcher rows=create_matcher("(?s)<td><img.*?src=[^>]*?(?:cloudfront.net|images.kingdomofloathing.com|/images)/(.+?)\".*?<td[^>]*?>(.+?)<.*?name=public(\\d+)\\s*(checked)?\\s*>",ownedPage);
        while (rows.find()) result.owned[rows.group(3).to_int()]=replace_all(create_matcher("<[^>]*>",rows.group(2)),"");
    }
    if (result.hutValid) {
        matcher links=create_matcher("(?i)whichtrophy=(\\d+)",hutPage);
        while (links.find()) if (links.group(1).to_int()>0) result.available[links.group(1).to_int()]=true;
        matcher inputs=create_matcher("(?i)name=[\"']?whichtrophy[\"']?\\s+value=[\"']?(\\d+)",hutPage);
        while (inputs.find()) if (inputs.group(1).to_int()>0) result.available[inputs.group(1).to_int()]=true;
    }
    return result;
}
