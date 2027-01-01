#:package Microsoft.CodeAnalysis.CSharp@4.14.0
// spec-check - guard the functional spec of the tests (vela-agentic).
//
//   dotnet run <vela-code-review skill>/scripts/spec-check.cs -- --base <ref> --canvas docs/changes/<slug>/README.md [--repo .]
//
// Compares the story (fork point of <base>...HEAD) in a Vela project and fails (exit 1) when:
//   1. a rule section in docs/rules/*.md changed or was added but its id is not declared in the Canvas `rules:`;
//   2. a rule section was deleted while the Canvas does not declare it `retire`;
//   3. docs/rules/ changed in a commit made after the build started (a commit touching src/ or tests/), unless the
//      Canvas `amendments:` lists it as `{id: <RULE>/<case> | <RULE>, review: <round>}` (a review-driven amendment):
//      a case id covers that case, a rule id the rule's own text (not its cases); every entry names its review
//      round, which `.vela-runs/<slug>/review.md` must hold when that file exists. A merge of the base into the branch
//      counts only what its resolution changed; the story's own rule renumbered there because the base took its id
//      is `{id: <NEW>, was: <OLD>}` - <OLD> held at the tip of <base>, the text unchanged but for the id; a rule changed
//      by the human's decision (two stories' rules contradicting) is `{id: <RULE>/<case> | <RULE>, by: human}`;
//   4. an existing test (a method carrying [Trait("Case", "<RULE>/<case>")] at the fork point) was modified or deleted
//      while <RULE> is not `change` / `retire` in the Canvas;
//   5. a test cites a case the registry does not contain, or a new test cites none (every test proves a case);
//   6. tests/ or docs/rules/ hold uncommitted changes (the check reads history - commit first);
//   7. a rule id or an ADR number is used twice at HEAD, or one the story adds is already taken at the tip of <base>
//      (a duplicate already on the base is printed as a NOTE: not this story's)
//      (`git fetch` first and pass the latest base; merge it into the branch and renumber this story's);
//   8. an ADR the story adds or changes lacks a valid frontmatter: `date`, `decision-makers`, `applies-to` (scoped |
//      all), `tables` (each a table with a docs/rules file or a generated model) and `areas` (from the closed list);
//      a scoped ADR names at least one table or area; `date` (YYYY-MM-DD, MADR: last updated) changes with the ADR (agents open only the ADRs whose scope touches the story).
// Only for projects with a docs/rules/ registry (none: nothing to check, exit 0). A rule's trace lines
// (`Implementation:` / `Tests:`) are not spec. Test bodies are compared as syntax (whitespace and comments ignored);
// harness plumbing - the trigger, stage and mode calls of Vela.Plugins' step API, read from the Vela.Plugins.dll
// the project references - does not make a test "modified". Read-only: runs git, writes nothing.
// Exit: 0 clean, 1 violations, 2 cannot check (bad base, Vela.Plugins not restored).
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.IO;
using System.Linq;
using System.Reflection.Metadata;
using System.Reflection.PortableExecutable;
using System.Text.RegularExpressions;
using Microsoft.CodeAnalysis;
using Microsoft.CodeAnalysis.CSharp;
using Microsoft.CodeAnalysis.CSharp.Syntax;

string Arg(string name, string? fallback = null)
{
    int i = Array.IndexOf(args, name);
    if (i >= 0 && i + 1 < args.Length) return args[i + 1];
    if (fallback != null) return fallback;
    Console.WriteLine($"spec-check: {name} <value> is required");
    Environment.Exit(2);
    return "";
}

string repo = Arg("--repo", "."), baseRef = Arg("--base"), canvasPath = Arg("--canvas");
var fails = new List<string>();
string gitDir = repo;   // becomes the repository root below: a project may sit below it

string Git(params string[] a)
{
    var psi = new ProcessStartInfo("git") { RedirectStandardOutput = true, RedirectStandardError = true,
        StandardOutputEncoding = System.Text.Encoding.UTF8, StandardErrorEncoding = System.Text.Encoding.UTF8 };   // git prints UTF-8 (Windows)
    psi.ArgumentList.Add("-C"); psi.ArgumentList.Add(gitDir);
    psi.ArgumentList.Add("-c"); psi.ArgumentList.Add("core.quotePath=false");   // paths raw, as --show-prefix prints them
    foreach (var x in a) psi.ArgumentList.Add(x);
    using var p = Process.Start(psi)!;
    string o = p.StandardOutput.ReadToEnd(); p.StandardError.ReadToEnd(); p.WaitForExit();
    return p.ExitCode == 0 ? o : "";
}
string[] Lines(string s) => s.Split('\n', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries);
string Show(string rev, string file) => Git("show", $"{rev}:{file}");

