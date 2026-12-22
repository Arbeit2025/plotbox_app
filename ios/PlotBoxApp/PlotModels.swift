import Foundation

enum PlotMode: String, Codable, Identifiable, CaseIterable {
    case simple, five, eight, emotion, long
    var id: String { rawValue }
    var title: String {
        switch self {
        case .simple: return "超簡易"
        case .five: return "短編5箱"
        case .eight: return "8箱"
        case .emotion: return "感情の箱"
        case .long: return "長編三層"
        }
    }
    var hint: String {
        switch self {
        case .simple: return "物語全体の骨組みを先に決める。自由に箱を追加できます。"
        case .five: return "キャラクター短編向け。異変→反応→悪化→本音→決着。"
        case .eight: return "一章や長めの短編向け。事件と対処、失敗、決断まで。"
        case .emotion: return "人物の否認や露呈を軸に、感情の変化を追います。"
        case .long: return "大箱・中箱・小箱で章や場面を管理します。"
        }
    }
    var labels: [String] {
        switch self {
        case .simple: return ["始まり","きっかけ","目的","障害","悪化","最大の危機","決断","結末","変化","余韻・オチ"]
        case .five: return ["異変","反応","悪化","本音","決着"]
        case .eight: return ["日常","予兆","事件","最初の対処","失敗・悪化","真相・本音","決断・対決","結末"]
        case .emotion: return ["平常","刺激","否認","抵抗","破綻","露呈","受容","新しい関係"]
        case .long: return ["大箱：物語全体","中箱：第1章","小箱：第1場面"]
        }
    }
}
struct PlotField: Identifiable {
    let id: String
    let label: String
    let prompt: String
}
enum PlotSchema {
    static let meta: [PlotField] = [
        .init(id:"title",label:"タイトル・仮題",prompt:"物語の名前"),
        .init(id:"logline",label:"一行でいうと",prompt:"誰が何を望み、何に邪魔され、どうなる話？"),
        .init(id:"hero",label:"主人公",prompt:"人物の名前"),
        .init(id:"want",label:"欲しいもの",prompt:"主人公が本当に欲しいもの"),
        .init(id:"fear",label:"怖いもの",prompt:"失いたくないもの"),
        .init(id:"belief",label:"勘違い・思い込み",prompt:"本人が信じ込んでいること"),
        .init(id:"startState",label:"物語の始まり",prompt:"最初の状態"),
        .init(id:"endChange",label:"物語の変化",prompt:"最後は何が変わる？"),
        .init(id:"crisis",label:"最大の危機",prompt:"失いそうになるもの"),
        .init(id:"ending",label:"余韻・オチ",prompt:"読後に残す最後の場面")
    ]
    static let scene: [PlotField] = [
        .init(id:"label",label:"箱の名前",prompt:"場面の名前"),
        .init(id:"place",label:"場所",prompt:"例：リビング"),
        .init(id:"time",label:"時間",prompt:"例：夕方"),
        .init(id:"pov",label:"視点人物",prompt:"誰の視点？"),
        .init(id:"emotionStart",label:"開始時の感情",prompt:"例：余裕"),
        .init(id:"desire",label:"この場面で人物が欲しいもの",prompt:"何を得たい？"),
        .init(id:"obstacle",label:"邪魔するもの",prompt:"人物・状況・誤解・内面の抵抗"),
        .init(id:"action",label:"人物が取る行動",prompt:"欲望のために何をする？"),
        .init(id:"result",label:"その結果",prompt:"成功・失敗・予想外の変化"),
        .init(id:"next",label:"次の場面につながる問題",prompt:"何が未解決？"),
        .init(id:"emotionEnd",label:"終了時の感情",prompt:"例：安心、焦り"),
        .init(id:"memo",label:"メモ",prompt:"台詞・伏線・描写")
    ]
}
struct PlotScene: Codable, Identifiable, Equatable {
    var id: String
    var label = ""
    var place = ""
    var time = ""
    var pov = ""
    var desire = ""
    var obstacle = ""
    var action = ""
    var result = ""
    var next = ""
    var emotionStart = ""
    var emotionEnd = ""
    var memo = ""
    init(label: String) { self.id = UUID().uuidString; self.label = label }
    init(from decoder: Decoder) throws {
        let fields = try decoder.singleValueContainer().decode([String:String].self)
        id = fields["id"] ?? UUID().uuidString
        for field in PlotSchema.scene { self[field.id] = fields[field.id] ?? "" }
    }
    subscript(key: String) -> String {
        get {
            switch key {
            case "label": return label
            case "place": return place
            case "time": return time
            case "pov": return pov
            case "desire": return desire
            case "obstacle": return obstacle
            case "action": return action
            case "result": return result
            case "next": return next
            case "emotionStart": return emotionStart
            case "emotionEnd": return emotionEnd
            case "memo": return memo
            default: return ""
            }
        }
        set {
            switch key {
            case "label": label = newValue
            case "place": place = newValue
            case "time": time = newValue
            case "pov": pov = newValue
            case "desire": desire = newValue
            case "obstacle": obstacle = newValue
            case "action": action = newValue
            case "result": result = newValue
            case "next": next = newValue
            case "emotionStart": emotionStart = newValue
            case "emotionEnd": emotionEnd = newValue
            case "memo": memo = newValue
            default: break
            }
        }
    }
    var complete: Int { [desire,obstacle,action,result].filter { !$0.trimmed.isEmpty }.count }
    func duplicate() -> Self {
        var copy = self
        copy.id = UUID().uuidString
        copy.label += "（複製）"
        return copy
    }
}
extension String {
    var trimmed: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}
