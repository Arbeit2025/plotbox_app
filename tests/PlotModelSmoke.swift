import Foundation
@main struct Smoke {
 static func main() throws {
    precondition(PlotMode.allCases.map{$0.labels.count} == [10,5,8,8,3])
    var p=PlotData()
    precondition(p.scenes.count==5 && p.score==0)
    p.meta["title"]="テスト"
    p.scenes[0].desire="願う"
    p.scenes[0].obstacle="障害"
    p.scenes[0].action="行動"
    p.scenes[0].result="結果"
    precondition(p.scenes[0].complete==4 && p.score==19)
    precondition(p.scenes[0].duplicate().id != p.scenes[0].id)
    let original=p.scenes
    p.setMode(.long,replace:false)
    precondition(p.scenes==original)
    p.setMode(.eight,replace:true)
    precondition(p.scenes.count==8)
    let roundtrip=try PlotData.imported(p.json())
    precondition(roundtrip==p)
    let web=Data(#"{"mode":"five","meta":{"title":"互換"},"scenes":[{"id":"same","label":"異変","memo":"日本語"},{"id":"same","label":"反応"}]}"#.utf8)
    let imported=try PlotData.imported(web)
    precondition(imported.title=="互換" && imported.scenes[0].memo=="日本語")
    precondition(imported.scenes[0].id != imported.scenes[1].id)
    precondition(imported.markdown().contains("日本語"))
    precondition(imported.prompt("改善して").contains("改善して"))
    do { _=try PlotData.imported(Data(#"{"mode":"bad","meta":{},"scenes":[]}"#.utf8)); fatalError("invalid mode accepted") } catch {}
    do { _=try PlotData.imported(Data(#"{"mode":"five","meta":{"title":7},"scenes":[]}"#.utf8)); fatalError("invalid title accepted") } catch {}
    print("PlotBox model smoke tests passed.")
 }
}
