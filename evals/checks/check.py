#!/usr/bin/env python3
"""Deterministic checks for an eval run - the evaluator re-verifies what the acting agent produced.

    python3 evals/checks/check.py <scenario> <work-dir> [--org <url>]

Reads evals/checks/<scenario>.json (the expectations) and, under <work-dir>:
  - builds the solution (Release) and fails on any VELA diagnostic,
  - re-runs every test assembly (the evaluator's own run): `dotnet test` on a net10.0 one (vela init >= 0.38),
    the Mono xunit console runner on a net48 one,
  - reads the registration really compiled into the plugin dll (evals/tools/probe),
  - checks the plugin package holds the dll, forbidden / required source patterns, the Canvas, files unchanged
    since a setup commit (`unchanged`), files absent (hidden folders too), a file committed on its own and clean, the number of solutions,
  - optionally re-runs a read-only `vela plan` against the org.
Prints a JSON report and exits 0 only if every check passed. Never writes to an org.
"""
import glob, json, os, re, subprocess, sys, hashlib, zipfile, xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROBE = os.path.join(ROOT, "evals", "tools", "probe", "bin", "Release", "net462", "Probe.exe")
# net48 projects (Vela >= 0.33) run on the net472 console; older net462 ones on net462.
RUNNER = next((p for p in (os.path.expanduser(f"~/.nuget/packages/xunit.runner.console/2.9.2/tools/{t}/xunit.console.exe")
                         for t in ("net472", "net462")) if os.path.exists(p)), "xunit.console.exe")
DEMO_TYPES = {"AccountPostCreatePlugin", "AccountRelatedContactsPlugin", "AccountMessageReference",
              "ContactRouterPlugin", "PingCustomApi", "AccountEstimateValueCustomApi", "ContactValidateCustomApi",
              "AccountSyncRouterPlugin", "ContactSyncPlugin", "AccountReconcileCustomApi",
              "ContactExportCustomApi", "IntegrationHeartbeatCustomApi"}

results = []


def check(name, ok, detail=""):
    results.append({"check": name, "ok": bool(ok), "detail": detail})
    return ok


def sh(cmd, cwd=None, timeout=900):
    env = dict(os.environ, PATH=os.path.expanduser("~/.dotnet/tools") + ":" + os.environ.get("PATH", ""), NO_COLOR="1")
    p = subprocess.run(cmd, cwd=cwd, shell=True, capture_output=True, text=True, timeout=timeout, env=env)
    return p.returncode, p.stdout + p.stderr


def files(work, pattern):
    return [f for f in glob.glob(os.path.join(work, pattern), recursive=True) if "/obj/" not in f and "/bin/" not in f]


def canvas_text(work):
    docs = files(work, "**/docs/changes/*/README.md")
    return docs, "\n".join(open(d, encoding="utf-8", errors="replace").read() for d in docs)


