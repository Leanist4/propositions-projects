import Foundation

/// The vocabularies of the ledger and of its verification records (issue 95), each written once in Swift.
/// `LedgerVocabularyTests` compares each with the Python validator it comes from. The kinds of a commitment
/// and the roles of a section are those of the structure sidecars (`SectionPlacement`).
public enum LedgerVocabulary {
    public struct Profile: Equatable, Sendable {
        public let name: String
        public let claimTypes: [String]
        public let evidenceClasses: [String]
    }

    static let defaultClaimTypes = [
        "axiom", "definition", "hypothesis", "claim", "case_split", "display_equation", "restatement", "commentary",
        "example", "connective", "reference", "scope_qualifier",
    ]
    static let defaultEvidenceClasses = ["verified", "derived", "hypothesized", "conventional", "open"]

    /// The profiles a ledger may declare (`docs/SCHEMA.md`, Profiles), the default one first: a closed list.
    public static let profiles = [
        Profile(name: "default", claimTypes: defaultClaimTypes, evidenceClasses: defaultEvidenceClasses),
        Profile(name: "empirical", claimTypes: defaultClaimTypes + ["result", "interpretation"],
                evidenceClasses: defaultEvidenceClasses + ["measured", "tested", "descriptive", "not_computable", "external"]),
    ]

    /// The methods of a verification record; a value that begins with `x-` is a custom one.
    public static let verificationMethods = ["proofread", "lean", "exact_certificate", "cas", "cross_model", "human"]

    /// The claim types that rule R3 does not expect to be cited.
    static let structuralLeafTypes = [
        "axiom", "definition", "commentary", "restatement", "connective", "reference", "scope_qualifier", "case_split",
    ]
    /// The claim types whose `asserts` is empty (rule R10).
    static let typesWithoutAsserts = ["connective", "reference"]
    /// The claim types that assert nothing, so that they need no `evidence_class` (issue 70).
    static let typesWithoutEvidence = ["connective", "reference", "scope_qualifier", "commentary"]
}