bool IsRules(string f) => Regex.IsMatch(f, @"(^|/)docs/rules/[^/]+\.md$");

if (Git("rev-parse", "--verify", "--quiet", baseRef + "^{commit}") == "")
{
    Console.WriteLine($"spec-check: base '{baseRef}' is not a commit in {repo} - nothing was checked");
    return 2;
}
// Paths from the repository root (git show <rev>:<path> reads them so), kept to the project's folder.
string prefix = Git("rev-parse", "--show-prefix").Trim();
string top = Git("rev-parse", "--show-toplevel").Trim();
if (top != "") gitDir = top;
string[] Mine(string s) => Lines(s).Where(f => f.StartsWith(prefix)).ToArray();
string[] headFiles = Mine(Git("ls-tree", "-r", "--full-tree", "--name-only", "HEAD"));
if (!headFiles.Any(IsRules))
{
    Console.WriteLine("spec-check: no docs/rules/ registry in this project - nothing to check");
    return 0;
}
string fork = Git("merge-base", baseRef, "HEAD").Trim();

// --- Canvas declarations --------------------------------------------------------------------------------------
if (!File.Exists(Path.Combine(repo, canvasPath)))
{
    Console.WriteLine($"spec-check: Canvas {canvasPath} not found");
    return 2;
}
string canvas = File.ReadAllText(Path.Combine(repo, canvasPath));
// Read in the front matter only (none: no amendments). Inline list, or a block list where a `# comment` may follow
// the key and comment or blank lines may sit between the items; comments are dropped before the entries are read
// (a commented-out entry is not an amendment).
var front = Regex.Match(canvas, @"\A---\r?\n(.*?)\r?\n---", RegexOptions.Singleline);
// Comments dropped - a # inside a double-quoted value is text ("issue #267"), not a comment.
string fmText = front.Success
    ? Regex.Replace(front.Groups[1].Value, @"(?m)(""(?:[^""\\\n]|\\.)*"")|(^|[ \t])#.*$", m => m.Groups[1].Success ? m.Value : "")
    : "";
// `rules:` from the front matter only (the body may quote a declaration, e.g. a review finding copied verbatim);
// one id declared twice with two different changes is a Canvas error.
var declared = new Dictionary<string, string>();
foreach (Match m in Regex.Matches(fmText, @"\{\s*id:\s*([A-Z]+-\d+)\s*,\s*change:\s*(add|change|retire|tests)\s*\}"))
{
    string id = m.Groups[1].Value, ch = m.Groups[2].Value;
    if (declared.TryGetValue(id, out var prev) && prev != ch)
        fails.Add($"{canvasPath}: rule {id} is declared twice in rules: ({prev}, {ch}) - keep one");
    declared[id] = ch;
}
var am = Regex.Match(fmText,
    @"^amendments:[ \t]*(?:(\[[^\]]*\])|(?:#[^\n]*)?((?:\r?\n(?:[ \t]*[-#].*|[ \t]*(?=\r?\n)))+))", RegexOptions.Multiline);
// Each amendment: {id: ACC-001/C3 | ACC-001, review: <round>}, or {id: <NEW>, was: <OLD>} for a renumber. Anything else
// in the list is refused.
// The human's answers: the `decisions:` entries only, each {by: human, what: "<quoted, \" allowed>"} - a flow list
// (one line or several) or a block list (indented or not) whose item IS the mapping; text in a scalar never counts.
const string Quoted = @"""(?:[^""\\]|\\.)*""";
var dm = Regex.Match(fmText, $@"^decisions:[ \t]*(?:(\[(?:[^\]""]|{Quoted})*\])|((?:\r?\n(?:[ \t]*-.*|[ \t]+.*|[ \t]*(?=\r?\n)))*))", RegexOptions.Multiline);
// Flow: the mappings that are items themselves (a quoted string, '...' or "...", is skipped whole). Block: the items at
// the list's own indentation (deeper lines are a scalar's or a nested value's text).
string blockList = dm.Groups[2].Value;
string itemIndent = Regex.Match(blockList, @"(?m)^([ \t]*)-").Groups[1].Value;
var decisionMaps = dm.Groups[1].Success
    ? Regex.Matches(dm.Groups[1].Value, $@"'(?:[^']|'')*'|{Quoted}|(\{{(?:[^{{}}""]|{Quoted})*\}})")
        .Where(m => m.Groups[1].Success).Select(m => m.Groups[1].Value)
    : Regex.Matches(blockList, $@"(?m)^{Regex.Escape(itemIndent)}-[ \t]*(\{{(?:[^{{}}""\n]|{Quoted})*\}})[ \t]*\r?$").Select(m => m.Groups[1].Value);
