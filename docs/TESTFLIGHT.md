# PlotBox iOS 内部TestFlight配信記録

## 2026-12-23 JST — 1.0 (1)

- ソース: [061e296](https://github.com/Arbeit2025/plotbox_app/commit/061e29643f9505f0be795d72b5f919874e010933)（公開向けの一般的な「AIに相談」「ChatGPTで相談」表記、個人アカウントに依存しない案内）。Web版は変更なし。
- 初回Codemagic #1: Swift export処理でcatch変数のシャドーイングにより失敗。モデルスモークテストは合格し、Appleへのアップロードはなし。
- [Codemagic #2](https://codemagic.io/app/6b2ace88cf1bfaffc3b8a5bb/build/6b2ad167c27e67b17a6a0803): 無料Mac mini M2、Xcode 27.1、04:40開始、3分16秒、Finished。モデルスモークテスト・unsigned iOS Simulatorコンパイル・内部専用署名IPAの検証・本人限定配信ガード・Publishingが成功。IPA 243.75 KB。
- Apple TestFlight: 04:46:51 JSTに公式招待メール。05:05 JST時点で内部グループ1テスター・1ビルド、Installed 1.0 (1) を確認。外部テスト・Apple正式審査・一般公開は行っていない。
- 5種のプロット形式、作品管理・箱編集・端末内保存・Web互換JSON入出力・Markdown・AI相談文の共有/コピー。ChatGPTへはユーザーが選択して手動共有する方式で、直接連携・自動同期は未実装。実機で各画面や編集・再起動後保存・データ交換の挙動は未検証（インストールのみ確認）。
- 今後一般公開を前提に設計。公開前にプライバシー・サポートURL・機能動作・外部サービスへの送信に関する説明と審査用資料を確認。実際のストア審査提出は別指示。
