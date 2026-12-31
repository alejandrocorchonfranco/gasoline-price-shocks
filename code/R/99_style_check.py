"""Style and number check of output/.tex. Run from the repository root."""
import re
t = open("output/.tex").read()
body = t[t.index(r"\begin{abstract}"):t.index(r"\begin{thebibliography}")]
keys = set(re.findall(r"\\bibitem\[[^\]]*\]\{([^}]+)\}", t))
cited = {k.strip() for c in re.findall(r"\\cite[tp]\{([^}]+)\}", t) for k in c.split(",")}
print("cited, no entry:", cited - keys, "| entry, not cited:", keys - cited)
mac = set(re.findall(r"\\newcommand\{\\(\w+)\}", open("output/macros.tex").read() + open("output/macros_edge.tex").read()))
print("em-dashes:", len(re.findall(r"---|\u2014", body)))
print("hand-typed decimals:", re.findall(r"(?<![\w.])\d+\.\d+", body))
x = re.sub(r"\\begin\{equation\}.*?\\end\{equation\}", " EQ. ", body, flags=re.S)
x = re.sub(r"\\(sub)*section\*?\{[^}]*\}|\\(label|bigskip|medskip|noindent|newpage|clearpage)(\{[^}]*\})?", ". ", x)
x = re.sub(r"\\cite[tp]\{[^}]*\}", "CITE", x); x = re.sub(r"s\.e\.\\?", "se", x); x = x.replace("U.S.\\", "US").replace("U.S.", "US")
x = re.sub(r"\$[^$]*\$", "M", x); x = re.sub(r"\\\w+(\{\})?", "N", x)
S = [s for s in re.split(r"(?<=[.?!])\s+", x) if len(s.split()) > 2]
print("sentences:", len(S), "| words:", sum(len(s.split()) for s in S))
for s in S:
    if len(s.split()) > 25: print("LONG", len(s.split()), " ".join(s.split()))
for w in [r"\bnot\b[^.]{0,60}\bbut\b", "rather than", "instead of", "crucial", "notabl", "worth noting", "delve", "robustly", r"\bwe\b", "effect of"]:
    for m in re.finditer(w, x, re.I): print("WORD", w, "|", " ".join(x[max(0, m.start()-40):m.end()+30].split()))