var humanAnswers = decisionMaps.Select(m => Regex.Match(m, $@"^\{{\s*by:\s*human\s*,\s*what:\s*({Quoted})\s*\}}$"))
    .Where(m => m.Success).Select(m => m.Groups[1].Value).ToList();
var amendUnits = new HashSet<string>();
var reviewUnits = new HashSet<string>();   // the review-driven ones
var renames = new Dictionary<string, string>();   // {id: NEW, was: OLD}: the story's rule renumbered after a merge of the base
if (am.Success)
{
    string body = Regex.Replace(am.Groups[1].Success ? am.Groups[1].Value.Trim()[1..^1] : am.Groups[2].Value, @"#.*", "");
    var entries = Regex.Matches(body, @"\{[^}]*\}").Select(m => m.Value).ToList();
    string rest = Regex.Replace(body, @"\{[^}]*\}", "");
    if (Regex.IsMatch(rest, @"[A-Za-z0-9]"))
        fails.Add($"{canvasPath}: an `amendments:` entry is not {{id: <RULE>/<case> | <RULE>, review: <round>}} - an amendment " +
                  "is review-driven: name the case or rule it changes and the review round that asked for it");
    string runReview = Path.Combine(repo, ".vela-runs", Path.GetFileName(Path.GetDirectoryName(canvasPath) ?? ""), "review.md");
    string? review = File.Exists(runReview) ? File.ReadAllText(runReview) : null;
    foreach (var e in entries)
    {
        var rn = Regex.Match(e, @"^\{\s*id:\s*([A-Z]+-\d+)\s*,\s*was:\s*([A-Z]+-\d+)\s*\}$");
        if (rn.Success)
        {
            if (renames.ContainsKey(rn.Groups[1].Value)) fails.Add($"{canvasPath}: {rn.Groups[1].Value} is renumbered twice in amendments: - keep one");
            renames[rn.Groups[1].Value] = rn.Groups[2].Value; continue;
        }
        var hu = Regex.Match(e, @"^\{\s*id:\s*([A-Z]+-\d+(?:/C\d+)?)\s*,\s*by:\s*human\s*\}$");
        if (hu.Success)   // a human's decision (a contradiction resolved): their answer is in decisions:, naming the rule
        {
            string rid = hu.Groups[1].Value.Split('/')[0];
            if (!humanAnswers.Any(a => Regex.IsMatch(a, $@"\b{Regex.Escape(rid)}\b")))
                fails.Add($"{canvasPath}: amendment {e} has no human answer behind it - a `decisions:` entry {{by: human, what: \"...\"}} naming {rid}");
            amendUnits.Add(hu.Groups[1].Value); continue;
        }
        var m = Regex.Match(e, @"^\{\s*id:\s*([A-Z]+-\d+(?:/C\d+)?)\s*,\s*review:\s*(\d+)\s*\}$");
        if (!m.Success) { fails.Add($"{canvasPath}: amendment {e} is not {{id: <RULE>/<case> | <RULE>, review: <round>}}, {{id: <NEW>, was: <OLD>}} or {{id: <RULE>/<case> | <RULE>, by: human}}"); continue; }
        amendUnits.Add(m.Groups[1].Value); reviewUnits.Add(m.Groups[1].Value);
        if (review != null && !Regex.IsMatch(review, $@"^##\s+Round\s+{m.Groups[2].Value}\b", RegexOptions.Multiline))
            fails.Add($"{canvasPath}: amendment {m.Groups[1].Value} cites review round {m.Groups[2].Value}, which {runReview} does not hold");
    }
}
var amended = amendUnits.Select(u => u.Split('/')[0]).ToHashSet();