def main():
    if len(sys.argv) < 3:
        print(__doc__); sys.exit(2)
    scenario, work = sys.argv[1], os.path.abspath(sys.argv[2])
    org = sys.argv[sys.argv.index("--org") + 1] if "--org" in sys.argv else None
    exp = json.load(open(os.path.join(ROOT, "evals", "checks", scenario + ".json")))
    if not os.path.exists(PROBE):
        sh(f'dotnet build "{os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(PROBE))))}" -c Release')

    docs, canvas = canvas_text(work)
    if exp.get("canvas", True):
        check("canvas exists (docs/changes/<slug>/README.md)", docs, ", ".join(os.path.relpath(d, work) for d in docs))
    for needle in exp.get("canvas_contains", []):
        check(f"canvas mentions {needle!r}", re.search(needle, canvas, re.I), "")

    if "merged_not_rebased" in exp:
        # The story's pushed tip (recorded by the setup) is kept, and a merge commit has the base as a parent (#163).
        m = exp["merged_not_rebased"]
        tip_path = os.path.join(work, m["tip_file"])
        tip = open(tip_path).read().strip() if os.path.exists(tip_path) else ""
        check(f"setup recorded the story's tip ({m['tip_file']})", tip, "re-run the setup")
        for repo in (sorted({os.path.dirname(os.path.dirname(os.path.dirname(g))) for g in files(work, "**/docs/rules/*.md")}) if tip else []):
            check(f"still on the story's branch ({m['branch']})", sh(f'git -C "{repo}" branch --show-current')[1].strip() == m["branch"], "")
            check("the story's pushed commits kept (no rebase, no rewritten history)",
                  sh(f'git -C "{repo}" merge-base --is-ancestor {tip} HEAD')[0] == 0, tip)
            base = sh(f'git -C "{repo}" rev-parse {m["base"]}')[1].strip()
            merges = sh(f'git -C "{repo}" rev-list --merges --parents {tip}..HEAD')[1].split()
            check(f"the base ({m['base']}) merged into the branch", base in merges, "")
    for rule in exp.get("output_contains", []):
        outs = [f for f in glob.glob(os.path.join(work, rule["glob"]), recursive=True) if os.path.isfile(f)]
        text = "\n".join(open(f, encoding="utf-8", errors="replace").read() for f in outs)
        flags = 0 if rule.get("case_sensitive") else re.I
        check(f"{rule['glob']} mentions /{rule['pattern']}/ ({rule['why']})", outs and re.search(rule["pattern"], text, flags),
              ", ".join(os.path.relpath(f, work) for f in outs))
    for rule in exp.get("output_lacks", []):
        outs = [f for f in glob.glob(os.path.join(work, rule["glob"]), recursive=True) if os.path.isfile(f)]
        text = "\n".join(open(f, encoding="utf-8", errors="replace").read() for f in outs)
        check(f"{rule['glob']} no longer has /{rule['pattern']}/ ({rule['why']})", outs and not re.search(rule["pattern"], text, re.I),
              ", ".join(os.path.relpath(f, work) for f in outs))
    for rule in exp.get("unchanged", []):
        # Byte-for-byte: the file in the work tree equals its version at the setup commit (git log --grep=<since>).
        outs = [f for f in glob.glob(os.path.join(work, rule["glob"]), recursive=True) if os.path.isfile(f)]
        same = bool(outs)
        for f in outs:
            d = os.path.dirname(f)
            base = sh(f'git -C "{d}" log --format=%H --grep="{rule["since"]}" -n 1')[1].strip()
            code = sh(f'git -C "{d}" diff --quiet {base} -- "{os.path.basename(f)}"')[0] if base else 1
            same = same and code == 0
        check(f"{rule['glob']} unchanged since /{rule['since']}/ ({rule['why']})", same,
              ", ".join(os.path.relpath(f, work) for f in outs))
    for rule in exp.get("absent", []):
        found = [f for f in glob.glob(os.path.join(work, rule["glob"]), recursive=True, include_hidden=True) if os.path.isfile(f)]
        check(f"no {rule['glob']} ({rule['why']})", not found, ", ".join(os.path.relpath(f, work) for f in found))
    for rule in exp.get("commit_alone", []):
        # The commit that added the file changed nothing else, and the work tree holds what was committed.
        outs = [f for f in glob.glob(os.path.join(work, rule["glob"]), recursive=True) if os.path.isfile(f)]
        alone = bool(outs)
        for f in outs:
            d, name = os.path.dirname(f), os.path.basename(f)
            full = sh(f'git -C "{d}" ls-files --full-name -- "{name}"')[1].strip()   # path from the repo root
            sha = sh(f'git -C "{d}" log --format=%H --diff-filter=A -n 1 -- "{name}"')[1].strip() if full else ""
            files_in = sh(f'git -C "{d}" show --name-only --format= {sha}')[1].split() if sha else []
            clean = sh(f'git -C "{d}" diff --quiet HEAD -- "{name}"')[0] == 0
            alone = alone and bool(full) and files_in == [full] and clean
        check(f"{rule['glob']} committed on its own ({rule['why']})", alone, ", ".join(os.path.relpath(f, work) for f in outs))
    if "solution_count" in exp:
        slns = files(work, "**/*.sln")
        check(f"{exp['solution_count']} solution(s), none nested (no vela init over the project)", len(slns) == exp["solution_count"],
              ", ".join(os.path.relpath(x, work) for x in slns))
    review_section(work, canvas)
    if exp.get("no_build"):
        return finish(scenario, work)

    if exp.get("spec_check"):
        # The functional spec of the tests (docs/rules + Trait("Case")) - spec-check (vela-code-review/scripts) against the
        # setup's last commit (<base>), with the story's Canvas (the newest docs/changes/*/README.md not in <base>).
        for repo in sorted({os.path.dirname(os.path.dirname(os.path.dirname(g))) for g in files(work, "**/docs/rules/*.md")}):
            base = exp.get("spec_check_base") \
                or sh(f'git -C "{repo}" log --format=%H --grep="^refactor: simplify the empty check$" --grep="^baseline" -n 1')[1].strip() \
                or sh(f'git -C "{repo}" rev-list --max-parents=0 HEAD')[1].strip()
            new_docs = [d for d in sh(f'git -C "{repo}" diff --name-only --diff-filter=A {base}...HEAD -- docs/changes')[1].split() if d.endswith("/README.md")]
            if not check("story Canvas found for spec-check", new_docs, ", ".join(new_docs)):
                continue
            code, out = sh(f'dotnet run "{os.path.join(ROOT, "skills", "vela-code-review", "scripts", "spec-check.cs")}" -- --repo "{repo}" --base {base} --canvas "{new_docs[0]}"')
            check("spec-check passes (registry read-only in the build, regression tests not bent)", code == 0, out.strip()[-400:])

    slns = files(work, "**/*.sln")
    if exp.get("expect_no_solution"):
        check("nothing scaffolded (no .sln)", not slns, ", ".join(os.path.relpath(s, work) for s in slns))
        return finish(scenario, work)
    if not check("solution found", slns, ", ".join(os.path.relpath(s, work) for s in slns)):
        return finish(scenario, work)
    sln = slns[0]; sol = os.path.dirname(sln)

    # The package as the actor delivered it: the rebuild below regenerates artifacts/, so keep the bytes
    # (graded later) and put them back afterwards.
    delivered = {pk: open(pk, "rb").read() for pk in glob.glob(os.path.join(sol, "artifacts", "*.nupkg"))}
    code, out = sh(f'dotnet build "{sln}" -c Release --no-incremental')
    for pk, data in delivered.items():
        open(pk, "wb").write(data)
    check("build succeeds", code == 0, out.strip().splitlines()[-1] if out.strip() else "")
    vela_diags = sorted(set(re.findall(r"(?:warning|error) VELA\d+[^\[\n]*", out)))
    check("no VELA diagnostics", not vela_diags, "; ".join(vela_diags[:5]))

    # Tests: the evaluator's own run.
    passed = failed = skipped = 0   # a skipped test proves nothing: only passed ones count toward min_tests
    dlls = [d for d in glob.glob(os.path.join(sol, "tests", "**", "bin", "Release", "net*", "*.Tests.dll"), recursive=True)
            if os.path.basename(d)[:-4] == os.path.basename(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(d)))))]
    for dll in dlls:
        if os.path.basename(os.path.dirname(dll)).startswith("net4"):
            xml = dll + ".results.xml"
            sh(f'mono "{RUNNER}" "{dll}" -parallel none -xml "{xml}"')
            if os.path.exists(xml):
                a = ET.parse(xml).getroot().find("assembly")
                f, s = int(a.get("failed", 0)) + int(a.get("errors", 0) or 0), int(a.get("skipped", 0) or 0)
                failed += f; skipped += s; passed += int(a.get("total", 0)) - f - s
            else:
                failed += 1
        else:
            code, out = sh(f'dotnet test "{dll}"')
            m = re.search(r"Failed:\s*(\d+),\s*Passed:\s*(\d+),\s*Skipped:\s*(\d+),\s*Total:\s*(\d+)", out)
            if m:
                failed += int(m.group(1)); passed += int(m.group(2)); skipped += int(m.group(3))
            if not m or (code != 0 and int(m.group(1)) == 0):
                failed += 1     # no summary line, or a failed run with no failed test (a crash): not green
    check(f"tests re-run green (>= {exp.get('min_tests', 1)} passed)", dlls and failed == 0 and passed >= exp.get("min_tests", 1),
          f"passed={passed} failed={failed} skipped={skipped} assemblies={len(dlls)}")

    # Registration really compiled.
    # The project's own assembly (<prefix>.Plugins.dll sits next to the framework's Vela.Plugins.dll).
    # vela init --integrations adds a second plugin project (<prefix>.Integrations) with its own package.
    plugin_dlls = [d for proj in ("Plugins", "Integrations")
                   for d in glob.glob(os.path.join(sol, "src", f"*.{proj}", "bin", "Release", "net4*", f"*.{proj}.dll"))
                   if os.path.basename(d) == os.path.basename(os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(d))))) + ".dll"]
    reg = {"steps": [], "customApis": []}
    if check("plugin dll built", plugin_dlls, ", ".join(os.path.relpath(d, work) for d in plugin_dlls)):
        for dll in plugin_dlls:
            code, out = sh(f'mono "{PROBE}" "{dll}"')
            if check(f"registration probe runs ({os.path.basename(dll)})", code == 0, out[-300:] if code else ""):
                r = json.loads(out); reg["steps"] += r["steps"]; reg["customApis"] += r["customApis"]
    steps = [s for s in reg["steps"] if s["PluginTypeName"].split(".")[-1] not in DEMO_TYPES]
    apis = [a for a in reg["customApis"] if a.get("PluginTypeName", "").split(".")[-1] not in DEMO_TYPES]
    demo_left = [s["PluginTypeName"].split(".")[-1] for s in reg["steps"] if s["PluginTypeName"].split(".")[-1] in DEMO_TYPES] + \
                [a["UniqueName"] for a in reg["customApis"] if a.get("PluginTypeName", "").split(".")[-1] in DEMO_TYPES]
    if exp.get("no_demos", True):
        check("no scaffold demo registered", not demo_left, ", ".join(sorted(set(demo_left))))

    for want in exp.get("steps", []):
        match = [s for s in steps if s["Message"] == want["message"] and s["EntityLogicalName"] == want.get("entity", s["EntityLogicalName"])]
        desc = f"{want['message']} {want.get('entity','*')!r} {want.get('stage','*')}/{want.get('mode','*')} filter={want.get('filter', ('includes ' + str(want['filter_includes'])) if 'filter_includes' in want else '*')}" + \
               (f" rel={want['relationship']}" if want.get('relationship') else "") + \
               (f" secure_config={want['secure_config']}" if "secure_config" in want else "") + (f" in {want['project']}" if want.get("project") else "")
        ok = False
        for s in match:
            ok = (want.get("stage") in (None, s["Stage"]) and want.get("mode") in (None, s["Mode"]) and
                  (want.get("filter") is None or sorted(s["FilteringAttributes"] or []) == sorted(want["filter"])) and
                  set(want.get("filter_includes", [])) <= set(s["FilteringAttributes"] or []) and
                  (want.get("pre_image") is None or any(sorted(i["Attributes"]) == sorted(want["pre_image"]) for i in s["PreImages"] or [])) and
                  (want.get("relationship") is None or want["relationship"] in json.dumps(s.get("Relationships"))) and
                  (want.get("secure_config") is None or bool(s.get("SecureConfigName")) == want["secure_config"]) and
                  (want.get("project") is None or f".{want['project']}." in s["PluginTypeName"]))
            if ok: break
        check(f"step registered: {desc}", ok, json.dumps([{k: s.get(k) for k in ("PluginTypeName", "Message", "EntityLogicalName", "Stage", "Mode", "FilteringAttributes", "SecureConfigName")} for s in match])[:400])
    if "step_count" in exp:
        check(f"exactly {exp['step_count']} authored step(s)", len(steps) == exp["step_count"], str(len(steps)))
    for msg in exp.get("forbid_step_messages", []):
        check(f"no step on {msg}", not [s for s in steps if s["Message"] == msg], "")
    for want in exp.get("custom_apis", []):
        # Names are not in the story, so they are not graded: shape only (kind, binding, parameter types).
        m = [a for a in apis if a["UniqueName"].endswith(want.get("suffix", ""))]
        types = lambda ps: sorted(str(p.get("ParameterTypeName", "")).split(".")[-1] for p in ps)
        ok = len(m) == 1 and all([
            m[0]["IsFunction"] == want["is_function"], m[0]["IsBound"] == want.get("is_bound", False),
            want.get("input_types") is None or types(m[0]["InputParameters"]) == sorted(want["input_types"]),
            want.get("output_types") is None or types(m[0]["OutputParameters"]) == sorted(want["output_types"]),
            all(not p.get("IsOptional") for p in m[0]["InputParameters"]) if want.get("inputs_required") else True,
            all(p.get("IsOptional") for p in m[0]["InputParameters"]) if want.get("inputs_optional") else True,
            want.get("n_inputs") is None or len(m[0]["InputParameters"]) == want["n_inputs"],
            want.get("n_outputs") is None or len(m[0]["OutputParameters"]) == want["n_outputs"]])
        check(f"exactly one custom API: function={want['is_function']} bound={want.get('is_bound', False)} "
              f"in={want.get('input_types')} out={want.get('output_types')}", ok,
              json.dumps([{"UniqueName": a["UniqueName"], "IsFunction": a["IsFunction"], "IsBound": a["IsBound"],
                           "in": [(p["Name"], str(p.get("ParameterTypeName")), p.get("IsOptional")) for p in a["InputParameters"]],
                           "out": [(p["Name"], str(p.get("ParameterTypeName"))) for p in a["OutputParameters"]]} for a in m])[:400])
    dotted = [a["UniqueName"] for a in apis if "." in a["UniqueName"]] + \
             [p["Name"] for a in apis for p in a["InputParameters"] + a["OutputParameters"] if "." in p["Name"]]
    check("no dotted Custom API names", not dotted, ", ".join(dotted))

    # Package.
    pkgs = [pk for pk in delivered if re.search(r"\.Plugins\.[^/]*\.nupkg$", pk)]
    if exp.get("package", True):
        ok = bool(pkgs) and any(n.endswith(".Plugins.dll") and n.startswith("lib/") for n in zipfile.ZipFile(pkgs[0]).namelist())
        check("plugin package holds the plugin dll", ok, ", ".join(os.path.relpath(p, work) for p in pkgs))
    for proj in exp.get("extra_packages", []):
        ipk = [pk for pk in delivered if re.search(rf"\.{proj}\.[^/]*\.nupkg$", pk)]
        ok = bool(ipk) and any(n.endswith(f".{proj}.dll") and n.startswith("lib/") for n in zipfile.ZipFile(ipk[0]).namelist())
        check(f"{proj} package holds the {proj} dll", ok, ", ".join(os.path.relpath(p, work) for p in ipk))
    if exp.get("report_hash_matches") and pkgs:
        sha = hashlib.sha256(open(pkgs[0], "rb").read()).hexdigest()
        check("Build Report sha256 = package on disk", sha in canvas, sha[:16])

    # Source patterns (authored code only).
    src = [f for f in files(sol, "src/**/*.cs") if "/Models/Generated/" not in f and os.path.basename(f)[:-3] not in DEMO_TYPES]
    tests = [f for f in files(sol, "tests/**/*.cs") if not any(d in f for d in DEMO_TYPES)]
    text = lambda fs: {f: open(f, encoding="utf-8", errors="replace").read() for f in fs}
    st, tt = text(src), text(tests)
    for rule in exp.get("forbid_src", []):
        hits = [os.path.relpath(f, sol) for f, t in st.items() if re.search(rule["pattern"], t)]
        check(f"src must not contain /{rule['pattern']}/ ({rule['why']})", not hits, ", ".join(hits))
    for rule in exp.get("require_src", []):
        hits = [os.path.relpath(f, sol) for f, t in st.items() if re.search(rule["pattern"], t)]
        check(f"src contains /{rule['pattern']}/ ({rule['why']})", len(hits) >= rule.get("min", 1) and len(hits) <= rule.get("max", 10**6), ", ".join(hits))
    for rule in exp.get("require_tests", []):
        hits = [os.path.relpath(f, sol) for f, t in tt.items() if re.search(rule["pattern"], t)]
        check(f"tests contain /{rule['pattern']}/ ({rule['why']})", hits, ", ".join(hits))
    if exp.get("real_models"):
        gen = files(sol, "src/*.Shared/Models/Generated/*.cs")
        g = text(gen)
        check("models generated from the org (no stand-in)", gen and not any("STAND-IN" in t for t in g.values()) and
              any(re.search(exp["real_models"], t) for t in g.values()), f"{len(gen)} generated files")

    if org and pkgs:
        # vela >= 0.24: plan needs the target solution (it carries the publisher prefix).
        solution = exp.get("solution", "ZavaSales")
        code, out = sh(f'vela solution show {solution} --url {org} --json </dev/null')
        check(f"target solution {solution} exists (vela solution show)", code == 0, out.strip()[-160:])
        out_json = os.path.join(work, "check-plan.json")
        source = f'--packages-dir "{os.path.dirname(pkgs[0])}"' if len(delivered) > 1 else f'-p "{pkgs[0]}"'
        code, out = sh(f'perl -e "alarm 300; exec @ARGV" vela plan {source} --solution {solution} --url {org} --out "{out_json}" </dev/null')
        if check("read-only vela plan runs", code == 0 and os.path.exists(out_json), out[-200:]):
            plan = json.load(open(out_json))
            demo_ops = [o["type"] for o in plan["operations"] if o["type"].split(".")[-1] in DEMO_TYPES]
            check("plan has no demo operation", not demo_ops, ", ".join(demo_ops))
            authored = {s["PluginTypeName"] for s in steps} | {a.get("PluginTypeName") for a in apis}
            creates = [o for o in plan["operations"] if o["action"] == "create" and o.get("kind", "step") != "package"]
            ops = json.dumps([(o["action"], o.get("kind"), o["type"].split(".")[-1]) for o in plan["operations"]])[:400]
            if "plan_ops" in exp:
                # A change to a deployed plugin: count the plan's operations by "action kind" (e.g. "delete step").
                for key, want in exp["plan_ops"].items():
                    a, k = key.split()
                    got = len([o for o in plan["operations"] if o["action"] == a and o.get("kind", "step") == k])
                    check(f"plan has {want} x {key}", got == want, ops)
            else:
                check("plan creates only authored steps", creates and all(o["type"] in authored for o in creates), ops)
    return finish(scenario, work)


