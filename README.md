# PlotBox iOS

既存の[Web版 PlotBox](https://arbeit2025.github.io/plotbox/)をベースにした、iPhone向けSwiftUIのネイティブアプリ。5形式・作品一覧・作品の芯・箱書き・並べ替え・複製・削除・入力充実度・自動端末保存・Webと互換JSON・Markdown・iOS共有を実装。AI相談は利用者が相談文を選び共有またはコピーしてChatGPTへ送る方式。自動同期、APIによる生成、外部アップロード、アカウント認証は未実装。

- Bundle ID: com.arbeit.plotbox
- Version: 1.0
- App Store Connect: 6850834858
- 内部テストのみ、App Store申請なし。

テスト：`swiftc ios/PlotBoxApp/PlotModels.swift tests/PlotModelSmoke.swift -o /tmp/plotbox-smoke && /tmp/plotbox-smoke`。
アプリアイコンは紫地に白い閉じた立方体（`tools/plotbox-icon.png`）。`python3 tools/generate-icon.py` でアセットカタログへコピー・形式検証。CIの前処理に含む。

Web版はMITライセンス。iOS版はユーザー専用非公開リポジトリ。元のWeb版は変更しない。