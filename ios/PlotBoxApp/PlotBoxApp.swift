import SwiftUI
import UIKit
import UniformTypeIdentifiers

@main
struct PlotBoxApp: App {
    @StateObject private var store = PlotStore()
    var body: some Scene { WindowGroup { ProjectList(store: store).tint(Color("AccentColor")) } }
}
@MainActor
final class PlotStore: ObservableObject {
    @Published private(set) var projects: [PlotProject] = []
    @Published var storageError: String?
    private var locked = false
    private let file: URL
    init() {
        let folder = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
        file = folder.appendingPathComponent("plotbox-projects.json")
        if FileManager.default.fileExists(atPath:file.path) {
            do { projects = try JSONDecoder().decode([PlotProject].self, from: Data(contentsOf:file)) }
            catch { locked = true; storageError = "保存データを開けませんでした。上書きを止め、元データを保持しています。" }
        }
    }
    var canEdit: Bool { !locked }
    @discardableResult
    func persist(_ new: [PlotProject]) -> Bool {
        guard !locked else { return false }
        do {
            try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(new).write(to:file,options:[.atomic,.completeFileProtectionUntilFirstUserAuthentication])
            projects = new
            storageError = nil
            return true
        } catch {
            storageError = "端末への保存に失敗しました。空き容量を確認し、必要ならJSONを書き出してください。"
            return false
        }
    }
    @discardableResult func add(_ plot: PlotData = PlotData()) -> UUID? {
        let project = PlotProject(plot:plot)
        return persist(projects + [project]) ? project.id : nil
    }
    func save(_ id: UUID, _ plot: PlotData) {
        guard let index = projects.firstIndex(where:{$0.id==id}), projects[index].plot != plot else { return }
        var updated = projects
        updated[index].plot = plot
        updated[index].updated = Date()
        persist(updated)
    }
    func delete(_ id: UUID) { persist(projects.filter{$0.id != id}) }
}
struct ProjectList: View {
    @ObservedObject var store: PlotStore
    @State private var navigation: [UUID] = []
    @State private var importing = false
    @State private var pendingDelete: UUID?
    @State private var alertMessage = ""
    @State private var showError = false
    var body: some View {
        NavigationStack(path:$navigation) {
            List {
                Section {
                    if store.projects.isEmpty {
                        VStack(alignment:.leading,spacing:8) {
                            Text("物語を、箱から。").font(.title2.bold())
                            Text("短編・長編・映像の構成を、場面ごとに組み立てよう。").foregroundStyle(.secondary)
                            Button { create() } label: { Label("最初のプロットを作成",systemImage:"plus") }
                                .buttonStyle(.borderedProminent).disabled(!store.canEdit)
                        }.padding(.vertical,10)
                    }
                    ForEach(store.projects.sorted{$0.updated > $1.updated}) { project in
                        NavigationLink(value:project.id) {
                            VStack(alignment:.leading,spacing:6) {
                                Text(project.plot.title).font(.headline)
                                Text("\(project.plot.mode.title) ・ \(project.plot.scenes.count)箱 ・ \(project.plot.score)%")
                                    .font(.caption).foregroundStyle(.secondary)
                                ProgressView(value:Double(project.plot.score),total:100)
                            }.padding(.vertical,5)
                        }.swipeActions(allowsFullSwipe:false) {
                            Button(role:.destructive) { pendingDelete = project.id } label:{ Label("削除",systemImage:"trash") }
                        }
                    }
                } header: { Text("作品一覧") }
                Section("データと連携") {
                    Button { importing = true } label:{ Label("JSONから作品を取り込む",systemImage:"square.and.arrow.down") }
                        .disabled(!store.canEdit)
                    NavigationLink { HelpView() } label:{ Label("使い方・AIとの連携",systemImage:"questionmark.circle") }
                    Text("作品は端末内に保存されます。外部には自動送信しません。").font(.footnote).foregroundStyle(.secondary)
                }
                if let message = store.storageError {
                    Section { Text(message).foregroundStyle(.red) }
                }
            }
            .navigationTitle("PlotBox")
            .toolbar { ToolbarItem(placement:.topBarTrailing) {
                Button { create() } label:{ Image(systemName:"plus").accessibilityLabel("作品を追加") }.disabled(!store.canEdit)
            } }
            .navigationDestination(for:UUID.self) { id in
                if let project = store.projects.first(where:{$0.id==id}) {
                    PlotEditor(project:project,store:store)
                } else { ContentUnavailableView("作品が見つかりません",systemImage:"doc") }
            }
            .fileImporter(isPresented:$importing,allowedContentTypes:[.json]) { result in
                do {
                    let url = try result.get()
                    let access = url.startAccessingSecurityScopedResource()
                    defer { if access { url.stopAccessingSecurityScopedResource() } }
                    let plot = try PlotData.imported(Data(contentsOf:url))
                    if let id = store.add(plot) { navigation.append(id) }
                } catch { alertMessage = "PlotBox形式のJSONを読み込めませんでした。既存作品は変更していません。"; showError = true }
            }
            .alert("作品を読み込めません",isPresented:$showError) { Button("OK",role:.cancel) {} } message:{ Text(alertMessage) }
            .alert("この作品を削除しますか？",isPresented:Binding(get:{pendingDelete != nil},set:{if !$0 {pendingDelete=nil}})) {
                Button("削除",role:.destructive) { if let id=pendingDelete { store.delete(id) }; pendingDelete=nil }
                Button("キャンセル",role:.cancel) { pendingDelete=nil }
            } message:{ Text("削除した作品は元に戻せません。必要なら先にJSONで保存してください。") }
        }
    }
    private func create() { if let id=store.add() { navigation.append(id) } }
}
struct PlotEditor: View {
    let project: PlotProject
    @ObservedObject var store: PlotStore
    @State private var draft: PlotData
    @State private var candidateMode: PlotMode?
    @State private var deleteScene: String?
    @State private var showReset = false
    @State private var exporting = false
    @State private var doc = PlotFile(data:Data())
    @State private var exportType: UTType = .json
    @State private var exportName = "plotbox.json"
    @State private var error = ""
    @State private var showError = false
    init(project:PlotProject,store:PlotStore) {
        self.project=project; self.store=store; _draft=State(initialValue:project.plot)
    }
    var body: some View {
        Form {
            Section("入力充実度") {
                ProgressView(value:Double(draft.score),total:100)
                Text("\(draft.score)% ・ \(draft.scenes.count)箱").font(.headline)
                Text("入力の充実度です。作品の質を評価するものではありません。").font(.caption).foregroundStyle(.secondary)
                if let message=store.storageError { Text(message).foregroundStyle(.red).font(.footnote) }
            }
            Section("プロット形式") {
                Picker("形式",selection:Binding(get:{draft.mode},set:{ if $0 != draft.mode {candidateMode=$0} })) {
                    ForEach(PlotMode.allCases) { Text($0.title).tag($0) }
                }
                Text(draft.mode.hint).font(.footnote).foregroundStyle(.secondary)
            }
            Section("作品の芯") {
                ForEach(PlotSchema.meta.prefix(6)) { field in
                    PlotFieldEditor(field:field,text:metaBinding(field.id))
                }
            }
            Section("物語の全体像") {
                ForEach(PlotSchema.meta.dropFirst(6)) {field in PlotFieldEditor(field:field,text:metaBinding(field.id))}
            }
            Section("箱書き") {
                ForEach($draft.scenes) { $scene in
                    NavigationLink {
                        SceneEditor(scene:$scene)
                    } label: {
                        VStack(alignment:.leading,spacing:5) {
                            Text(scene.label.isEmpty ? "無題の箱" : scene.label).font(.headline)
                            Text("基本要素 \(scene.complete)/4").font(.caption).foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions(allowsFullSwipe:false) {
                        Button(role:.destructive) {deleteScene=scene.id} label:{Label("削除",systemImage:"trash")}
                        Button { duplicate(scene.id) } label:{Label("複製",systemImage:"plus.square.on.square")}
                    }
                }
                .onMove { draft.scenes.move(fromOffsets:$0,toOffset:$1) }
                Button {draft.scenes.append(PlotScene(label:"箱 \(draft.scenes.count+1)"))} label:{Label("箱を追加",systemImage:"plus")}
                    .disabled(draft.scenes.count>=1000)
                Text("右上の編集で並べ替え、左へスワイプで複製・削除できます。").font(.footnote).foregroundStyle(.secondary)
            }
            Section("連携・書き出し") {
                NavigationLink { ConsultView(plot:draft) } label:{Label("AIに相談",systemImage:"bubble.left.and.bubble.right")}
                Button { export(json:true) } label:{Label("JSONを書き出す",systemImage:"square.and.arrow.up")}
                Button { export(json:false) } label:{Label("Markdownを書き出す",systemImage:"doc.text")}
                ShareLink(item:draft.markdown()) {Label("プロットを共有",systemImage:"square.and.arrow.up.on.square")}
            }
            Section("箱を膨らませる質問") {
                DisclosureGroup("考えるヒント") {
                    ForEach(["一番困っているのは誰？","何を隠している？","何を言いたいのに言えない？","相手は何を勘違いしている？","途中で何が予想外に起きる？","いちばん気まずい行動は？","誰が優位で始まり、誰が優位で終わる？","この場面を削ると何が分からなくなる？"],id:\.self) {Text($0)}
                }
            }
            Section { Button("作品を初期化",role:.destructive){showReset=true} }
        }
        .navigationTitle(draft.title).navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement:.topBarTrailing) { EditButton() } }
        .onChange(of:draft) { _,new in store.save(project.id,new) }
        .onDisappear {store.save(project.id,draft)}
        .fileExporter(isPresented:$exporting,document:doc,contentType:exportType,defaultFilename:exportName) { result in
            if case .failure = result {error="書き出しに失敗しました。"; showError=true}
        }
        .alert("形式を変更しますか？",isPresented:Binding(get:{candidateMode != nil},set:{if !$0{candidateMode=nil}})) {
            Button("箱を残す"){if let mode=candidateMode{draft.setMode(mode,replace:false)};candidateMode=nil}
            Button("初期箱に置き換える",role:.destructive){if let mode=candidateMode{draft.setMode(mode,replace:true)};candidateMode=nil}
            Button("キャンセル",role:.cancel){candidateMode=nil}
        } message:{Text("既存の箱を残すか、新しい形式の初期箱に置き換えるかを選べます。")}
        .alert("箱を削除しますか？",isPresented:Binding(get:{deleteScene != nil},set:{if !$0{deleteScene=nil}})) {
            Button("削除",role:.destructive){if let id=deleteScene{draft.scenes.removeAll{$0.id==id}};deleteScene=nil}
            Button("キャンセル",role:.cancel){deleteScene=nil}
        }
        .alert("作品を初期化しますか？",isPresented:$showReset) {
            Button("初期化",role:.destructive){draft=PlotData()}
            Button("キャンセル",role:.cancel){}
        } message:{Text("作品の入力内容を消去します。必要なら先にJSONを保存してください。")}
        .alert("書き出しエラー",isPresented:$showError){Button("OK",role:.cancel){}} message:{Text(error)}
    }
    private func metaBinding(_ key:String)->Binding<String> {
        Binding(get:{draft.meta[key,default:""]},set:{draft.meta[key]=$0})
    }
    private func duplicate(_ id:String) {
        guard draft.scenes.count<1000,let index=draft.scenes.firstIndex(where:{$0.id==id}) else{return}
        draft.scenes.insert(draft.scenes[index].duplicate(),at:index+1)
    }
    private func export(json:Bool) {
        do {
            doc=PlotFile(data:json ? try draft.json() : Data(draft.markdown().utf8))
            exportType=json ? .json : (UTType(filenameExtension:"md") ?? .plainText)
            exportName=json ? "plotbox.json" : "plotbox.md"
            exporting=true
        } catch {self.error="書き出しに失敗しました。";showError=true}
    }
}
struct PlotFieldEditor: View {
    let field: PlotField
    @Binding var text: String
    var body: some View {
        VStack(alignment:.leading,spacing:5) {
            Text(field.label).font(.caption).foregroundStyle(.secondary)
            TextField(field.prompt,text:$text,axis:.vertical)
                .lineLimit(1...8)
                .accessibilityLabel(field.label)
        }.padding(.vertical,4)
    }
}
struct SceneEditor: View {
    @Binding var scene: PlotScene
    var body: some View {
        Form {
            Section("場面情報") {
                ForEach(PlotSchema.scene.prefix(5)) { field in PlotFieldEditor(field:field,text:binding(field.id)) }
            }
            Section("場面の流れ") {
                ForEach(PlotSchema.scene.dropFirst(5)) {field in PlotFieldEditor(field:field,text:binding(field.id))}
            }
            Section { Text("基本要素 \(scene.complete)/4").foregroundStyle(.secondary) }
        }.navigationTitle(scene.label.isEmpty ? "箱の編集" : scene.label).navigationBarTitleDisplayMode(.inline)
    }
    private func binding(_ key:String)->Binding<String>{Binding(get:{scene[key]},set:{scene[key]=$0})}
}
struct PlotFile: FileDocument {
    static var readableContentTypes: [UTType] { [.json,.plainText,UTType(filenameExtension:"md") ?? .plainText] }
    var data:Data
    init(data:Data){self.data=data}
    init(configuration:ReadConfiguration)throws{self.data=configuration.file.regularFileContents ?? Data()}
    func fileWrapper(configuration:WriteConfiguration)throws->FileWrapper{ FileWrapper(regularFileWithContents:data) }
}
struct ConsultView: View {
    let plot: PlotData
    @State private var selected="このプロットの改善点を提案して。"
    @State private var copied=false
    let requests=["このプロットの改善点を提案して。","この箱書きを短編小説にして。","各場面をアニメ用の絵コンテにして。","登場人物の感情の流れを整理して。","改善案をPlotBox互換JSONにして。"]
    var body: some View {
        Form {
            Section("ChatGPTで相談") {
                Text("相談内容を選び、送る文章を確認してから共有またはコピーしてください。ご自身のChatGPTアカウントで会話に貼り付けて送れます。自動同期や外部への自動送信はありません。").font(.footnote)
                Picker("相談内容",selection:$selected){ForEach(requests,id:\.self){Text($0).tag($0)}}
                Text(plot.prompt(selected)).font(.footnote).textSelection(.enabled)
            }
            Section("送る方法") {
                ShareLink(item:plot.prompt(selected)){Label("相談文を共有",systemImage:"square.and.arrow.up")}
                Button {UIPasteboard.general.string=plot.prompt(selected);copied=true} label:{Label("相談文をコピー",systemImage:"doc.on.doc")}
                if copied {Text("コピーしました。ChatGPTの会話に貼り付けてください。").font(.footnote).foregroundStyle(.secondary)}
                Link("ChatGPTを開く",destination:URL(string:"https://chatgpt.com/")!)
            }
            Section("回答をPlotBoxに戻す") {
                Text("返ってきた互換JSONをファイルに保存し、作品一覧の「JSONから作品を取り込む」で追加できます。既存作品を上書きしません。")
                    .font(.footnote)
            }
        }.navigationTitle("AIに相談")
    }
}
struct HelpView: View {
    var body: some View {
        List {
            Section("使い方"){
                Text("＋で作品を作り、形式を選んで作品の芯と箱を入力。端末内に自動保存します。箱は並べ替え・複製・追加・削除できます。")
                Text("入力充実度は記入された基本項目の割合です。作品の質や完成度を判定する機能ではありません。")
            }
            Section("バックアップ・AI相談"){
                Text("作品はJSONファイルで保存・取り込みができます。Markdownでの共有やAI相談は、内容を確認してから自分で送信する方式です。外部サービスとの自動同期やAI API利用はありません。")
            }
            Section("プライバシー・サポート"){
                Text("作品は端末内に保存されます。アカウント登録や外部通信は不要です。共有を選択したときだけ外部アプリに渡せます。手動でバックアップしてください。")
                Link("プライバシーポリシー",destination:URL(string:"https://app-pages.onrender.com/privacy-plotbox.html")!)
                Link("サポート",destination:URL(string:"https://app-pages.onrender.com/support-plotbox.html")!)
            }
        }.navigationTitle("使い方")
    }
}