// --- Registry ---------------------------------------------------------------------------------------------------
var trace = new Regex(@"^\s*(Implementation|Tests):.*$", RegexOptions.Multiline);
// Every section of a rule id, duplicates included (a merge that kept both sides holds the id twice).
List<string> AllSections(string text, string rid)
{
    var o = new List<string>();
    foreach (var part in Regex.Split(text, @"(?m)^(?=###\s+[A-Z]+-\d+\b|# )"))
        if (Regex.IsMatch(part, $@"^###\s+{Regex.Escape(rid)}\b")) o.Add(Sections(part).GetValueOrDefault(rid) ?? "");
    return o;
}
Dictionary<string, string> Sections(string text)
{
    var o = new Dictionary<string, string>(); string? cur = null; var buf = new List<string>();
    void Flush() { if (cur != null) o[cur] = Regex.Replace(trace.Replace(string.Join("\n", buf), ""), @"\s+", " ").Trim(); }
    foreach (var line in text.Split('\n'))
    {
        var m = Regex.Match(line, @"^###\s+([A-Z]+-\d+)\b");
        if (m.Success) { Flush(); cur = m.Groups[1].Value; buf = [line]; }
        else if (line.StartsWith("# ") && cur != null) { Flush(); cur = null; buf = []; }
        else if (cur != null) buf.Add(line);
    }
    Flush();
    return o;
}
// A rule's units: each case line (ACC-001/C2) and the rule's own text (ACC-001), trace lines aside.
Dictionary<string, string> Units(string text)
{
    var o = new Dictionary<string, string>();
    foreach (var (rid, _) in Sections(text)) o[rid] = "";
    string? cur = null;
    foreach (var raw in text.Split('\n'))
    {
        var h = Regex.Match(raw, @"^###\s+([A-Z]+-\d+)\b");
        if (h.Success) { cur = h.Groups[1].Value; o[cur] = raw.Trim(); continue; }
        if (raw.StartsWith("# ")) { cur = null; continue; }
        if (cur == null || trace.IsMatch(raw)) continue;
        var c = Regex.Match(raw, @"^\s*-\s*([A-Z]+-\d+/C\d+)\b");
        if (c.Success) o[c.Groups[1].Value] = Regex.Replace(raw, @"\s+", " ").Trim();
        else o[cur] = o[cur] + " " + Regex.Replace(raw, @"\s+", " ").Trim();
    }
    return o;
}
HashSet<string> ChangedUnits(string before, string after)
{
    var b = Units(before); var a = Units(after);
    return b.Keys.Union(a.Keys).Where(k => b.GetValueOrDefault(k)?.Trim() != a.GetValueOrDefault(k)?.Trim()).ToHashSet();
}
HashSet<string> ChangedIds(string before, string after)
{
    var b = Sections(before); var a = Sections(after);
    return b.Keys.Union(a.Keys).Where(k => b.GetValueOrDefault(k) != a.GetValueOrDefault(k)).ToHashSet();
}

string[] changed = Mine(Git("diff", "--name-only", $"{baseRef}...HEAD"));

// 1-2. registry sections
foreach (var f in changed.Where(IsRules))
{
    var before = Sections(Show(fork, f)); var after = Sections(Show("HEAD", f));
    foreach (var (rid, txt) in before)
    {
        if (!after.ContainsKey(rid))
        { if (declared.GetValueOrDefault(rid) != "retire") fails.Add($"{f}: rule {rid} was deleted but is not declared `retire` in the Canvas rules:"); }
        else if (after[rid] != txt && !amended.Contains(rid) && declared.GetValueOrDefault(rid) is null or "tests")
            fails.Add($"{f}: rule {rid} changed but is not declared in the Canvas rules:" +
                (declared.ContainsKey(rid) ? " (`tests` rewires its tests only)" : ""));
    }
    foreach (var rid in after.Keys.Where(k => !before.ContainsKey(k) && !declared.ContainsKey(k)))
        fails.Add($"{f}: rule {rid} added but is not declared in the Canvas rules:");
}

// 3. registry edited after the build started
// A rule renumbered by {id: NEW, was: OLD}: OLD held at the tip of the base (it took the id), NEW the story's text.
var baseSections = Mine(Git("ls-tree", "-r", "--full-tree", "--name-only", baseRef)).Where(IsRules)
    .SelectMany(x => Sections(Show(baseRef, x))).GroupBy(kv => kv.Key).ToDictionary(g => g.Key, g => g.First().Value);
