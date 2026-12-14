import Foundation

/// Text for `key`, read from Localizable.strings. English is the base language.
func L(_ key: String) -> String {
    NSLocalizedString(key, comment: "")
}

/// Like `L`, for strings with printf placeholders such as %@.
func LF(_ key: String, _ args: CVarArg...) -> String {
    String(format: NSLocalizedString(key, comment: ""), arguments: args)
}
