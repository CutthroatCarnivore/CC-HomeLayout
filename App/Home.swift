import SwiftUI
import UniformTypeIdentifiers

let catalog = ["Phone":"com.apple.mobilephone","Safari":"com.apple.mobilesafari","Messages":"com.apple.MobileSMS","Camera":"com.apple.camera","Photos":"com.apple.mobileslideshow","Notes":"com.apple.mobilenotes","Settings":"com.apple.Preferences","Mail":"com.apple.mobilemail","Maps":"com.apple.Maps","Music":"com.apple.Music","Files":"com.apple.DocumentsApp","Calendar":"com.apple.mobilecal","Clock":"com.apple.mobiletimer","YouTube":"com.google.ios.youtube","Brave":"com.brave.ios.browser","Spotify":"com.spotify.client","Instagram":"com.burbn.instagram","ChatGPT":"com.openai.chat"]
func label(_ id: String) -> String { catalog.first { $0.value == id }?.key ?? id }
func sectionName(_ i: Int) -> String { i == 0 ? "Dock" : "Page \(i)" }

@main struct Home: App {
    var body: some Scene { WindowGroup { LibraryView().preferredColorScheme(.dark).tint(.mint) } }
}

struct LibraryView: View {
    @AppStorage("layouts1") var saved = Data()
    @State var layouts = [Layout]()
    @State var importing = false
    @State var message = ""
    @State var loaded = false
    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 10) {
                        Label("CC  /  HOME LAYOUT", systemImage: "square.grid.2x2.fill").font(.caption.bold()).foregroundStyle(.mint)
                        Text("Design on iPhone.\nApply with your Mac.").font(.title2.bold())
                        Text("Import a USB snapshot or start from scratch. Edits save on this device.").foregroundStyle(.secondary).font(.subheadline)
                    }.padding(.vertical, 12)
                }.listRowBackground(LinearGradient(colors: [.teal.opacity(0.32), .indigo.opacity(0.25)], startPoint: .topLeading, endPoint: .bottomTrailing))
                Section("Saved layouts") {
                    ForEach($layouts) { $layout in
                        NavigationLink { Editor(layout: $layout) } label: {
                            VStack(alignment: .leading) {
                                Text(layout.name.isEmpty ? "Untitled" : layout.name).bold()
                                Text("\(layout.rows.count - 1) pages  ·  \(layout.apps.count) apps").font(.caption).foregroundStyle(.secondary)
                            }
                        }.swipeActions(edge: .leading) {
                            Button("Copy") { var copy = layout; copy.id = UUID(); copy.name += " copy"; layouts.append(copy) }.tint(.indigo)
                        }
                    }.onDelete { layouts.remove(atOffsets: $0) }
                    Button { layouts.append(Layout(name: "Layout \(layouts.count + 1)")) } label: { Label("New layout", systemImage: "plus") }
                    Button { importing = true } label: { Label("Import JSON", systemImage: "square.and.arrow.down") }
                }
                Section("Restore over USB") {
                    Text("Run the Mac companion to back up your current arrangement. AirDrop the JSON here, swipe right to copy it, then edit the copy. Export to your Mac and run Apply. USB restore is experimental. Widgets and gaps aren’t supported.").font(.footnote)
                    Link("Mac companion & instructions", destination: URL(string:"https://github.com/CutthroatCarnivore/CC-HomeLayout")!)
                }
            }.navigationTitle("Layouts")
            .onAppear {
                guard !loaded else { return }
                loaded = true
                if saved.isEmpty {
                    layouts = [Layout(name:"Everyday · Sample", rows:[[Tile(name:"com.apple.mobilephone"),Tile(name:"com.apple.MobileSMS")],[Tile(name:"com.apple.camera"),Tile(name:"Creative",pages:[["com.apple.mobilenotes","com.apple.mobileslideshow"]])],[Tile(name:"com.apple.Preferences")]])]
                } else {
                    do { layouts = try JSONDecoder().decode([Layout].self, from:saved) }
                    catch { message = "Couldn’t read saved layouts. Export backups before reinstalling." }
                }
            }
            .onChange(of: layouts) { _, updated in if loaded, let value = try? JSONEncoder().encode(updated) { saved = value } }
            .fileImporter(isPresented:$importing,allowedContentTypes:[.json]) { result in
                do {
                    let url = try result.get()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    layouts.append(try Layout.parse(Data(contentsOf:url), name:url.deletingPathExtension().lastPathComponent))
                } catch { message = error.localizedDescription }
            }.notice($message)
        }
    }
}
extension View {
    func notice(_ message: Binding<String>) -> some View {
        alert("HomeLayout",isPresented:Binding(get:{ !message.wrappedValue.isEmpty },set:{ if !$0 { message.wrappedValue = "" } })) { Button("OK") {} } message: { Text(message.wrappedValue) }
    }
}
struct JSONFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    var data: Data
    init(_ data: Data) { self.data = data }
    init(configuration: ReadConfiguration) throws { data = configuration.file.regularFileContents ?? Data() }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents:data) }
}
struct Draft: Identifiable {
    var id = UUID()
    let index: Int
    var tile: Tile
}
struct Editor: View {
    @Binding var layout: Layout
    @State var draft: Draft?
    @State var file: JSONFile?
    @State var exporting = false
    @State var message = ""
    var body: some View {
        List {
            TextField("Layout name",text:$layout.name).font(.headline)
            ForEach(layout.rows.indices, id: \.self) { i in
                Section {
                    ForEach(layout.rows[i]) { tile in
                        HStack {
                            Button { draft = Draft(index:i,tile:tile) } label: {
                                HStack {
                                    Image(systemName:tile.pages == nil ? "app.fill" : "folder.fill").foregroundStyle(tile.pages == nil ? Color.mint : .orange)
                                    VStack(alignment:.leading) {
                                        Text(tile.pages == nil ? label(tile.name) : tile.name).foregroundStyle(.white)
                                        if tile.pages != nil { Text(tile.apps.map(label).joined(separator:" · ")).font(.caption).foregroundStyle(.secondary).lineLimit(2) }
                                    }
                                }
                            }.buttonStyle(.borderless)
                            Spacer()
                            Menu {
                                ForEach(layout.rows.indices,id: \.self) { dest in
                                    if dest != i {
                                        Button("Move to " + sectionName(dest)) {
                                            layout.rows[i].removeAll { $0.id == tile.id }
                                            layout.rows[dest].append(tile)
                                        }
                                    }
                                }
                                if tile.pages == nil {
                                    ForEach(layout.rows.indices, id: \.self) { page in
                                        ForEach(layout.rows[page].filter { $0.pages != nil }) { folder in
                                            Button("Into " + folder.name + " · " + sectionName(page)) {
                                                guard let j = layout.rows[page].firstIndex(where: { $0.id == folder.id }), var pages = folder.pages else { return }
                                                if pages.last?.count == 9 { pages.append([]) }
                                                pages[pages.count - 1].append(tile.name)
                                                layout.rows[page][j].pages = pages
                                                layout.rows[i].removeAll { $0.id == tile.id }
                                            }
                                        }
                                    }
                                } else {
                                    Menu("Move out of folder") {
                                        ForEach(tile.apps,id: \.self) { app in
                                            Button(label(app)) {
                                                guard let j = layout.rows[i].firstIndex(where: { $0.id == tile.id }) else { return }
                                                let pages = (tile.pages ?? []).map { $0.filter { $0 != app } }.filter { !$0.isEmpty }
                                                if pages.isEmpty { layout.rows[i].remove(at:j) }
                                                else { layout.rows[i][j].pages = pages }
                                                layout.rows[i].append(Tile(name:app))
                                            }
                                        }
                                    }
                                }
                            } label: { Image(systemName:"arrow.up.arrow.down.circle").font(.title2) }.accessibilityLabel("Move to another page")
                        }
                    }.onMove { layout.rows[i].move(fromOffsets:$0,toOffset:$1) }
                    .onDelete { layout.rows[i].remove(atOffsets:$0) }
                    Menu {
                        Button("App") { draft = Draft(index:i,tile:Tile(name:"")) }
                        Button("Folder") { draft = Draft(index:i,tile:Tile(name:"",pages:[[]])) }
                        if i > 1 { Button("Move page earlier") { layout.rows.swapAt(i,i-1) } }
                        if i > 0 && layout.rows[i].isEmpty && layout.rows.count > 2 { Button("Remove empty page",role:.destructive) { layout.rows.remove(at:i) } }
                    } label: { Label("Add or arrange",systemImage:"plus.circle") }
                } header: { Text(sectionName(i) + "  ·  \(layout.rows[i].count)") }
            }
            Button("Add page") { layout.rows.append([]) }
            if let issue = layout.error { Text(issue).foregroundStyle(.orange).font(.footnote) }
            Button("Export for Mac") {
                do { file = JSONFile(try layout.export()); exporting = true } catch { message = error.localizedDescription }
            }
        }.navigationTitle("Arrange").navigationBarTitleDisplayMode(.inline)
        .toolbar { EditButton() }
        .sheet(item:$draft) { d in
            TileForm(tile:d.tile) { tile in
                if let j = layout.rows[d.index].firstIndex(where: { $0.id == tile.id }) { layout.rows[d.index][j] = tile }
                else { layout.rows[d.index].append(tile) }
            }
        }.fileExporter(isPresented:$exporting,document:file,contentType:.json,defaultFilename:"HomeLayout") { if case .failure(let e) = $0 { message = e.localizedDescription } }
        .notice($message)
    }
}
struct TileForm: View {
    @Environment(\.dismiss) var dismiss
    @State var tile: Tile
    var save: (Tile) -> Void
    @State var content = ""
    @State var issue = ""
    var body: some View {
        NavigationStack {
            Form {
                Section(tile.pages == nil ? "App bundle ID" : "Folder name") {
                    TextField(tile.pages == nil ? "com.apple.camera" : "Creative",text:$tile.name)
                }
                if tile.pages != nil {
                    Section("One bundle ID per line. Blank line for a new page.") {
                        TextEditor(text:$content).font(.system(.footnote,design:.monospaced)).frame(minHeight:160)
                    }
                }
                Section("Quick add") {
                    ForEach(catalog.keys.sorted(),id: \.self) { name in
                        Button(name) {
                            if tile.pages == nil { tile.name = catalog[name]! }
                            else { content += (content.isEmpty || content.hasSuffix("\n") ? "" : "\n") + catalog[name]! }
                        }
                    }
                }
            }.textInputAutocapitalization(.never).autocorrectionDisabled()
            .onAppear { content = tile.pages?.map { $0.joined(separator:"\n") }.joined(separator:"\n\n") ?? "" }
            .navigationTitle(tile.pages == nil ? "App" : "Folder")
            .toolbar {
                ToolbarItem(placement:.cancellationAction) { Button("Cancel") { dismiss() } }
                ToolbarItem(placement:.confirmationAction) {
                    Button("Save") {
                        tile.name = tile.name.trimmingCharacters(in:.whitespacesAndNewlines)
                        if tile.pages != nil {
                            tile.pages = content.trimmingCharacters(in:.whitespacesAndNewlines).components(separatedBy:"\n\n").map { page in
                                page.split(separator:"\n").map { String($0).trimmingCharacters(in:.whitespaces) }
                            }
                        }
                        if let error = Layout(name:"test",rows:[[],[tile]]).error { issue = error; return }
                        save(tile); dismiss()
                    }
                }
            }.notice($issue)
        }
    }
}
