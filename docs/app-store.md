# App Store 提出の準備

> 名前・説明・キーワードなどの正本は `docs/app-store.json`（`.github/workflows/asc.yml` の metadata が App Store Connect に API で入れる）。ここは審査の危険と、本人がすることの記録。

| 項目 | 内容 |
|---|---|
| Bundle ID | com.enludus.daily.038 |
| アプリ名 | 雪山のぼりソリティア / Summit Solitaire（AI が決めた。本人の許可 2026-11-04） |
| サポート URL | https://github.com/enludus-daily/app-20261216-summit-solitaire/issues |
| プライバシーポリシー URL | https://github.com/enludus-daily/app-20261216-summit-solitaire/blob/main/PRIVACY.md |
| 年齢区分の答え | 下書き：すべて「なし」（カードと登山の絵だけ。暴力・ギャンブル（お金や賞品を賭けない。カードは数をつなぐだけ）・Web・生成 AI・ユーザー作成コンテンツなし）。API では入れないので本人が入力 |
| 輸出コンプライアンス | `ITSAppUsesNonExemptEncryption = NO`（標準の暗号だけ。ビルドの答えは asc が NO で入れる） |

## 審査の危険

- 4.3(b) の種類に当たらない理由：道具ではなく、決まりのあるカードゲーム（30 山＋毎日かわる 60 配り、解き手で確かめた中身、天気・体力・山小屋の判断）
- 既存のアプリとの意味のある違い：山を飾りにしたカードのソリティアはあるが、標高・体力・天気の予報を読んで札を取る順を決める「登山」の型は見当たらない
- 長く使える価値（4.2）：毎日の山と続けた日数、登った標高の合計、11 山目からの天気の読み
- 他社の名前・商標・見た目を使っていないか：使っていない（1 つ違いでつなぐ仕組みだけを借り、名前・絵は自作。キーワードにも他社の名前なし。「ソリティア」は一般の遊びの名前）
- Apple Intelligence を使う場合、使えない端末での動き：使わない

## 収益の道筋（本人が選ぶ）

- 選んだ形：**買い切りの Pro ¥480**（`com.enludus.daily.038.pro`、家族共有あり。StoreKit 2・`Configuration.storekit`）
- 理由：中身は「山の追加・もどす・上着の色」の解放で、あとから増え続けるものではない（サブスクにする理由がない）。詳しくは README の「課金」
- App 内課金の商品は App Store Connect の App ができてから `asc.yml` の products で作る（枠 038 の App が無いため未作成）

## App プライバシーの答え（下書き。申告は本人。公開 API がない）

- データの収集：**なし**（根拠：通信しない、解析・広告 SDK なし、保存は端末の UserDefaults だけ）
- トラッキング：なし
- Privacy manifest：`App/Resources/PrivacyInfo.xcprivacy`（UserDefaults: CA92.1）

## スクリーンショット

CI の artifact `screenshots`（iPhone Duo のシミュレータ）。足りない画面は本人と相談。

## 本人がすること

- [ ] App プライバシーを申告する（API がない）
- [ ] 年齢区分を答える
- [ ] TestFlight で動作を確かめる（内部テストのグループ `daily-internal` に自動で配信される）
- [ ] スクリーンショットを確かめる
- [ ] 審査に提出する
