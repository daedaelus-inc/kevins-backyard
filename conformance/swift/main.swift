// main.swift -- the Swift model (KevinsBackyard/Sources/RigMath.swift) against conformance/vectors.json.
// Build and run on macOS or Linux, no Xcode project needed:
//   swiftc -O KevinsBackyard/Sources/RigMath.swift conformance/swift/main.swift -o conformance-swift
//   ./conformance-swift conformance/vectors.json
import Foundation

let path = CommandLine.arguments.count > 1 ? CommandLine.arguments[1] : "conformance/vectors.json"
guard let data = FileManager.default.contents(atPath: path),
      let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
      let cases = root["cases"] as? [[String: Any]],
      let tol = root["tolerance"] as? [String: Double] else { print("cannot read \(path)"); exit(2) }
let tAbs = tol["abs"] ?? 1e-6, tRel = tol["rel"] ?? 1e-9
var fails = 0, n = 0

func num(_ v: Any?) -> Double? { if v is NSNull { return nil }; return (v as? NSNumber)?.doubleValue }
func check(_ where_: String, _ got: Double?, _ wantAny: Any?) {
    n += 1
    let want = num(wantAny)
    let ok: Bool
    if let g = got, let w = want { ok = abs(g - w) <= tAbs + tRel * abs(w) } else { ok = (got == nil && want == nil) }
    if !ok { fails += 1; print("FAIL \(where_): got \(String(describing: got)) want \(String(describing: want))") }
}
func params(_ d: [String: Any]) -> RigParams {
    var p = RigParams()
    p.lenL = num(d["lenL"]) ?? p.lenL; p.lenR = num(d["lenR"]) ?? p.lenR
    p.epsL = num(d["epsL"]) ?? p.epsL; p.epsR = num(d["epsR"]) ?? p.epsR; p.epsAir = num(d["epsAir"]) ?? p.epsAir
    p.hidL = num(d["hidL"]) ?? p.hidL; p.hidR = num(d["hidR"]) ?? p.hidR
    p.d = num(d["d"]) ?? p.d; p.scope = num(d["scope"]) ?? p.scope
    p.compensate = (d["compensate"] as? Bool) ?? p.compensate; p.lockGauge = (d["lockGauge"] as? Bool) ?? p.lockGauge
    p.kappa = num(d["kappa"]) ?? p.kappa; p.evGap = num(d["evGap"]) ?? p.evGap
    return p
}
func linkFields(_ l: LinkState) -> [String: Double] {
    ["rtt0": l.rtt0, "eps": l.eps, "out": l.out, "back": l.back, "rtt": l.rtt, "mean": l.mean, "theta": l.theta,
     "offsetPTP": l.offsetPTP, "t1": l.t1, "t2True": l.t2True, "t3True": l.t3True, "t4": l.t4, "t2Read": l.t2Read, "t3Read": l.t3Read]
}
for c in cases {
    let name = c["name"] as? String ?? "?"
    guard let inp = c["input"] as? [String: Any], let out = c["output"] as? [String: Any] else { continue }
    let p = params(inp), st = Rig.derive(p), cs = Rig.consequence(p, st)
    for (side, ls) in [("left", st.left), ("right", st.right)] {
        let want = out[side] as? [String: Any] ?? [:], got = linkFields(ls)
        for (k, w) in want { check("\(name) \(side).\(k)", got[k], w) }
    }
    let s = out["state"] as? [String: Any] ?? [:]
    let gotS: [String: Double?] = ["epsAir": st.epsAir, "airL": st.airL, "airR": st.airR, "te": st.te, "sZero": st.sZero,
        "tSecond": st.tSecond, "fireL": st.fireL, "fireR": st.fireR, "arrL": st.arrL, "arrR": st.arrR, "cycle": st.cycle]
    for (k, w) in s { check("\(name) state.\(k)", gotS[k] ?? nil, w) }
    let cw = out["consequence"] as? [String: Any] ?? [:]
    let gotC: [String: Double] = ["traceOutL": cs.traceOutL, "traceBackL": cs.traceBackL, "traceOutR": cs.traceOutR,
        "traceBackR": cs.traceBackR, "gapTrue": cs.gapTrue, "gapStamp": cs.gapStamp, "gapScope": cs.gapScope]
    for (k, w) in cw { check("\(name) consequence.\(k)", gotC[k], w) }
}
for (nm, ok) in Rig.selfChecks() { n += 1; if !ok { fails += 1; print("FAIL self-check: \(nm)") } }
print(fails == 0 ? "Swift model conforms: \(n) checks" : "Swift model: \(fails) of \(n) checks FAILED")
exit(fails == 0 ? 0 : 1)
