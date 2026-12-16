import Foundation

let reportIngredientsLimit = 1500
let reportEmail = "r.alvarezmar@gmail.com"

func wrongVerdictMailURL(subject: String, body: String) -> URL? {
    var allowed = CharacterSet.urlQueryAllowed
    allowed.remove(charactersIn: "&=+?#")
    guard let encodedSubject = subject.addingPercentEncoding(withAllowedCharacters: allowed),
          let encodedBody = body.addingPercentEncoding(withAllowedCharacters: allowed)
    else { return nil }
    return URL(string: "mailto:\(reportEmail)?subject=\(encodedSubject)&body=\(encodedBody)")
}

func wrongVerdictReportText(
    productName: String,
    barcode: String,
    verdict: String,
    reason: String?,
    ingredients: String?,
    appVersion: String = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "-"
) -> String {
    let trimmedIngredients = ingredients?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    let ingredientsText = trimmedIngredients.isEmpty
        ? L("not_available")
        : String(trimmedIngredients.prefix(reportIngredientsLimit))
    let reasonText = reason.flatMap { $0.isEmpty ? nil : $0 } ?? "-"
    return String(
        format: L("report_wrong_verdict_template"),
        productName,
        barcode,
        verdict,
        reasonText,
        ingredientsText,
        appVersion
    )
}