foreach (var (nw, old) in renames)
    if (!baseSections.ContainsKey(old))
        fails.Add($"{canvasPath}: amendment {{id: {nw}, was: {old}}} - the base does not hold {old}: renumber only an id the base took");
foreach (var u in reviewUnits.Where(u => renames.ContainsValue(u.Split('/')[0])))
    fails.Add($"{canvasPath}: amendment {u} names the id the base took - name it by the story's new id");
string Renamed(string text, string from, string to) => Regex.Replace(text, $@"\b{Regex.Escape(from)}\b", to);
string[] Names(string a, string b) => Mine(Git("diff", "--name-only", a, b));
// Commits that contain the base tip: there OLD is the base's rule; before them, OLD is the story's own (now NEW).
var merged = Lines(Git("rev-list", "--ancestry-path", $"{baseRef}..HEAD")).ToHashSet();
var renumbered = new HashSet<string>();
string Follow(string r)
{
    for (int i = 0; i <= renames.Count; i++)
    {
        var next = renames.FirstOrDefault(kv => kv.Value == r && !renumbered.Contains(kv.Key)).Key;
        if (next == null) break;
        r = next;
    }
    return r;
}
bool started = false;
foreach (var c in Lines(Git("rev-list", "--reverse", $"{baseRef}..HEAD")))
{
    var parents = Lines(Git("rev-list", "--parents", "-n", "1", c)).FirstOrDefault()?.Split(' ').Skip(1).ToArray() ?? [];
    bool merge = parents.Length > 1;
    // What this commit changed: for a merge, only what its resolution changed (a file, a unit, that differs from
    // every parent) - the base's own changes neither start the build nor count as edits.
    var files = merge
        ? parents.Select(p => Names(p, c).ToHashSet()).Aggregate((a, b) => { a.IntersectWith(b); return a; }).ToArray()
        : Mine(Git("show", "--name-only", "--format=", c));
    var ids = files.Where(IsRules).SelectMany(x => merge
        ? parents.Select(p => ChangedUnits(Show(p, x), Show(c, x))).Aggregate((a, b) => { a.IntersectWith(b); return a; })
        : ChangedUnits(Show(c + "^", x), Show(c, x))).ToHashSet();
    foreach (var (nw, old) in renames)
    {
        // The renumber: the commit where NEW appears. Before the build started it is design work, not checked.
        var x = files.Where(IsRules).FirstOrDefault(f => Sections(Show(c, f)).ContainsKey(nw) && !Sections(Show(parents[0], f)).ContainsKey(nw));
        if (x == null || renumbered.Contains(nw)) continue;
        renumbered.Add(nw);
        if (!started) continue;
        string? now = Sections(Show(c, x)).GetValueOrDefault(nw);
        if (now == null || !AllSections(Show(parents[0], x), old).Any(w => Renamed(w, old, nw) == now))
            fails.Add($"commit {c[..8]}: rule {nw} is not {old} renumbered (its text changed with its id) - a renumber changes the id only");
        ids.RemoveWhere(u => u.Split('/')[0] == nw);
        if (Sections(Show(c, x)).GetValueOrDefault(old) == baseSections.GetValueOrDefault(old))   // the base's OLD left as merged
            ids.RemoveWhere(u => u.Split('/')[0] == old);
    }
    // The story's own rule before its renumber(s): named by its final id, following a chain (ACC-002 -> 003 -> 004)
    // whatever the order of the `{id, was}` entries.
    if (!merged.Contains(c))
        ids = ids.Select(u => { string r = u.Split('/')[0]; return Follow(r) + u[r.Length..]; }).ToHashSet();
    ids.ExceptWith(amendUnits);
    if (started && ids.Count > 0)
        fails.Add($"commit {c[..8]} edits rule(s) {string.Join(", ", ids.Order())} after the build started without an " +
                  "`amendments:` entry in the Canvas (spec is read-only in the build; a renumber after merging the base is " +
                  "{id: <NEW>, was: <OLD>}, a human's decision {id: <RULE>/<case> | <RULE>, by: human})");
    if (files.Any(x => Regex.IsMatch(x, @"(^|/)(src|tests)/"))) started = true;
}

