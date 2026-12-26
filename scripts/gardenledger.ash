// The garden ledger's commands (docs/slot-plans/garden.md section 9, #594).
//
//   gardenledger report [days]           section 9's acceptance over the last days (default 14, ending yesterday)
//   gardenledger baseline [first] [last] rows from the session logs of those days (default 20261123 to 20261223; with only a first day, to yesterday)
//   gardenledger day <yyyyMMdd>          one day's row from its session log, printed, not written
//
// close.report writes today's row; this reads and fills the same file.
import <smmGardenLedger.ash>

void main(string args) {
    matcher edges=create_matcher("^\\s+|\\s+$",args.to_lower_case());
    string [int] words=split_string(edges.replace_all(""),"\\s+");
    // Dates may be written yyyyMMdd or yyyy-MM-dd.
    if (words[0]=="baseline" || words[0]=="day") foreach i, word in words if (i>0) {
        words[i]=word.replace_string("-","");
        if (!create_matcher("^[0-9]{8}$",words[i]).find()) abort("Not a date: "+word+" (use yyyyMMdd).");
    }
    string command=count(words)>0 ? words[0] : "report";
    string today=smmGameDate();
    switch (command) {
    case "":
    case "report":
        int days=count(words)>1 && words[1].to_int()>0 ? words[1].to_int() : 14;
        string last=smmGardenLedgerShift(today,-1);
        foreach i, line in smmGardenLedgerReport(smmGardenLedgerLoad(),smmGardenLedgerShift(last,1-days),last) print(line);
        print("In all: "+smmGardenStakeText()+".");
        return;
    case "baseline":
        string first=count(words)>1 ? words[1] : "20261123";
        string end=count(words)>2 ? words[2] : count(words)>1 ? smmGardenLedgerShift(today,-1) : "20261223";
        if (first>end) abort("The first day "+first+" is after the last day "+end+".");
        print("gardenledger: "+smmGardenLedgerBaseline(smmGardenLedgerPlayer(),first,end)+" baseline rows written to "+smmGardenLedgerFile()+".","blue");
        foreach i, line in smmGardenLedgerReport(smmGardenLedgerLoad(),first,end) print(line);
        return;
    case "day":
        if (count(words)<2) abort("Use gardenledger day <yyyyMMdd>.");
        string [int] shop=get_shop_log();
        foreach key, value in smmGardenLedgerDay(smmGardenLedgerPlayer(),words[1],shop,"preview",false) print(key+" = "+value);
        return;
    }
    abort("Use gardenledger report [days] | baseline [first] [last] | day <yyyyMMdd>");
}
