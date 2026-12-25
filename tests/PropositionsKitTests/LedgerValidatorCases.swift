import Foundation
@testable import PropositionsKit

extension LedgerValidatorCase {
    private typealias Case = LedgerValidatorCase
    private static let two = "\\section{One}\n\\input{parts/a}\nThe first claim holds.\n"
    private static let part = "The second claim follows from the first.\n\\section{Two}\nEvery map is continuous.\n"

    /// Ledgers that reach every rule and every way past it.
    static let all: [LedgerValidatorCase] = [
        Case(name: "a ledger that holds", ledger: four, prints: ["✓ ALL VALIDATION CHECKS PASSED", "[PASS] R9"]),
        Case(name: "no proposition", ledger: [], prints: ["Props: 0", "[WARN] R1.5"]),
        Case(name: "blank lines, comments and Windows line ends", ledger: ["// a note\r", "\r", "  " + row(1) + "\t\r", "\u{3000}// another\r", row(2) + "\r"],
             tex: manuscript.replacingOccurrences(of: "\n", with: "\r\n"), prints: ["Props: 2"], exit: 1),
        Case(name: "lines that end in a carriage return", ledger: four, tex: manuscript.replacingOccurrences(of: "\n", with: "\r")),
        Case(name: "strict", ledger: [row(2)], arguments: ["--jsonl", "./main.jsonl", "--meta=_meta.json", "--tex", ".//main.tex", "--strict"],
             prints: ["✗ --strict: warnings cause failure"], exit: 1),
        Case(name: "strict without a warning", ledger: four, arguments: ["--jsonl", "main.jsonl", "--meta", "_meta.json", "--tex", "main.tex", "--strict"]),
        Case(name: "no metadata", ledger: four, meta: nil, prints: ["[SKIP] R7", "[SKIP] R11", "[SKIP] R12"]),
        Case(name: "metadata that is not there", ledger: four, arguments: ["--jsonl", "main.jsonl", "--meta", "none.json", "--tex", "main.tex"],
             prints: ["Meta: none.json", "[SKIP] R7"]),
        Case(name: "a clause ledger", ledger: [row(2)], files: ["_stage2/x.jsonl": row(2, ["cites": #"["y"]"#])],
             arguments: ["--jsonl", "_stage2/x.jsonl", "--meta", "_meta.json", "--tex", "main.tex"], prints: ["C001 (", "cites missing UUID y"], exit: 1),
        Case(name: "the older layout", ledger: [], files: ["main.json": #"{"schema_version": "1.1", "propositions": [\#(row(1)), \#(row(2))]}"#],
             arguments: ["--json", "main.json", "--tex", "main.tex"], prints: ["JSON: main.json", "[SKIP] R7"], exit: 1),
        Case(name: "the older layout at a newer version", ledger: [], files: ["main.json": #"{"schema_version": "1.7", "profile": "empirical", "propositions": [\#(row(1))]}"#],
             arguments: ["--json", "main.json", "--meta", "none", "--tex", "main.tex"], prints: ["cites undefined"], exit: 1),
        Case(name: "the older layout without propositions", ledger: [], files: ["main.json": "{}"], arguments: ["--json", "main.json", "--tex", "main.tex"]),
        Case(name: "the older layout with an empty object of propositions", ledger: [], files: ["main.json": #"{"propositions": {}}"#],
             arguments: ["--json", "main.json", "--tex", "main.tex"]),

        // R1
        Case(name: "R1 a text that is not there", ledger: [row(1, ["text": #""Nobody wrote this.""#]), row(2, ["location": nil, "text": #""Nor this.""#])],
             prints: ["[R1] P001", "(location=?)"], exit: 1),
        Case(name: "R1 texts without words", ledger: [row(1, ["text": #""% ""#]), row(2, ["text": #""""#]), row(3, ["text": #""  %% The first claim holds.\n""#])],
             prints: ["prop text is empty after normalization"], exit: 1),
        Case(name: "R1 a location of another type", ledger: [row(1, ["location": "null", "text": #""Not there.""#]), row(2, ["location": "[]", "text": #""Not there.""#]),
                                                             row(3, ["location": "0", "text": #""Not there.""#])], prints: ["(location=None)", "(location=[])", "(location=0)"], exit: 1),
        Case(name: "R1 retired in every way", ledger: [
            row(1, ["retired": retired()]), row(2, ["retired": retired(["mechanism": #""line_comment""#]), "text": #""Gone.""#]),
            row(3, ["retired": retired(["mechanism": #""comment_env""#, "match": #""by_reading""#])]),
            row(4, ["retired": retired(["mechanism": #""comment_env""#]), "text": #""Gone too.""#]),
            row(5, ["retired": retired(), "text": #""% ""#]), row(6, ["retired": "null", "text": #""The first claim holds.""#]),
            row(7, ["retired": retired(), "text": #""% Gone with its mark.\n""#]),
        ], prints: ["stale retirement marker", "[INFO] R1 retired — 3 prop(s)", "[R1] P00"], exit: 1),
        Case(name: "R1 all retired", ledger: [row(1, ["text": #""Gone.""#, "retired": retired(), "cites": "[]"])], prints: ["except 1 retired prop(s) listed below"]),
        Case(name: "R1 retired blocks that are not well formed", ledger: [
            "3", #""x""#, "{}", "[]", "false", retired(["since": nil, "reason": nil]), retired(["since": #""2026-02-30""#]), retired(["since": #""0000-01-01""#]),
            retired(["since": #""2026-1-1""#]), retired(["since": "20261101"]), retired(["since": #""2026-11-01\n""#]), retired(["since": #""２０２６-11-01""#]),
            retired(["since": #""1500-02-29""#]), retired(["mechanism": #""cut""#]), retired(["mechanism": "[1.0, null]"]), retired(["match": "{\"a\": true}"]),
            retired(["reason": #"" \u3000""#]), retired(["reason": "7"]), retired(["since": #""1582-10-10""#]),
        ].enumerated().map { row($0.offset + 10, ["retired": $0.element, "text": $0.offset % 2 == 0 ? #""Not there.""# : #""The first claim holds.""#]) },
             prints: ["`retired` must be an object", "missing required key(s): since, reason", "is not a YYYY-MM-DD date", "no retired exemption applied", "(text present, so R1 passes)"], exit: 1),

        // R1.5
        Case(name: "R1.5 every form of a section", ledger: [row(1)], tex: """
            Before.
            \\section{One}
            The first claim holds.
            \\section*{Two}
            \\section[short]{Three}
            \\section*[short]{Four with \(String(repeating: "a long title ", count: 10))}
             \\section{Indented}
            Text. \\section{Late} \\section{Later}
            % \\section{Gone}
            \\begin{comment}
            \\section{Gone too}
            \\end{comment}\\section{Five}
            \\verb|x|\\section
            \\section
            {Six}
            \\section[a{Seven}
            \\subsection{Eight}
            \\titleformat{\\section}{x}\\sectionmark
            \\\\section{Nine}
            """, prints: ["[WARN] R1.5 surjective coverage — 4 section(s)", "no prop covers section at L12: \\end{comment}\\section{Five}", "a long title a\n"], exit: 1),
        Case(name: "R1.5 an environment that ends after a backslash", ledger: [row(1, ["location": #""L2""#])],
             tex: "\\section{One}\nThe first claim holds.\n\\begin{verbatim}\npath C:\\\\end{verbatim}\n\\section{Two}\nMore.\n",
             prints: ["1 section(s)", "no prop covers section at L5"], exit: 1),
        Case(name: "R1.5 sections across files", ledger: [row(1, ["location": #""L3""#])], tex: two + "\\section{Three}\n\\input{parts/b}\n", files: ["parts/a.tex": part, "parts/b.tex": "More.\n"],
             prints: ["2 section(s)", "section:L1", "section:L4"], exit: 1),
        Case(name: "R1.5 a location in a part", ledger: [row(2, ["location": #""./parts/a.tex:L1""#]), row(3, ["location": #""parts/x/../a.tex:L3""#])], tex: two, files: ["parts/a.tex": part],
             prints: ["[PASS] R1.5"], exit: 1),
        Case(name: "R1.5 a main file of another name", ledger: [row(1, ["location": #""thesis.tex:L4""#]), row(2, ["location": #""main.tex:L5""#])], files: ["thesis.tex": manuscript],
             arguments: ["--jsonl", "main.jsonl", "--meta", "_meta.json", "--tex", "thesis.tex"], prints: ["[PASS] R1.5", "file not in input tree"], exit: 1),
        Case(name: "R1.5 a part called main.tex", ledger: [row(1, ["location": #""main.tex:L2""#])], tex: "x\n\\section{Part}\nThe first claim holds.\n",
             files: ["thesis.tex": "\\section{One}\n\\input{main}\n"], arguments: ["--jsonl", "main.jsonl", "--meta", "_meta.json", "--tex", "thesis.tex"], exit: 1),
        Case(name: "R1.5 locations past the end and unreadable", ledger: [row(1, ["location": #""L90""#]), row(2, ["location": #""L9-L3""#]), row(3, ["location": #""x.tex:L1""#]), row(4, ["location": "null"])],
             prints: ["[WARN] R1.5"], exit: 1),
        Case(name: "R1.5 a part included twice and one from an environment line", ledger: four, tex: "\\input{a}\\input{b}\n\\input{a}\n\\begin{comment}\\input{c}\\end{comment}\\input{b}\n" + manuscript,
             files: ["a.tex": "\\section{A}\n", "b.tex": "\\input{a}\n\\section{B}\n"], prints: ["section:a.tex:L1", "1 section(s)"]),

        // R2, R3 and R8
        Case(name: "R2 citations of nothing", ledger: [row(1, ["cites": #"["x", "\#(id(2))", null, 3, true, 1.50]"#]), row(2, ["cites": #""ab""#]), row(3, ["cites": #"{"k": 1, "k": 2}"#])],
             prints: ["cites missing UUID x", "cites missing UUID None", "cites missing UUID a", "cites missing UUID k"], exit: 1),
        Case(name: "R3 circles", ledger: [row(1, ["cites": "[\"\(id(2))\", \"\(id(3))\"]"]), row(2, ["cites": "[\"\(id(1))\", \"\(id(1))\"]"]), row(3, ["cites": "[\"\(id(2))\"]"]),
                                          row(4, ["cites": "[\"\(id(4))\"]"])], prints: ["cycle: \(id(1)) -> \(id(2)) -> \(id(1))", "cycle: \(id(4)) -> \(id(4))"], exit: 1),
        Case(name: "R3 every type that nobody cites", ledger: (LedgerVocabulary.profiles[1].claimTypes.map { "\"\($0)\"" } + ["null", "7", "true", #""Axiom""#]).enumerated().map {
            row($0.offset + 10, ["claim_type": $0.element, "cites": "[]", "asserts": "[]", "text": #""The first claim holds.""#])
        } + [row(99, ["claim_type": nil, "cites": "[]", "text": #""The first claim holds.""#])], prints: ["(claim_type=hypothesis)", "(claim_type=None)", "(claim_type=True)"], exit: 1),
        Case(name: "R8 an id used three times", ledger: [row(1), row(2), row(1, ["cites": "[\"\(id(1))\"]"]), row(1, ["cites": "[]", "text": #""Other.""#])],
             prints: ["duplicate proposition id (also seen at entry 1; current entry 3)"], exit: 1),
        Case(name: "R8 ids that are not strings", ledger: ["1", "true", "1.0", "null", #""1""#, "0", "false", "-2.5e-9"].map { row(1, ["id": $0, "cites": $0 == "null" ? #"[true, "1", 2]"# : "[]"]) },
             prints: ["duplicate proposition id", "id field None is not a canonical UUID v7", "id field '1' is not"], exit: 1),
        Case(name: "ids that are not strings under an old schema", ledger: ["1", "true", "null"].map { row(1, ["id": $0, "cites": "[]"]) }, meta: meta("1.1"),
             prints: ["duplicate proposition id"], exit: 1),
        Case(name: "ids that look like the names of other findings", ledger: [row(1, ["id": #""section:L15""#]), row(2, ["id": #""PATTERN-A""#])], tex: manuscript + "\\section{Two}\n",
             prints: ["[R1.5] P001 (section:L15)"], exit: 1),

        // R4
        Case(name: "R4 pattern A", ledger: [
            row(1, ["claim_type": #""axiom""#, "asserts": #"["x", "$\\eta ( 1,s)=  S$"]"#]), row(2, ["claim_type": #""hypothesis""#, "asserts": #"["η(λ, s) = f(s)"]"#]),
            row(3, ["asserts": #"["here F MAY BE ANY map"]"#]),
        ], prints: ["[R4] PATTERN-A"], exit: 1),
        Case(name: "R4 pattern A with a conditional axiom", ledger: [
            row(1, ["claim_type": #""axiom""#, "asserts": #"["η(1,s) = s, imposed LOCALLY"]"#]), row(2, ["claim_type": #""hypothesis""#, "asserts": #"["eta(lambda,s)=f(s)"]"#]),
            row(3, ["asserts": #"["F-extended"]"#]),
        ], prints: ["[PASS] R4"], exit: 1),
        Case(name: "R4 other letters before the name", ledger: [
            row(1, ["claim_type": #""axiom""#, "asserts": #"["theta(1,s)=s", "ιη(1,s)=s", "eta(1,s)= t"]"#]), row(2, ["claim_type": #""hypothesis""#, "asserts": #""eta(lambda,s)=f(s)""#]),
            row(3, ["asserts": #"{"any continuous map": 1}"#]),
        ], prints: ["[PASS] R4"], exit: 1),
        Case(name: "R4 pattern C", ledger: [row(1, ["introduces": #"["G", "H"]"#]), row(2, ["introduces": #"["H"]"#, "asserts": #"["H(0) = 0"]"#])],
             prints: ["potential #61-style incoherence"], exit: 1),
        Case(name: "R4 pattern C holds", ledger: [row(1, ["introduces": #""the map H""#, "asserts": #"["no", "Boundary at 0"]"#]), row(2)], prints: ["[PASS] R4"], exit: 1),

        // R7
        Case(name: "R7 ids and parallel fields", ledger: [
            row(1, ["id": #""P001""#, "display_id": #""P1""#, "serial": "null"]), row(2, ["id": #""""#]), row(3, ["id": "\"\(id(3))\\n\""]),
            row(4, ["id": "\"\(id(4).uppercased().replacingOccurrences(of: "0192", with: "019A"))\"", "P_id": "1", "ordinal": "1"]), row(5, ["id": #""it's \u200b é""#]),
        ], prints: ["id field 'P001' is not", "forbidden parallel identifier field 'display_id'", "[R7] ?: id field ''"], exit: 1),
        Case(name: "versions that are not versions", ledger: [row(1)], meta: meta("one"), prints: ["[SKIP] R7"], exit: 1),
        Case(name: "a version written loosely", ledger: [row(1)], meta: meta(" 1 . 1_0.3"), prints: ["[PASS] R7"], exit: 1),
        Case(name: "a version of one number", ledger: [row(1)], meta: meta("1"), prints: ["[SKIP] R7"], exit: 1),
        Case(name: "a version with an empty part", ledger: [row(1)], meta: meta("1..2"), prints: ["[SKIP] R7"], exit: 1),
        Case(name: "an empty version", ledger: [row(1)], meta: #"{"schema_version": null}"#, prints: ["[SKIP] R7"], exit: 1),

        // R9
        Case(name: "R9 outside its environment", ledger: [row(1, ["containing_block": #""theorem:thm:main/step""#]), row(3, ["location": #""L9-L11""#])],
             prints: ["outside env [theorem:L7-L10, proof:L11-L14]", "[WARN] R9"], exit: 1),
        Case(name: "R9 every way past it", ledger: [
            row(1, ["containing_block": nil]), row(2, ["containing_block": #""thm:main""#, "location": nil]), row(3, ["location": #""main.tex:L9-L3""#]), row(4, ["location": #""page 3""#]),
            row(5, ["location": #""x.tex:L9""#, "containing_block": #""thm:main""#]), row(6, ["containing_block": #""thm:none""#]), row(7, ["containing_block": #""theorem:main""#]),
            row(8, ["containing_block": #""theorem:x""#]), row(9, ["containing_block": #""discussion/2""#]), row(10, ["containing_block": #""far""#]), row(11, ["containing_block": #""open""#, "location": nil]),
            row(12, ["containing_block": #""""#]), row(13, ["containing_block": #""it's thm:main""#]),
        ], tex: manuscript + "\\begin{theorem}\n\n\n\\label{far}\n\\end{theorem}\n\\begin{theorem}\\label{open}\n",
             prints: ["[summary] R9 — checked=0 skipped_non_main_tex=2 skipped_malformed_loc=1", "[summary] R9 — 11 prop(s) not examined"], exit: 1),
        Case(name: "R9 labels that do not name their environment", ledger: [
            row(1, ["containing_block": #""eq:b""#]), row(2, ["containing_block": #""pf:a""#]), row(3, ["containing_block": #""thm:c""#]), row(4),
        ], tex: manuscript + "\\begin{theorem}\\label{thm:a}\n\\begin{equation}\\label{eq:b}\n\\end{equation}\n\\label{thm:c}\n\\end{theorem}\n\\begin{proof}\n\\label{pf:a}\n\\end{proof}\n",
             prints: ["[summary] R9 — checked=1", "[summary] R9 — 1 prop(s) not examined"]),
        Case(name: "R9 no environment", ledger: [row(1)], tex: "\\section{One}\nThe first claim holds.\n", prints: ["[SKIP] R9"], exit: 1),
        Case(name: "R9 an empty manuscript", ledger: [row(1)], tex: "", prints: ["[SKIP] R9", "[PASS] R1.5"], exit: 1),
        Case(name: "R9 environments under other names", ledger: [row(1, ["containing_block": #""ass:a""#, "location": #""L6""#]), row(2, ["containing_block": #""ass:b""#]), row(3, ["containing_block": #""cla:b""#])], tex: """
            % \\newtheorem{gone}{Gone}
            \\newtheorem*{ass} {Assumption}\\newtheorem {cla} [ass]{Claim} % \\newtheorem{late}{Late}
            \\newtheorem{ sp }{Sp}\\newtheoremstyle{no}
            \\begin{ass}\\label{ass:a}
            The first claim holds.
            \\end{ass} \\begin{theorem}\\label{thm:x}
              \\begin{cla}[x]
              \\label{ }\\label{cla:b}
              \\end{cla}
            \\end{theorem}
            """, prints: ["[summary] R9 — checked=1"], exit: 1),
        Case(name: "R9 proofs bound by name and by distance", ledger: [row(1, ["containing_block": #""thm:a""#, "location": #""L30""#]), row(2, ["containing_block": #""lem:b""#, "location": #""L30""#])], tex: """
            \\begin{theorem}\\label{thm:a}
            \\begin{lemma}\\label{lem:b}
            \\end{lemma}
            \\end{theorem}
            \\begin{proof}[Proof of \\ref{lem:b}, by \\ref{thm:a}]
            \\end{proof}
            \\begin{proof}[Proof \\ref{none}]
            \\end{proof}
            \\begin{proof}[x] \\ref{lem:b}]
            \\end{proof}
            \\end{proof}
            \\begin{theorem*}\\label{star}
            \\end{theorem*}
            \(String(repeating: "\n", count: 3))
            \\begin{proof}
            \\end{proof}
            \\begin{proof}
            \\end{proof}
            \\begin{theorem}\\label{thm:a}
            \\end{theorem}
            """, prints: ["[summary] R9 — checked=2"], exit: 1),
        Case(name: "R9 a block in another file", ledger: [row(1, ["containing_block": #""thm:p""#, "location": #""L1""#]), row(2, ["containing_block": #""thm:p""#, "location": #""parts/p.tex:L2""#])],
             tex: "The first claim holds.\n\\input{parts/p}\n", files: ["parts/p.tex": "\\begin{theorem}\\label{thm:p}\nThe second claim follows from the first.\n\\end{theorem}\n"],
             prints: ["points at a file with no such env"], exit: 1),
        Case(name: "R9 a file prefix under an old schema", ledger: [row(2, ["containing_block": #""thm:p""#, "location": #""parts/p.tex:L2""#])], tex: "\\input{parts/p}\n", meta: meta("1.5"),
             files: ["parts/p.tex": "\\begin{theorem}\\label{thm:p}\nThe second claim follows from the first.\n\\end{theorem}\n"],
             prints: ["skipped_non_main_tex=1", "requires schema_version >= 1.6"], exit: 1),
        Case(name: "R9 a block that is no string and no location", ledger: [row(3, ["containing_block": "7", "location": nil])], meta: meta("1.1"), prints: ["[summary] R9 — 1 prop(s) not examined"], exit: 1),
        Case(name: "characters at which only Python ends a line", ledger: four, tex: "\u{0C}\u{2028}\u{85}" + manuscript, prints: ["[WARN] R9"]),

        // R10, R11 and R12
        Case(name: "R10 what asserts may hold", ledger: ["[]", #""""#, "{}", #"["a", "b"]"#, #""abc""#, #"{"a": 1, "b": 2, "a": 3}"#].enumerated().map {
            row($0.offset + 10, ["claim_type": $0.offset == 5 ? #""reference""# : #""connective""#, "asserts": $0.element, "text": #""The first claim holds.""#, "cites": "[]"])
        } + [row(1, ["claim_type": #""scope_qualifier""#, "cites": "[]"])], prints: ["[FAIL] R10 claim-type-asserts — 3 prop(s)", "(got 3 assert(s))"], exit: 1),
        Case(name: "R11 and R12 values outside", ledger: [#""result""#, "null", #""Claim""#, "3"].enumerated().map {
            row($0.offset + 10, ["claim_type": $0.element, "evidence_class": $0.element, "cites": "[]", "text": #""The first claim holds.""#])
        }, prints: ["R11: evidence_class='result' is not in the canonical enum", "R12: claim_type=None"], exit: 1),
        Case(name: "R11 a value of every kind", ledger: ["[1, \"it's\"]", "{\"a\": [true, 1e5]}", "-0.0", "12345678901234567890", #""\u2028""#].enumerated().map {
            row($0.offset + 10, ["evidence_class": $0.element, "cites": "[]", "text": #""The first claim holds.""#])
        }, prints: ["R11: evidence_class=[1, \"it's\"]", "R11: evidence_class={'a': [True, 100000.0]}"], exit: 1),
        Case(name: "fields that are missing under schema 1.9", ledger: [row(1, ["evidence_class": nil]), row(2, ["claim_type": nil]), row(3, ["claim_type": nil, "evidence_class": nil]),
                                                                        row(4, ["claim_type": #""reference""#, "evidence_class": nil, "asserts": nil])],
             prints: ["[PASS] R11", "[PASS] R12"]),
        Case(name: "the empirical profile", ledger: [row(1, ["claim_type": #""result""#, "evidence_class": #""measured""#]), row(2, ["claim_type": #""finding""#, "evidence_class": #""strong""#])],
             meta: meta("1.7", #""profile": "empirical""#), prints: ["[INFO] profile: empirical", "enum of profile 'empirical'"], exit: 1),
        Case(name: "the empirical profile holds", ledger: four, meta: meta("1.7", #""profile": "empirical""#), prints: ["claim_type of profile 'empirical'"]),
        Case(name: "the default profile declared", ledger: four, meta: meta("1.7", #""profile": "default""#), prints: ["[INFO] profile: default"]),
        Case(name: "a profile that is none", ledger: four, meta: meta("1.7", #""profile": "psychology""#), prints: ["[FAIL] profile", "[SKIP] R11 evidence-class-enum — ledger profile is invalid"], exit: 1),
        Case(name: "a profile that is no string", ledger: four, meta: meta("1.7", #""profile": ["empirical"]"#), prints: ["profile=['empirical']"], exit: 1),
        Case(name: "a profile under an old schema", ledger: four, meta: meta("1.6", #""profile": "empirical""#), prints: ["requires schema_version >= 1.7"], exit: 1),
        Case(name: "a profile without a version", ledger: four, meta: #"{"profile": "empirical"}"#, prints: ["schema_version is (missing)"], exit: 1),
        Case(name: "schema 1.1", ledger: [row(1, ["id": #""P001""#, "cites": #"["P002"]"#])], meta: meta("1.1"), prints: ["cites undefined P002"], exit: 1),

        // R13
        Case(name: "R13 ranges and starts", ledger: [
            row(1, ["location": #""L6""#]), row(2, ["location": #""L9""#]), row(3, ["location": #""L10-L12""#]), row(4, ["location": #""L12""#]), row(5, ["location": #"" L4-L5""#, "text": #""The first claim holds.""#]),
            row(6, ["location": #""L4-L4""#, "text": #""The first claim holds.""#]), row(7, ["location": #""main.tex:L2-L99""#, "text": #""The first claim holds.""#]),
        ], prints: ["text starts at L5, declared L9", "text not within declared location range L10-L12"]),
        Case(name: "R13 what cannot be anchored", ledger: [
            row(1, ["location": #""L90""#]), row(2, ["location": "null"]), row(3, ["location": #""L0""#]), row(4, ["location": #""x""#]), row(5, ["text": #""is""#, "location": #""L40""#]),
            row(6, ["text": #""Not there.""#]), row(7, ["text": #""%""#]),
        ], tex: manuscript + String(repeating: "This is it.\n", count: 70), prints: ["un-anchorable (skipped from drift check, not drift)", "location missing or malformed (None)", "location missing or malformed ('x')"], exit: 1),
        Case(name: "R13 files", ledger: [
            row(1, ["location": #""parts/a.tex:L1""#]), row(2, ["location": #""L1""#]), row(3, ["location": #""parts/a.tex:L3""#]), row(4, ["location": #""parts/none.tex:L3""#, "text": #""The first claim holds.""#]),
        ], tex: two, files: ["parts/a.tex": part], prints: ["text not found in parts/a.tex named by location", "likely needs a file prefix", "(resolved tree: parts/a.tex)"], exit: 1),
        Case(name: "R13 a file of a manuscript without parts", ledger: [row(1, ["location": #""parts/a.tex:L1""#])], prints: ["(resolved tree: main only)"], exit: 1),
        Case(name: "R13 a file prefix under an old schema", ledger: [row(3, ["location": #""parts/a.tex:L3""#])], tex: two, meta: meta("1.5"), files: ["parts/a.tex": part],
             prints: ["requires schema_version >= 1.6 (ledger is older)"], exit: 1),
        Case(name: "R13 one of two with an id is retired", ledger: [row(1), row(1, ["text": #""Gone.""#, "retired": retired()])], prints: ["duplicate"], exit: 1),
        Case(name: "R13 a text from one file into the next", ledger: [row(1, ["text": #""The end. The start.""#])], tex: "\\input{a}\nThe end.", files: ["a.tex": "The start.\n"], prints: ["[PASS] R1 "], exit: 1),
        Case(name: "R13 a file whose name reads like a range", ledger: [row(1, ["location": #""L1-L2.tex:L1""#]), row(2, ["location": #""L１""#])], tex: "\\input{L1-L2}\n", files: ["L1-L2.tex": "x\nThe first claim holds.\n"], exit: 1),

        // source.parts
        Case(name: "a snapshot that differs", ledger: [row(1, ["location": #""L3""#])], tex: two, meta: meta("1.9", #""source": {"parts": ["parts/b.tex"]}"#), files: ["parts/a.tex": part],
             prints: ["[WARN] source.parts — snapshot differs from the \\input tree; now: parts/a.tex"], exit: 1),
        Case(name: "a snapshot that holds", ledger: [row(1, ["location": #""L3""#])], tex: two, meta: meta("1.9", #""source": {"parts": ["parts/a.tex"]}"#), files: ["parts/a.tex": part], exit: 1),
        Case(name: "a snapshot of no manuscript with parts", ledger: four, meta: meta("1.9", #""source": {"parts": "x"}"#), prints: ["the tree has no part files"]),
        Case(name: "snapshots that are none", ledger: four, meta: meta("1.9", #""source": {"parts": null}"#)),
        Case(name: "a source that is no object", ledger: four, meta: meta("1.9", #""source": ["parts"]"#)),

        // The input tree
        Case(name: "an import that is not followed", ledger: four, tex: "\\subfile{x}\n\\input{parts/a}\n" + manuscript, files: ["parts/a.tex": "\\import{d}{x}\n"], prints: ["[WARN] R13"]),
        Case(name: "an input that is not there", ledger: four, tex: "\\input{parts/a}\n", files: ["parts/a.tex": "\n\\input{gone}\n"], exit: 2),
        Case(name: "an absolute input", ledger: four, tex: "\\input{/etc/hosts}\n", exit: 2),
        Case(name: "inputs in a circle", ledger: four, tex: "\\input{a}\n", files: ["a.tex": "\\input{b}\n", "b.tex": "\\input{a}\n"], exit: 2),
        Case(name: "inputs four deep", ledger: four, tex: "\\input{a/1}\n", files: ["a/1.tex": "\\input{a/2}", "a/2.tex": "\\input{a/3}", "a/3.tex": "\\input{a/4}", "a/4.tex": ""], exit: 2),

        // The command
        Case(name: "no ledger", ledger: four, arguments: ["--jsonl", "none/../x.jsonl", "--tex", "main.tex"], exit: 2),
        Case(name: "no manuscript", ledger: four, arguments: ["--jsonl", "main.jsonl", "--tex", "x/none.tex"], exit: 2),
        Case(name: "a line that is no object", ledger: [row(1), "[]"], exit: 2),
        Case(name: "a proposition without an id", ledger: [row(1), row(2, ["id": nil])], exit: 2),
        Case(name: "the older layout with a proposition that is no object", ledger: [], files: ["main.json": #"{"propositions": [3]}"#], arguments: ["--json", "main.json", "--tex", "main.tex"], exit: 2),
        Case(name: "the older layout with a proposition without an id before one that is no object", ledger: [], files: ["main.json": #"{"propositions": [{"text": "x"}, 3]}"#],
             arguments: ["--json", "main.json", "--tex", "main.tex"], exit: 2),
        Case(name: "the older layout with a text of propositions", ledger: [], files: ["main.json": #"{"propositions": "ab"}"#], arguments: ["--json", "main.json", "--tex", "main.tex"], exit: 2),
        Case(name: "the older layout with an object of propositions", ledger: [], files: ["main.json": #"{"propositions": {"a": 1}}"#], arguments: ["--json", "main.json", "--tex", "main.tex"], exit: 2),
        Case(name: "the ordinals", ledger: [row(3), row(1), "//", row(2), row(4, ["containing_block": nil])], arguments: ["view-ordinal", "main.jsonl"], prints: ["P001 \(id(4))", "P004 \(id(3))"]),
        Case(name: "the ordinal of one id", ledger: four, arguments: ["view-ordinal", "./main.jsonl", "--uuid", id(3)], prints: ["P003"]),
        Case(name: "the ordinal of no id", ledger: four, arguments: ["view-ordinal", "main.jsonl", "--uuid", "x"], exit: 1),
        Case(name: "the ordinals of no ledger", ledger: four, arguments: ["view-ordinal", "none.jsonl"], exit: 2),
    ]
}
