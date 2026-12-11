#!/usr/bin/env python3
"""build.py -- makes dist/index.html, one self-contained file, from src/.
Usage:  python3 build.py
FAQ text: taken from the Mac app's FAQ.swift when it is beside this folder (and saved to src/faq.json);
otherwise from src/faq.json. No network, no dependencies."""
import json, os, re, sys
here = os.path.dirname(os.path.abspath(__file__))
def read(p): return open(os.path.join(here, p), encoding='utf-8').read()
swift = os.path.join(here, '..', 'KevinsBackyard', 'Sources', 'FAQ.swift')
faq_json = os.path.join(here, 'src', 'faq.json')
DROP_IF_IN_QUESTION = ('Einstein', 'embankment')
REPLACE = [  # wording that only makes sense in the Mac app, or names a person who has not been asked
    ("What does the Carol switch do?", "What does the Outside view (Carol) switch do?"),
    # v0.2.1: the web page has no Try menu; point at its Hide button instead
    ("Try > Timestamp paper, steps 1 and 2, shows the same two regimes on this rig at nanosecond scale: first an error smaller than the gap between the two events (order still right, one-way latency wrong, nothing flags it), then a larger one (the order flips).",
     "Press Hide a 2 \u00b5s clock error for the larger case at nanosecond scale: both computers still report a clock error of zero while the oscilloscope shows 2000 ns."),
]
if os.path.exists(swift):
    s = open(swift, encoding='utf-8').read()
    # v0.2.1 (02026-DEC-10): an entry may end with `links: [FAQLink(label: "...", url: "..."), ...]`
    raw = re.findall(r'FAQItem\(topic: "([^"]*)", q: "((?:[^"\\]|\\.)*)",\s*a: "((?:[^"\\]|\\.)*)"(?:,\s*links:\s*\[(.*?)\])?\s*\)', s, re.S)
    def un(t):
        t = re.sub(r'\\u\{([0-9A-Fa-f]+)\}', lambda m: chr(int(m.group(1), 16)), t)
        return t.replace('\\"', '"').replace("\\'", "'").replace('\\\\', '\\')
    items = []
    for topic, q, a, links in raw:
        if topic != 'The rig': continue
        if any(w in q for w in DROP_IF_IN_QUESTION): continue   # v0.3.0: no relativity on the IETF page
        q, a = un(q), un(a)
        for old, new in REPLACE: q = q.replace(old, new); a = a.replace(old, new)
        it = {'q': q, 'a': a}
        ls = [{'label': un(l), 'url': u} for l, u in re.findall(r'FAQLink\(label: "((?:[^"\\]|\\.)*)", url: "([^"]*)"\)', links or '')]
        if ls: it['links'] = ls
        items.append(it)
    json.dump(items, open(faq_json, 'w', encoding='utf-8', newline='\n'), ensure_ascii=False, indent=1)
else:
    items = json.load(open(faq_json, encoding='utf-8'))
extra = os.path.join(here, 'src', 'faq-extra.json')   # v0.3.0: entries for the IETF sections
if os.path.exists(extra): items = items + json.load(open(extra, encoding='utf-8'))
html = read('src/index.template.html')
html = html.replace('/*{{STYLE}}*/', read('src/style.css'))
html = html.replace('/*{{MODEL}}*/', read('src/model.js'))
html = html.replace('/*{{SCENARIOS}}*/', read('src/scenarios.js'))
html = html.replace('/*{{TESTBED}}*/', json.dumps(read('src/testbed.svg')).replace('</', '<\\/'))
html = html.replace('/*{{APP2}}*/', read('src/app2.js'))
html = html.replace('/*{{FAQ}}*/', json.dumps(items, ensure_ascii=False).replace('</', '<\\/'))
html = html.replace('/*{{APP}}*/', read('src/app.js'))
for banned in ():  # 02026-DEC-11: Kevin Stanton gave permission at Mulligan Stew ("I'm honored"); no names banned now
    hits = [l for l in html.splitlines() if banned in l]
    if hits: sys.exit('build stopped: "%s" appears in the page: %s' % (banned, hits[0][:120]))
os.makedirs(os.path.join(here, 'dist'), exist_ok=True)
open(os.path.join(here, 'dist', 'index.html'), 'w', encoding='utf-8', newline='\n').write(html)   # LF on every system, so CI can compare
print('dist/index.html  %d bytes, %d FAQ entries' % (len(html.encode('utf-8')), len(items)))
