import Foundation

struct Tile: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var pages: [[String]]? = nil
    var apps: [String] { pages?.flatMap { $0 } ?? [name] }
    var raw: Any {
        guard let pages else { return name }
        return [name] as [Any] + (pages.count == 1 ? pages[0] as [Any] : pages as [Any])
    }
}

struct Layout: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var rows: [[Tile]] = [[], []]
    var apps: [String] { rows.flatMap { $0 }.flatMap { $0.apps } }
    var error: String? {
        if rows.count < 2 || rows.dropFirst().contains(where: { $0.isEmpty }) { return "Add apps to each Home Screen page or remove empty pages." }
        if rows[0].count > 4 || rows.dropFirst().contains(where: { $0.count > 24 }) { return "Use up to 4 Dock icons and 24 icons per page." }
        if Set(apps).count != apps.count { return "Each app can appear only once." }
        if apps.contains(where: { !$0.contains(".") || $0.range(of: "^[A-Za-z0-9-]+([.][A-Za-z0-9-]+)+$", options: .regularExpression) == nil }) { return "Enter valid bundle IDs, such as com.apple.camera." }
        for tile in rows.joined() {
            if let pages = tile.pages, pages.isEmpty || tile.name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || pages.contains(where: { $0.isEmpty || $0.count > 9 }) { return "Name each folder and use 1–9 apps per folder page." }
        }
        return nil
    }
    func export() throws -> Data {
        if let error { throw Problem(error) }
        return try JSONSerialization.data(withJSONObject: rows.map { $0.map { $0.raw } }, options: [.prettyPrinted])
    }
    static func parse(_ data: Data, name: String) throws -> Layout {
        let bad = Problem("Choose a CC HomeLayout JSON file with a Dock and at least one page.")
        guard data.count <= 1000000, let list = try JSONSerialization.jsonObject(with: data) as? [[Any]] else { throw bad }
        let rows = try list.map { row in try row.map { item -> Tile in
            if let app = item as? String { return Tile(name: app) }
            guard let a = item as? [Any], let title = a.first as? String else { throw bad }
            let tail = Array(a.dropFirst())
            if let ids = tail as? [String] { return Tile(name: title, pages: [ids]) }
            guard let pages = tail as? [[String]] else { throw bad }
            return Tile(name: title, pages: pages)
        }}
        let result = Layout(name: name, rows: rows)
        if let error = result.error { throw Problem(error) }
        return result
    }
}
struct Problem: LocalizedError {
    let message: String
    init(_ s: String) { message = s }
    var errorDescription: String? { message }
}