// 4-5. tests
var plumbing = Plumbing();
if (plumbing == null)
{
    foreach (var x in fails) Console.WriteLine("FAIL  " + x);
    return 2;
}
var cases = headFiles.Where(IsRules).SelectMany(f => Regex.Matches(Show("HEAD", f), @"\b[A-Z]+-\d+/C\d+\b").Select(m => m.Value)).ToHashSet();
var forkFiles = Mine(Git("ls-tree", "-r", "--full-tree", "--name-only", fork)).ToHashSet();
foreach (var f in changed.Where(x => x.EndsWith(".cs") && Regex.IsMatch(x, @"(^|/)tests/")))
{
    var before = Tests(forkFiles.Contains(f) ? Show(fork, f) : "");
    var after = Tests(Show("HEAD", f));
    foreach (var (key, (cs, body)) in before)
        foreach (var cse in cs)
        {
            string rid = cse.Split('/')[0];
            if (declared.GetValueOrDefault(rid) is "change" or "retire") continue;
            if (declared.GetValueOrDefault(rid) == "tests")   // rewired (e.g. to PluginPipeline): each case still proven
            {
                if (!after.Values.Any(a => a.Cases.Contains(cse)))
                    fails.Add($"{f}: case {cse} is no longer cited by a test after rewiring {rid}");
                continue;
            }
            if (!after.TryGetValue(key, out var now))
                fails.Add($"{f}: regression test {key.Method} ({cse}) deleted, but {rid} is not changed/retired by the story");
            else if (now.Body != body)
                fails.Add($"{f}: regression test {key.Method} ({cse}) modified, but {rid} is not changed/retired by the story");
        }
    foreach (var (key, (cs, _)) in after)
    {
        foreach (var cse in cs.Where(x => !cases.Contains(x)))
            fails.Add($"{f}: test {key.Method} cites case {cse}, which the registry does not contain");
        if (!before.ContainsKey(key) && cs.Count == 0)
            fails.Add($"{f}: new test {key.Method} has no [Trait(\"Case\", ...)] id - every test proves a registry case");
    }
}

// 6. uncommitted spec / test edits would escape the history-based checks above
// -z: NUL-separated, never quoted (a space in a folder name); a rename or copy is followed by its origin path.
var st = Git("status", "--porcelain", "-z").Split('\0');
for (int i = 0; i < st.Length; i++)
{
    if (st[i].Length <= 3) continue;
    var paths = new List<string> { st[i][3..] };
    if ((st[i][0] is 'R' or 'C' || st[i][1] is 'R' or 'C') && i + 1 < st.Length) paths.Add(st[++i]);   // origin of a rename/copy (index or worktree)
    foreach (var path in paths.Where(p => p.StartsWith(prefix) && Regex.IsMatch(p, @"(^|/)(tests|docs/rules)/")))
        fails.Add($"{path}: uncommitted change - commit before spec-check (it reads history)");
}

// 7. ids unique: twice at HEAD, or added by the story while the tip of <base> already has it (nothing is merged)
// A duplicate already on the base came from two merged stories: noted, not this story's to fail or fix.
var dupHead = new List<string>(); var dupFork = new List<string>(); var notes = new List<string>();
var head = IdsAt("HEAD", dupHead); var atFork = IdsAt(fork, dupFork); var tip = IdsAt(baseRef, []);
string Key(string msg) => msg[..msg.IndexOf(" is used twice")];
foreach (var d in dupHead)
    if (dupFork.Any(f => Key(f) == Key(d))) notes.Add($"{Key(d)} is used twice on the base already (not this story's) - report it, renumber it in a separate change");
    else fails.Add(d);
foreach (var key in head.Keys.Except(atFork.Keys).Order())
    if (tip.TryGetValue(key, out var where))
        fails.Add($"{key} added by this story is already taken on {baseRef} ({where}) - merge the base into the branch and renumber this story's " +
                  "(after the build started: {id: <NEW>, was: <OLD>} in amendments:)");

// 8. an ADR the story adds or changes carries a valid scope (older ADRs without one are opened every time - not failed)
string[] areas = ["security", "messages", "data-access", "integrations", "registration", "testing", "deployment"];
var tables = headFiles.Where(IsRules).Select(Path.GetFileNameWithoutExtension).OfType<string>()
    .Concat(Regex.Matches(Git("grep", "-h", "-E", "EntityLogicalName(Value)? *= *\"", "HEAD", "--", ":(glob)" + Regex.Replace(prefix, @"[\[\]*?\\]", @"\$0") + "**/*.cs"), "EntityLogicalName(?:Value)? *= *\"([a-z0-9_]+)\"")
        .Select(m => m.Groups[1].Value))
    .ToHashSet();
