#!/usr/bin/env bash
# docs/DESIGN.md: the token block is valid JSON and obeys its own rules (4 px grid, every material has a solid fallback,
# blur budget set, blur never animated). Also reports (INFO) QML radius literals outside the token set.
cd "$(dirname "$0")/.." || exit 1
py=$(command -v python3 || command -v python) || { echo "skip: no python"; exit 0; }
"$py" -I - <<'EOF' || exit 1
import json, re, sys
s = open("docs/DESIGN.md", encoding="utf-8").read()
m = re.search(r"```json\n(.*?)\n```", s, re.S)
if not m:
    sys.exit("FAIL: no json token block in docs/DESIGN.md")
t = json.loads(m.group(1))
bad = []
if t["grid"] != 4: bad.append("grid must be 4")
bad += ["spacing %s is not a multiple of 4" % v for v in t["spacing"] if v % t["grid"]]
for name, mat in t["material"].items():
    if "solid" not in mat: bad.append("material %s has no solid fallback" % name)
    if not 0 < mat["opacity"] <= 1: bad.append("material %s opacity out of range" % name)
    if mat["blur"] and mat["opacity"] >= 1: bad.append("material %s blurs but is opaque" % name)
if t["maxBlurredSurfaces"] > 3: bad.append("blur budget above 3")
if t["motion"]["animateBlur"]: bad.append("blur must never be animated")
if sum(1 for m_ in t["material"].values() if m_["blur"]) > t["maxBlurredSurfaces"]: bad.append("more blurred materials than the budget")
if t["contrastMinOnGlass"] < 3.0: bad.append("contrast below 3:1")
if bad:
    print("\n".join("FAIL: " + b for b in bad)); sys.exit(1)
print("ok: DESIGN.md tokens are consistent")
EOF
allowed=" $("$py" -I -c 'import json,re;t=json.loads(re.search(r"```json\n(.*?)\n```",open("docs/DESIGN.md",encoding="utf-8").read(),re.S).group(1));print(" ".join(str(v) for v in t["radius"].values()))') "
n=0
allowed="$allowed 5 1.5 " # indicator dots and bars are half their size (radius 5 on 10 px, 1.5 on 3 px): not tokens
while read -r r; do [[ $allowed == *" $r "* ]] || n=$((n + 1)); done < <(grep -rhoE '\bradius: *[0-9]+\b' files/system/usr/share/plasma --include='*.qml' 2>/dev/null | grep -oE '[0-9.]+')
echo "INFO: $n QML radius values outside the token set (not a failure yet; migrate when a component is touched)"