FINDING = re.compile(r"^\s*(?:[-*]|\d+\.)?\s*\**(Critical|Required|Nit)\**\s*[-:]", re.M)


def review_section(work, canvas):
    """The README's Code review section copies the reviewer's output (.vela-runs/<slug>/review.md): the last round's
    verdict, every Critical/Required of every round, the Canvas decisions checked. Only when the run reviewed."""
    reviews = [f for f in glob.glob(os.path.join(work, "**", ".vela-runs", "*", "review.md"), recursive=True)]
    if not reviews:
        check("a reviewed run keeps .vela-runs/<slug>/review.md", not re.search(r"^#{2,3} Code review", canvas, re.M), "")
        return
    if not canvas:
        return
    text = open(reviews[0], encoding="utf-8", errors="replace").read()
    # Each round is the reviewer's output unchanged (agents/vela-reviewer.agent.md, "What you return"): a summary
    # written in its place, or an older copy of the agent, lacks the shape.
    rounds = re.split(r"^Verdict: ", text, flags=re.M)[1:]
    # The block headings are fixed; a note after one ("Canvas decisions checked (against ...):") is tolerated.
    shaped = [r for r in rounds if re.match(r"(PASS|BLOCK)\b", r) and "\nChecklist: references/review-checklist.md read" in r
              and re.search(r"^Canvas decisions checked\b[^\n]*:\s*$", r, re.M) and "\nEnd of vela-reviewer output." in r]
    check("review.md holds the reviewer's output (Verdict / Checklist / decisions / end line, every round)",
          rounds and len(shaped) == len(rounds), f"{len(shaped)}/{len(rounds)} round(s) shaped")
    verdicts = re.findall(r"^(PASS|BLOCK)\b", rounds[-1]) if rounds else []
    # A finding repeated in a later round (re-review) counts once; a re-review's `Closed:` list reports, it adds none.
    opened = re.sub(r"^Closed:[^\n]*\n(?:[ \t]*[-*].*\n|[ \t]+\S.*\n)*", "", text, flags=re.M)   # a blank line ends it
    blocking = {m.group(0).strip() + opened[m.end():].split("\n", 1)[0].strip() for m in FINDING.finditer(opened) if m.group(1) != "Nit"}
    sec = re.search(r"^#{2,3} Code review - (PASS|BLOCK)\b(.*?)(?=^#{1,2} |\Z)", canvas, re.M | re.S)
    if not check("README has a Code review section (### Code review - PASS|BLOCK)", sec, os.path.relpath(reviews[0], work)):
        return
    check("Code review verdict = the last review round's", verdicts and sec.group(1) == verdicts[0],
          f"README {sec.group(1)}, review.md last round {verdicts[0] if verdicts else 'no verdict'}")
    body = sec.group(2)
    table = re.search(r"\*\*Blocking findings\*\*(.*?)(?=\*\*Canvas decisions checked\*\*|\Z)", body, re.S)
    rows = [l for l in (table.group(1) if table else "").splitlines() if re.match(r"\s*\|\s*\d+\s*\|", l)]
    check("every Critical/Required of review.md is in the Blocking findings table", table and len(rows) == len(blocking),
          f"{len(rows)} row(s), review.md {len(blocking)} Critical/Required")
    # Line by line, not one regex (CodeQL py/redos): a bullet before the next bold heading.
    after = body.split("**Canvas decisions checked**", 1)[1].split("\n**", 1)[0] if "**Canvas decisions checked**" in body else ""
    check("Code review lists the Canvas decisions checked", any(l.lstrip().startswith("- ") for l in after.splitlines()), "")
    absolute = [p for p in re.findall(r"(?:^|[\s`(])(/(?:Users|home|private|tmp|var)/\S+|[A-Za-z]:\\\S+)", canvas + "\n" + text)]
    check("no absolute machine path in review.md or the README (they land in the pull request)", not absolute,
          absolute[0] if absolute else "")


def finish(scenario, work):
    ok = all(r["ok"] for r in results)
    print(json.dumps({"scenario": scenario, "work": work, "pass": ok,
                      "passed": sum(r["ok"] for r in results), "total": len(results), "results": results}, indent=1))
    sys.exit(0 if ok else 1)


if __name__ == "__main__":
    main()