foreach (var f in changed.Where(x => Regex.IsMatch(x, @"(^|/)docs/adr/\d{4}-[^/]*\.md$")))
{
    string text = Show("HEAD", f);
    if (text.Length == 0) continue;   // deleted
    var fm = Regex.Match(text, @"\A---\r?\n(.*?)\r?\n---", RegexOptions.Singleline);
    if (!fm.Success) { fails.Add($"{f}: an ADR this story adds or changes needs its frontmatter (date, decision-makers, applies-to, tables, areas)"); continue; }
    string? Field(string k) { var m = Regex.Match(fm.Groups[1].Value, $@"^{k}:[ \t]*(.*?)[ \t]*(#.*)?$", RegexOptions.Multiline); return m.Success ? m.Groups[1].Value : null; }
    List<string>? List(string k) => Field(k) is string v && Regex.Match(v, @"^\[(.*)\]$") is { Success: true } l
        ? l.Groups[1].Value.Split(',', StringSplitOptions.RemoveEmptyEntries | StringSplitOptions.TrimEntries).ToList() : null;
    var bad = new List<string>();
    string? date = Field("date"), before = Regex.Match(Show(fork, f), @"^date:[ \t]*(\S+)", RegexOptions.Multiline) is { Success: true } d ? d.Groups[1].Value : null;
    if (date == null || !Regex.IsMatch(date, @"^\d{4}-\d{2}-\d{2}$")) bad.Add("`date: YYYY-MM-DD` missing");
    else if (before == date) bad.Add("`date` unchanged - an ADR this story changes takes the date of the change");
    if (List("decision-makers") is not { Count: > 0 }) bad.Add("`decision-makers: [...]` missing or empty");
    string? applies = Field("applies-to");
    if (applies is not ("scoped" or "all")) bad.Add("`applies-to` must be scoped or all");
    var t = List("tables"); var a = List("areas");
    if (t == null) bad.Add("`tables: [...]` missing ([] when none)");
    if (a == null) bad.Add("`areas: [...]` missing ([] when none)");
    foreach (var x in t ?? []) if (!tables.Contains(x)) bad.Add($"table `{x}` has no docs/rules file and no generated model");
    foreach (var x in a ?? []) if (!areas.Contains(x)) bad.Add($"area `{x}` is not one of {string.Join(", ", areas)}");
    if (applies == "scoped" && t is { Count: 0 } && a is { Count: 0 }) bad.Add("a scoped ADR names at least one table or area");
    foreach (var b in bad) fails.Add($"{f}: {b}");
}

foreach (var x in notes) Console.WriteLine("NOTE  " + x);
foreach (var x in fails) Console.WriteLine("FAIL  " + x);
Console.WriteLine($"spec-check: {fails.Count} failure(s)");
return fails.Count > 0 ? 1 : 0;

// --- helpers ----------------------------------------------------------------------------------------------------

Dictionary<string, string> IdsAt(string rev, List<string> dup)
{
    var seen = new Dictionary<string, string>();
    foreach (var f in Mine(Git("ls-tree", "-r", "--full-tree", "--name-only", rev)))
    {
        var adr = Regex.Match(f, @"(^|/)docs/adr/(\d{4})-[^/]*\.md$");
        if (!adr.Success && !IsRules(f)) continue;
        var ids = adr.Success ? [adr.Groups[2].Value]
            : Regex.Matches(Show(rev, f), @"^###\s+([A-Z]+-\d+)\b", RegexOptions.Multiline).Select(m => m.Groups[1].Value).ToList();
        foreach (var i in ids)
        {
            string key = (adr.Success ? "ADR " : "rule ") + i;
            if (seen.TryGetValue(key, out var first)) dup.Add($"{key} is used twice at {rev} ({first}, {f}) - renumber the newer story's");
            else seen[key] = f;
        }
    }
    return seen;
}

