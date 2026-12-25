import Foundation

/// The closed vocabularies of the structure sidecars (`docs/STRUCTURE.md`), each written once in Swift and in
/// the order of `validate-structure.py`, in which a message lists them. A test compares them with that script.
/// The moves and the paragraph types are data, in `catalog/vocabulary.yaml` (`MoveVocabulary`).
public enum StructureVocabulary {
    public static let relations = [
        "continue", "restatement", "specification", "instance", "addition",
        "contrast", "reason", "consequence", "sequence", "basis",
    ]
    /// The kinds of a commitment.
    public static let kinds = ["question", "aim", "hypothesis", "plan", "announcement", "setup", "future_work"]
    /// The kinds that a finished article has to discharge.
    public static let mustKeep = ["question", "aim", "hypothesis", "plan", "announcement"]
    /// The roles of a section.
    public static let roles = [
        "abstract", "introduction", "background", "formal_setup", "method", "results",
        "proofs", "discussion", "conclusion", "appendix",
    ]
}
