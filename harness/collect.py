import sqlite3, sys, os

db = os.path.join(os.environ["LOCALAPPDATA"], "CaseComplete", "profiles", "default", "events.db")
out = sys.argv[1]
if not os.path.exists(db):
    print("events.db missing:", db)
    sys.exit(0)
con = sqlite3.connect("file:%s?mode=ro" % db, uri=True)
rows = con.execute(
    "SELECT ts, app_exe, rule, severity, confidence, original, replacement, action, outcome, latency_ms, "
    "substr(coalesce(context_before,''),-120) FROM events ORDER BY id"
).fetchall()
with open(out, "w", encoding="utf-8") as f:
    f.write("ts\tapp\trule\tsev\tconf\toriginal\treplacement\taction\toutcome\tlatency_ms\tcontext_tail\n")
    for r in rows:
        f.write("\t".join(str(x).replace("\t", " ").replace("\n", "\\n") for x in r) + "\n")
lat = [r[9] for r in rows if r[7] not in ("skip",)]
print("events:", len(rows))
if lat:
    lat.sort()
    print("latency_ms p50:", lat[len(lat)//2], "p95:", lat[int(len(lat)*0.95)], "max:", lat[-1])
for r in rows:
    print(r[1], r[2], r[5][:30], "->", r[6][:30], r[7], r[8], str(r[9])+"ms")
