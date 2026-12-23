# PlotBox iOS

iPhone単体で使える、独立したSwiftUIのネイティブ創作アプリ。5形式・作品一覧・作品の芯・箱書き・並べ替え・複製・削除・入力充実度・自動端末保存・JSONバックアップ・取り込み・Markdown・iOS共有を実装。AI相談は利用者が相談文を選び共有またはコピーしてChatGPTへ送る方式。自動同期、APIによる生成、外部アップロード、アカウント認証は未実装。

- Bundle ID: com.arbeit.plotbox
- Version: 1.0
- App Store Connect: 6850834858
- 内部テストとは別にApp Store用候補のビルドを手動実行できる。審査提出はApp Store Connectで別途実施する。

プライバシーポリシー: https://app-pages.onrender.com/privacy-plotbox.html  
サポート: https://app-pages.onrender.com/support-plotbox.html

テスト：`swiftc ios/PlotBoxApp/PlotModels.swift tests/PlotModelSmoke.swift -o /tmp/plotbox-smoke && /tmp/plotbox-smoke`。
アプリアイコンは紫地に白い閉じた立方体（`tools/plotbox-icon.png`）。`python3 tools/generate-icon.py` でアセットカタログへコピー・形式検証。CIの前処理に含む。

設計の参考にした[Web版 PlotBox](https://arbeit2025.github.io/plotbox/)はMITライセンス。iOS版は独立して動作し、Web版の利用や連携を前提としない。既存のJSONファイル互換性は維持し、元のWeb版は変更しない。iOS版のソースは非公開。