struct PlotData: Codable, Equatable {
    var mode: PlotMode = .five
    var meta: [String:String] = [:]
    var scenes: [PlotScene] = PlotMode.five.labels.map { PlotScene(label: $0) }
    var title: String { let v = meta["title",default:""].trimmed; return v.isEmpty ? "無題のプロット" : v }
    var score: Int {
        let core = ["title","logline","hero","want","startState","endChange","ending"]
        let filled = core.filter { !meta[$0,default:""].trimmed.isEmpty }.count + scenes.reduce(0) { $0 + $1.complete }
        return Int((Double(filled) / Double(core.count + scenes.count * 4) * 100).rounded())
    }
    mutating func setMode(_ value: PlotMode, replace: Bool) {
        mode = value
        if replace || scenes.isEmpty { scenes = value.labels.map { PlotScene(label:$0) } }
    }
    func json() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted,.sortedKeys,.withoutEscapingSlashes]
        return try encoder.encode(self)
    }
    static func imported(_ data: Data) throws -> Self {
        guard data.count <= 5_000_000 else { throw PlotError.tooLarge }
        var plot = try JSONDecoder().decode(Self.self, from: data)
        guard plot.scenes.count <= 1000 else { throw PlotError.tooLarge }
        plot.meta = plot.meta.filter { key,_ in PlotSchema.meta.contains { $0.id == key } }
        var seen = Set<String>()
        for i in plot.scenes.indices {
            if plot.scenes[i].id.isEmpty || !seen.insert(plot.scenes[i].id).inserted {
                plot.scenes[i].id = UUID().uuidString
                seen.insert(plot.scenes[i].id)
            }
        }
        return plot
    }
    func markdown() -> String {
        var out = "# \(title)\n\n**形式:** \(mode.title)\n\n## 作品の芯\n"
        for field in PlotSchema.meta.dropFirst() {
            out += "\n- **\(field.label):** \(meta[field.id,default:""])"
        }
        out += "\n\n## 箱書き\n"
        for (index, scene) in scenes.enumerated() {
            out += "\n### \(index+1). \(scene.label)\n"
            for field in PlotSchema.scene.dropFirst() {
                if !scene[field.id].trimmed.isEmpty { out += "\n- **\(field.label):** \(scene[field.id])" }
            }
            out += "\n"
        }
        return out
    }
    func prompt(_ request: String) -> String {
        "PlotBoxで作ったプロットです。\n\(request)\n元の設定を尊重し、変更案は区別してください。\n\n" + markdown()
    }
}
enum PlotError: Error { case tooLarge }
struct PlotProject: Codable, Identifiable, Equatable {
    var id = UUID()
    var updated = Date()
    var plot = PlotData()
}
