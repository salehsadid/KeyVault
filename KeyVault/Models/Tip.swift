import Foundation

// One security tip from tips.json.
// Property names must match the JSON keys exactly.
struct Tip: Identifiable, Codable {
    let id: Int
    let title: String
    let detail: String
}