// {(class, method): (case ids, normalized body)} for xUnit tests ([Fact]/[Theory]); class-level Case traits apply
// to every test of the class. The body is its tokens without trivia, with the plumbing calls removed.
Dictionary<(string Class, string Method), (List<string> Cases, string Body)> Tests(string source)
{
    var o = new Dictionary<(string, string), (List<string>, string)>();
    if (source.Length == 0) return o;
    var root = CSharpSyntaxTree.ParseText(source).GetRoot();
    foreach (var m in root.DescendantNodes().OfType<MethodDeclarationSyntax>())
    {
        if (!m.AttributeLists.SelectMany(l => l.Attributes).Any(a => Regex.IsMatch(Name(a), @"(Fact|Theory)$"))) continue;
        var cls = m.Ancestors().OfType<TypeDeclarationSyntax>().ToList();
        var attrs = m.AttributeLists.Concat(cls.SelectMany(c => c.AttributeLists)).SelectMany(l => l.Attributes);
        var cs = attrs.Where(a => Name(a) == "Trait" && a.ArgumentList?.Arguments.Count == 2 && Literal(a, 0) == "Case")
                      .Select(a => Literal(a, 1)).OfType<string>().ToList();
        SyntaxNode? body = (SyntaxNode?)m.Body ?? m.ExpressionBody;
        string norm = body == null ? "" : string.Concat(new StripPlumbing(plumbing!).Visit(body).DescendantTokens().Select(t => t.Text));
        o[(string.Join(".", cls.Select(c => c.Identifier.Text).Reverse()), m.Identifier.Text)] = (cs, norm);
    }
    return o;
}
static string Name(AttributeSyntax a) => Regex.Replace(a.Name.ToString().Split('.').Last(), "Attribute$", "");
static string? Literal(AttributeSyntax a, int i) =>
    a.ArgumentList!.Arguments[i].Expression is LiteralExpressionSyntax l ? l.Token.ValueText : null;

// The plumbing: method names of Vela.Plugins' step API that pick the trigger (IStepTrigger<T>, On...), the stage
// (I*Stages<T>) or the mode (I*Mode<T>) - read from the Vela.Plugins.dll the project references, never a copied list.
HashSet<string>? Plumbing()
{
    var refs = headFiles.Where(f => f.EndsWith(".csproj"))
        .Select(f => Regex.Match(Show("HEAD", f), @"Include=""Vela\.Plugins""\s+Version=""([^""]+)""")).Where(m => m.Success)
        .Select(m => m.Groups[1].Value).Distinct().ToList();
    string packages = Environment.GetEnvironmentVariable("NUGET_PACKAGES")
        ?? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.UserProfile), ".nuget", "packages");
    string? dll = refs.Select(v => Path.Combine(packages, "vela.plugins", v, "lib")).Where(Directory.Exists)
        .SelectMany(d => Directory.GetFiles(d, "Vela.Plugins.dll", SearchOption.AllDirectories)).FirstOrDefault();
    if (dll == null)
    {
        Console.WriteLine($"spec-check: Vela.Plugins {string.Join("/", refs)} not found under {packages} - restore the project (dotnet build) first");
        return null;
    }
    using var pe = new PEReader(File.OpenRead(dll));
    var md = pe.GetMetadataReader();
    var names = new HashSet<string>();
    foreach (var th in md.TypeDefinitions)
    {
        var t = md.GetTypeDefinition(th);
        if (md.GetString(t.Namespace) != "Vela.Steps") continue;
        string tn = Regex.Replace(md.GetString(t.Name), @"`\d+$", "");
        if (!(tn == "IStepTrigger" || Regex.IsMatch(tn, @"^I\w*Stages$") || Regex.IsMatch(tn, @"^I\w*Mode$"))) continue;
        foreach (var mh in t.GetMethods())
        {
            var m = md.GetMethodDefinition(mh);
            if ((m.Attributes & System.Reflection.MethodAttributes.Public) != 0) names.Add(md.GetString(m.Name));
        }
    }
    if (args.Contains("--list-plumbing")) Console.WriteLine($"plumbing ({Path.GetFileName(Path.GetDirectoryName(Path.GetDirectoryName(Path.GetDirectoryName(dll))))}): {string.Join(" ", names.Order())}");
    return names;
}

// Removes `.Name(...)` / `.Name<T>(...)` from a call chain when Name is a plumbing method.
sealed class StripPlumbing(HashSet<string> names) : CSharpSyntaxRewriter
{
    public override SyntaxNode? VisitInvocationExpression(InvocationExpressionSyntax node) =>
        node.Expression is MemberAccessExpressionSyntax ma && names.Contains(ma.Name.Identifier.Text)
            ? Visit(ma.Expression)
            : base.VisitInvocationExpression(node);
}
