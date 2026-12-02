<div align="center">

[简体中文](README.md) · [English](README.en.md) · **日本語**

<img src="Assets/AppIcon/AppIcon-1024.png" width="128" alt="rustdesk-snug アイコン">

# rustdesk-snug

**Make Your Remote Mac Native on Any Device**

リモート Mac の表示と操作を強化<br>デバイスごとに専用の画面 · タッチとデスクトップの 2 つのモード · App ライブラリ

<p>対応リモートアプリ<br><a href="https://github.com/rustdesk/rustdesk"><b>RustDesk</b></a>&emsp;&emsp;<a href="https://uuyc.163.com/"><img src="https://dl.zephyrxiang.com/snug/media/remote-uu.7b92201d.png" width="40" align="absmiddle" alt=""> <b>UU远程</b></a>&emsp;&emsp;<a href="https://github.com/kunkundi/crossdesk"><img src="https://dl.zephyrxiang.com/snug/media/remote-crossdesk.0ffdb226.png" width="40" align="absmiddle" alt=""> <b>CrossDesk</b></a>&emsp;&emsp;<a href="https://www.asklink.com"><img src="https://dl.zephyrxiang.com/snug/media/remote-asklink.3cf3e6ce.png" width="40" align="absmiddle" alt=""> <b>AskLink</b></a></p>

[プロジェクトリポジトリ](https://github.com/TangSY/rustdesk-snug) ![Apple Silicon · Intel](https://img.shields.io/badge/Apple%20Silicon%20%C2%B7%20Intel-Universal-success) ![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue) [![License MIT](https://img.shields.io/badge/License-MIT-green)](LICENSE)

<p><sub>上流 Snug の Trendshift 実績</sub><br>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/daily?language=Swift" alt="Trendshift · Swift #1 Repository Of The Day" width="250" height="55"></a>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/weekly?language=Swift" alt="Trendshift · Swift #1 Repository Of The Week" width="250" height="55"></a>
  <a href="https://trendshift.io/repositories/355549?utm_source=trendshift-badge&amp;utm_medium=badge&amp;utm_campaign=badge-trendshift-355549" target="_blank" rel="noopener noreferrer"><img src="https://trendshift.io/api/badge/trendshift/repositories/355549/daily" alt="Trendshift #21 Repository Of The Day" width="250" height="55"></a>
</p>

[ダウンロード](#download) · [クイックスタート](#quick-start) · [専用の画面](#screens) · [2 つのモード](#modes) · [タッチモード](#touch) · [デスクトップモード](#desktop) · [比較](#compare) · [制限事項](#limits) · [開発](#development)

<br>

<img src="https://dl.zephyrxiang.com/snug/media/hero-architecture.e4ceb0af.png" width="92%" alt="図：rustdesk-snug はスマートフォン・タブレット・コンピュータそれぞれのために Mac 上に画面を作成し、リモートデスクトップアプリを通じて各デバイスいっぱいに表示します">
<p><sub>▶ <a href="https://dl.zephyrxiang.com/snug/media/phone-demo.a97e46d1.mp4">HD デモ動画を見る</a></sub></p>

</div>

<img src="https://dl.zephyrxiang.com/snug/media/notice-banner-ja.36741da8.png" width="100%" alt="お知らせ">

| 日付 | お知らせ |
| :--- | :--- |
| **2026‑12‑02** | **RustDesk に対応**。公式 [RustDesk](https://github.com/rustdesk/rustdesk) から Mac に接続すると、仮想画面を自動で作成できます。画面を切り替えると、App ライブラリ、ウィンドウの切り替え、スクリーンショットの切り抜きが使えます。タッチとスクロールの操作は [RustDesk ガイド](docs/remotes/rustdesk.md) を参照してください。 |
| **2026‑12‑02** | ✨ **タッチ・デスクトップの 2 つのモード**：画面ごとにタッチモードまたはデスクトップモードを選べるようになりました。デバイスには依存しません。Magic Keyboard を接続した iPad や、キーボード・マウスを接続したスマートフォンではデスクトップモードを選ぶと、黒帯なしで画面いっぱいに表示し、複数のウィンドウを自由に配置できます。[2 つのモード](#modes)を参照してください。 |
| **2026‑11‑30** | 🆕 **AskLink に対応**：[AskLink](https://www.asklink.com)（连连控）に対応しました。画面と App ライブラリは UU远程 と同じです。AskLink は 1 本指のスワイプを表示の移動に使うため、スクロールは長押ししてからドラッグに変わります。[ネイティブなジェスチャー](#ネイティブなジェスチャー)を参照してください。初回の設定は[クイックスタート](#quick-start)を参照してください。 |
| **2026‑11‑23** | 🆕 **CrossDesk に対応**：無料・オープンソースのリモートデスクトップアプリ [CrossDesk](https://github.com/kunkundi/crossdesk) に対応しました。画面、ネイティブなジェスチャー、App ライブラリは UU远程 と同じです。初回の設定は[クイックスタート](#quick-start)を参照してください。 |
| **2026‑11‑18** | 💎 **UU远程 の VIP 会員の方へ**：2026 年 12 月 1 日より、UU远程 はマルチディスプレイおよび仮想ディスプレイ機能を VIP に移行します。rustdesk-snug は仮想ディスプレイ上に構築されています。もし UU远程 の VIP 会員であれば、ぜひお試しください。 |
| **2026‑11‑18** | 🤝 **私たちの立場**：rustdesk-snug は独立したコミュニティプロジェクトであり、UU远程 とは商業的なつながりはありません。購読するかどうかは UU远程 そのものについての判断であり、rustdesk-snug のためだけに購読する必要はありません。連携部分は差し替え可能なアダプター層に切り出してあるため、他のアプリへの対応を追加する PR やフォークでの独自対応を歓迎します（[開発](#development)を参照）。 |

> [aoyamashou/UUyc-companion](https://github.com/aoyamashou/UUyc-companion)（AoyamaShou 作の UU Remote Companion、MIT ライセンス）を引き継いだもので、元の著作権表示とコミット履歴を完全に保持しています。2.0 でスマートフォン画面を中心に再設計し、2.6 でタブレットとコンピュータに拡張し、2.12 から画面ごとにタッチモードとデスクトップモードを選べるようになりました。

<h1 id="download">📥 ダウンロード</h1>

正式版が公開されたら、[このプロジェクトのリリースページ](https://github.com/TangSY/rustdesk-snug/releases)から `rustdesk-snug-<バージョン>.dmg` をダウンロードできます。[ソースからのインストール](#development)も可能です。rustdesk-snug をインストールするのは操作対象の Mac のみです。操作する側のデバイスでは、対応するリモートアプリを使います。

<details>
<summary>UU Remote Companion からの移行</summary>

2 つのアプリは同時に実行すると競合し、rustdesk-snug は起動時に古いアプリの終了を促します。その watchdog ヘルパーが有効になっていた場合は、次のコマンドも実行してください：

```bash
launchctl bootout gui/$(id -u)/com.corndog.uudisplay.watchdog-agent
rm ~/Library/LaunchAgents/com.corndog.uudisplay.watchdog-agent.plist
```

</details>

<br>

<h1 id="quick-start">🚀 クイックスタート</h1>

お使いのリモートアプリの列に沿って設定します。初回の設定後は、普段どおり接続するだけです。

| 手順 | <img src="https://dl.zephyrxiang.com/snug/media/remote-uu.7b92201d.png" width="20" align="absmiddle" alt=""> UU远程 | <img src="https://dl.zephyrxiang.com/snug/media/remote-crossdesk.0ffdb226.png" width="20" align="absmiddle" alt=""> CrossDesk | <img src="https://dl.zephyrxiang.com/snug/media/remote-asklink.3cf3e6ce.png" width="20" align="absmiddle" alt=""> AskLink | RustDesk |
| :--- | :--- | :--- | :--- | :--- |
| 1. アプリ | Mac とスマートフォンに [UU远程](https://uuyc.163.com/) をインストール | Mac とスマートフォンに [CrossDesk](https://github.com/kunkundi/crossdesk) をインストール | Mac とスマートフォンに [AskLink](https://www.asklink.com) をインストール | Mac とスマートフォンに公式版の [RustDesk](https://github.com/rustdesk/rustdesk) をインストール |
| 2. rustdesk-snug | Mac に rustdesk-snug をインストールして開き、ウェルカム画面の案内に従ってアクセシビリティ権限を許可（macOS 27 で名称変更） | 同左 | 同左 | 同左 |
| 3. 画面 | 操作不要。接続時に自動で作成 | 設定の「画面」ページで「提前准备虚拟屏」（仮想画面を事前に準備）をオンにすると画面がオンラインになります。続いて Mac の CrossDesk を終了して再度開く | 設定の「画面」ページで「提前准备虚拟屏」（仮想画面を事前に準備）をオンにすると画面がオンラインになります | 既定のスマートフォン画面を有効にする。接続が許可されると自動で作成されます |
| 4. スマートフォン | 操作不要 | マウスモードを絶対マウスに設定（既定は相対マウス） | 接続のたびに入力モードをタッチに設定（既定はカーソル） | 接続後にタッチモードを選択。[タッチとスクロールの設定](docs/remotes/rustdesk.md#本机验证)（中国語）を参照 |
| 5. 接続 | Mac に接続し、画面リストで「rustdesk-snug 手机屏」を選択 | Mac に接続し、フローティングメニューのディスプレイ一覧で「rustdesk-snug 手机屏」を選択 | Mac に接続し、コントロールパネルでディスプレイを切り替えて最後の項目を選択（一覧に画面名は表示されません） | 接続が許可されたら、下部ツールバーのディスプレイ一覧で新しいスマートフォン画面を選択 |
| 6. 使用 | スマートフォン画面に App ライブラリが表示され、アプリやウィンドウをタップすると画面いっぱいに表示 | 同左 | 同左。スクロールは約 0.5 秒長押ししてからドラッグ（[ネイティブなジェスチャー](#ネイティブなジェスチャー)を参照） | App ライブラリでウィンドウをタップすると画面いっぱいに表示 |

- **タブレット、コンピュータ、横向きのスマートフォン**：先に設定の「画面」ページで画面を追加し、接続後にその画面を選択
- **キーボード・マウスで操作**：その画面をデスクトップモードに切り替え。[2 つのモード](#modes)を参照
- **画質**：リモートアプリの画質を最高に設定。それでもタブレットで柔らかく見える場合は、解像度を「最清晰」（最も鮮明）に合わせます。[解像度](#解像度)を参照
- **CrossDesk・AskLink**：再起動・再接続のタイミングは[既知の制限](docs/limitations.ja.md)を参照

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/welcome.17a77714.png" width="30%" alt="ウェルカムウィンドウ：仕組みとアクセシビリティ権限"> <img src="https://dl.zephyrxiang.com/snug/media/settings-general.c04ca618.png" width="30%" alt="設定の「一般」ページ：ログイン時に起動、権限、ソフトウェアアップデート"><br><sub>ウェルカムウィンドウ · 設定：一般</sub></p>

<br>

<h1 id="screens">📐 デバイスごとに専用の画面</h1>

リモートデスクトップアプリはデスクトップ全体を操作側デバイスに合わせて縮小します。縦横比が合わないと黒帯が残り、文字やコントロールも小さくなります。rustdesk-snug は操作側デバイスごとに縦横比の合った画面を追加し、機種に応じて比率とサイズを決めます。画面上の操作方法は[モード](#modes)で決まり、デバイスには依存しません。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/compare-uu-original.cf4158d1.png" width="36%" alt="UU远程 単体：デスクトップ全体がスマートフォンに縮小されている"> <img src="https://dl.zephyrxiang.com/snug/media/phone-claude-code.93e21d9d.png" width="36%" alt="rustdesk-snug：ウィンドウが画面いっぱいに表示され、文字が大きい"><br><sub>同じ内容 · 左：UU远程 単体 · 右：rustdesk-snug</sub></p>

| 画面 | 比率とサイズ | 既定のモード |
| :--- | :--- | :--- |
| スマートフォン · 縦向き / 横向き | 機種ごとに計算、リモートアプリのツールバーを避ける、2x HiDPI | タッチ |
| タブレット · 横向き / 縦向き | 機種ごとに計算、文字はネイティブよりやや大きい | タッチ |
| コンピュータ · 横向き | 操作側コンピュータの解像度。MacBook のノッチ領域は空けたまま、ピクセル等倍 | デスクトップ |

### 画面の追加

最大 4 画面まで、それぞれ個別にオン・オフ可能。オフにした画面はセッション中に作成されません。接続後、リモートアプリの画面リストで使用する画面を選択します。

| 設定 | 詳細 |
| :--- | :--- |
| デバイス | スマートフォン、タブレット、コンピュータ。比率と既定のモードを決定 |
| 機種 | 19 ブランドのスマートフォン 785 機種とタブレット 46 機種、さらに Mac 13 機種と一般的なコンピュータ解像度 9 種を内蔵。縦横比（例：9×20）や解像度（例：1920×1080）のカスタム指定も可能。変更は即座に反映され、再接続は不要 |
| 向き | 縦向きまたは横向き。画面の追加時に選択。縦横両方で使う場合は 1 画面ずつ用意し、画面の詳細からもう一方の向きをワンクリックで追加 |
| 名前 | リモートアプリの画面リストに表示され、識別しやすくなります |
| モード | タッチまたはデスクトップ。いつでも切り替え可能。[2 つのモード](#modes)を参照 |

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-add-screen.f8d1c63d.png" width="46%" alt="画面を追加：デバイス、向き、機種、名前"> <img src="https://dl.zephyrxiang.com/snug/media/phone-models.5507b361.png" width="30%" alt="機種ページ：現在の機種、カスタム縦横比、ブランド別の機種"><br><sub>左：画面を追加 · 右：機種はブランド別、カスタム縦横比にも対応</sub></p>

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-screens-remote.2478d370.png" width="43%" alt="セッション中の rustdesk-snug 設定の「画面」ページ：画面リストとメインディスプレイに設定"> <img src="https://dl.zephyrxiang.com/snug/media/uu-screen-list.a161e201.png" width="46%" alt="4 つの rustdesk-snug 画面を表示する UU远程 の画面メニュー"><br><sub>左：rustdesk-snug 設定の画面リスト · 右：セッション中の UU远程 の画面リスト</sub></p>

> ディスプレイのない Mac mini・Mac Studio：rustdesk-snug の画面がシステムの既定画面を置き換え、操作側デバイスの解像度で完全なデスクトップを提供します。

### 解像度

スマートフォン・タブレット画面の既定の幅は、モバイル向けの文字サイズに合わせています。1 画面により多くの内容を表示したいときは、縦横比を保ったまま解像度を上げられます。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/settings-resolution.7d1a561b.png" width="56%" alt="解像度の調整ウィンドウ：画面全体のプレビュー、ポイント数と鮮明さ、スライダー"> <img src="https://dl.zephyrxiang.com/snug/media/phone-resolution.f16f53e9.png" width="25%" alt="スマートフォン画面の解像度ページ：プレビュー、ポイント数と鮮明さ、スライダー"><br><sub>左：設定の調整ウィンドウ（iPad 横向き）· 右：スマートフォン画面の解像度ページ</sub></p>

- **プレビューしてから適用**：スライダーのドラッグで変わるのはプレビューのみ。「应用」（適用）で約 0.5 秒後に反映され、画面は切断されません
- **最も鮮明**：配信ピクセルが操作側デバイスの画面と一致する段階をスライダー上に表示。これより下ではやや柔らかく、上では表示内容が増えるのみ
- **入口**：設定の画面詳細にある「分辨率 · 调整…」（解像度 · 調整…）、またはタッチモードの画面の「屏幕设置」（画面設定）。画面ごと、縦横ごとに個別に保存され、機種を変更すると既定に戻ります

### メインディスプレイに設定

任意、既定ではオフ。設定の「画面」ページの下部にあります。選択した画面は Mac のメインディスプレイとしてその場に留まり、UU远程 と AskLink は接続のたびにその画面に到達し、メニューバー、Dock、元のメインディスプレイにあったウィンドウも一緒に表示されます。

- **トレードオフ**：Dock、新しいウィンドウ、システム警告、ロック画面のログインプロンプトはすべてこの画面に表示され、Mac 本体では見えません。セッション中に Mac がロックされた場合は、操作側デバイスから解除できます。ディスプレイのない Mac や主にリモートで使う Mac 向け
- **オフにする方法**：設定で「不改」（変更しない）に戻す、メニューバーの「取消设为主屏」（メインディスプレイ設定を取消）、またはこの画面の画面設定にある「取消主屏」（メインを取消）。Mac で再び作業する前にオフにしてください
- **セッション終了時**：画面とその上のウィンドウはそのまま残り、次の接続に備えます。設定をオフにするか rustdesk-snug を終了すると、ウィンドウが戻り、メインディスプレイと配置が復元されます

常駐する理由：[仕組み](docs/how-it-works.md#设为主屏)（中国語）

<br>

<h1 id="modes">🔀 2 つのモード</h1>

各画面で「触摸」（タッチ）または「桌面」（デスクトップ）モードを選べます。デバイスには依存しません。タッチモードは指での操作向け、デスクトップモードはキーボード、マウス、トラックパッド向けです。

| | ✋ タッチ | 🖥 デスクトップ |
| :--- | :--- | :--- |
| 利用シーン | スマートフォンの縦持ち・横持ち、タブレットを指やスタイラスで操作 | コンピュータからのリモート操作、Magic Keyboard を接続した iPad、キーボード・マウスを接続したスマートフォンやタブレット |
| ウィンドウ | 1 つのウィンドウが画面全体を占有 | 黒帯なしで画面いっぱいに表示。複数のウィンドウを元のサイズのまま自由に配置 |
| 操作 | リモートアプリごとに異なります。[ネイティブなジェスチャー](#ネイティブなジェスチャー)を参照 | タップとドラッグはマウスとして処理し、ジェスチャーは変換しない |
| 文字サイズ | ターミナルとコードエディタで個別に調整可能。スマートフォンでは既定で拡大 | 変更しない。アプリ内で ⌘+ / ⌘− で拡大縮小 |
| App ライブラリ | 画面のホームページ | 左端の細いタブから開く |
| スクリーンショット | 対応 | 非対応 |
| 既定の対象 | スマートフォン、タブレット | コンピュータ |

- **使い方に応じて切り替え**：未選択の場合はデバイスの種類に従います。同じ iPad でも、指で操作するときはタッチ、Magic Keyboard を接続したらデスクトップに
- **3 か所で切り替え、即時反映**：設定の画面詳細、タッチモードの画面の画面設定、デスクトップモードの App ライブラリ上部。再接続は不要で、切り替え前に画面上のウィンドウが元に戻ります

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-screen-settings.9617ffca.png" width="30%" alt="画面設定：モード、機種、解像度、この画面を抜ける"> <img src="https://dl.zephyrxiang.com/snug/media/settings-screen-detail.00631a7c.png" width="46%" alt="設定の画面詳細：機種、向き、解像度、モード"><br><sub>左：タッチモードの画面の画面設定 · 右：設定の画面詳細</sub></p>

<br>

<h1 id="touch">✋ タッチモード</h1>

1 つのウィンドウが画面いっぱいに表示され、タッチ操作は iPhone のジェスチャーに変換されます。App ライブラリが画面のホームページです。

**利用シーン**：スマートフォンの縦持ち・横持ち、タブレットを指やスタイラスで操作、外出先などキーボードとマウスを持ち歩けない場面。

### App ライブラリ

モバイルデバイスから Mac のアプリを管理：検索、起動、切り替え、新規作成、閉じる、終了まで、デスクに戻ることなく行えます。

- **実行中**（「运行中」）：実行中のアプリごとに 1 枚のカードを表示し、その下にウィンドウを一覧表示。どのディスプレイや Space にあっても、全画面でも最小化されていても、ここで見つかります
- **すべて**（「全部」）：Mac 上のすべてのアプリのグリッド。実行中でないアプリをタップすると起動します
- **検索**：アプリ名とウィンドウタイトルを、中国語、英語、フルピンイン、ピンイン頭文字で検索。「bwl」でメモ（「备忘录」）が見つかります
- **2 カラム**：横向きのスマートフォンとタブレットでは、左にアプリ、右に選択したアプリのウィンドウ

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-library-running.222fe1ef.png" width="30%" alt="実行中：アプリごとに 1 枚のカード、その下にウィンドウ"> <img src="https://dl.zephyrxiang.com/snug/media/phone-library-all.97e5e2a0.png" width="30%" alt="すべて：Mac 上のすべてのアプリのグリッド"> <img src="https://dl.zephyrxiang.com/snug/media/phone-library-search.379c0db4.png" width="30%" alt="検索：bwl でメモが見つかる"><br><sub>実行中 · すべて · ピンイン頭文字検索</sub></p>

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-landscape-library.6c891790.png" width="52%" alt="横向きのスマートフォン：左にアプリ、右に選択したアプリのウィンドウ"> <img src="https://dl.zephyrxiang.com/snug/media/tablet-landscape-library.dabd1b2a.png" width="41%" alt="横向きのタブレット：左にアプリ、右に選択したアプリのウィンドウ"><br><sub>2 カラム · 横向きのスマートフォン · タブレット</sub></p>

| 操作 | 方法 |
| :--- | :--- |
| 開く | ウィンドウをタップすると画面いっぱいに表示。アプリをタップすると最近使ったウィンドウを開く |
| 新規作成 | アプリのカードの「新窗口」（新しいウィンドウ）をタップ。画面の幅で開きます |
| 閉じる・終了 | ウィンドウの隣の閉じるボタン、またはアプリのカードの「退出」（終了）をタップし、もう一度タップして確定。10 秒後に強制終了が可能。保存の確認は現在の画面に表示されます |
| 戻る | 下部のインジケータバーで App ライブラリに戻る。左上の「‹ アプリ名」で現在のウィンドウに戻る |
| 画面設定 | 右上の画面設定：モード、機種、解像度。下部の「退出此屏幕」（この画面を抜ける）でウィンドウが戻り、画面が削除され、次のセッションで復元 |

### 全画面ウィンドウ

選択したウィンドウが画面全体に表示され、別のウィンドウを選ぶと元のウィンドウは自動的に元の場所に戻ります。どんなアプリでも動作し、特定の AI に縛られません。ターミナルの Claude Code や ChatGPT デスクトップアプリの Codex も、デスクにいるときと同じように使えます。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/ipad-landscape-vscode.7524622f.png" width="56%" alt="横向きの iPad：VS Code が大きな文字で画面いっぱいに表示されている"> <img src="https://dl.zephyrxiang.com/snug/media/ipad-portrait-safari.22fa3ccc.png" width="27%" alt="縦向きの iPad：Safari が画面いっぱいに表示されている"><br><sub>iPad · 横向き · 縦向き</sub></p>

**最小幅のあるアプリ**：まず画面の幅に合わせて広げ、それ以上縮められない場合は、ちょうど収まる解像度に画面を切り替えます。比例スケーリングで全体を表示し、タップ位置も正確です。こうしたウィンドウでは文字がやや小さくなるため、ピンチで拡大できます。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-chatgpt.a28ef053.png" width="36%" alt="ChatGPT デスクトップアプリの Codex が rustdesk-snug のスマートフォン画面いっぱいに表示されている"> <img src="https://dl.zephyrxiang.com/snug/media/phone-fit-settings.4e526ad6.png" width="36%" alt="最小幅を強制するシステム設定が、スマートフォン画面いっぱいに表示されている"><br><sub>左：ChatGPT デスクトップアプリの Codex（ファイルリンクは伏せています） · 右：最小幅があるにもかかわらず画面いっぱいに表示されるシステム設定</sub></p>

### ネイティブなジェスチャー

リモートデスクトップのモバイルクライアントの多くはトラックパッドのジェスチャー規則に従います。タッチモードの画面では、rustdesk-snug がそれらをタッチスクリーンの規則に再マッピングします。Mac 本体のトラックパッドとマウスには影響しません。

| タッチ | UU远程 単体 | rustdesk-snug · UU远程、CrossDesk | rustdesk-snug · AskLink | rustdesk-snug · RustDesk |
| :--- | :--- | :--- | :--- | :--- |
| 1 本指のスワイプ | マウスドラッグ。誤ってテキストが選択されやすい | 慣性付きのスクロール | 使用不可：AskLink が表示の移動に使用 | rustdesk-snug の一覧では慣性付きスクロール。Mac アプリではマウスドラッグ |
| 長押ししてからドラッグ | マウスドラッグ | テキスト選択 | 慣性付きのスクロール | Mac 接続時は長押し後のドラッグ入力が送信されない |
| 長押ししてから離す | 通常のクリック | コンテキストメニュー | コンテキストメニュー（約 1 秒長押し） | 長押しのしきい値に達した時点で右クリック |

- **RustDesk** のタッチモードを選び、rustdesk-snug のジェスチャーを有効にすると、rustdesk-snug の一覧を 1 本指でスクロールできます。スマートフォンのシステムが 3 本指のスワイプを先に処理する場合は、マウスモードで仮想マウスを表示し、上下のスクロール矢印で Mac アプリをスクロールしてください。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-demo.2cee4e81.webp" width="30%" alt="ライブデモ：ウィンドウを開き、ポップアップキーボードでコマンドを入力し、セッションを再開し、1 本指でスクロールし、一覧に戻る"> <img src="https://dl.zephyrxiang.com/snug/media/phone-context-menu.997dd70f.png" width="30%" alt="長押しのコンテキストメニュー"><br><sub>1 本指スクロール · 長押しのコンテキストメニュー</sub></p>

スマートフォン側の設定：CrossDesk は絶対マウス、AskLink はタッチ。[クイックスタート](#quick-start)を参照。

### 文字の拡大

- **自動拡大**：Ghostty、Terminal、iTerm2、VS Code、Cursor、Zed は画面いっぱいに表示すると自動的に拡大し、アプリごとに記憶。ウィンドウカードの A− / A+ でいつでも調整
- **スマートフォンとタブレットの 2 段階**：スマートフォンは既定で 2 段階拡大、タブレットは既定で拡大なし。タッチモードのコンピュータ画面はタブレット扱い。既定の段階は設定の「触控」（タッチ）ページで調整
- **その他のアプリ**：rustdesk-snug は調整しません。その場に理由と手動で拡大縮小する方法を表示

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-zoom-note.8949968f.png" width="30%" alt="文字サイズを調整できないアプリ：その場に理由と手動での拡大縮小方法を表示"> <img src="https://dl.zephyrxiang.com/snug/media/phone-zoom-why.c583b276.png" width="30%" alt="文字サイズ：アプリの種類ごとに調整する・しない理由"><br><sub>左：調整できない場合は理由と方法を表示 · 右：「为什么？」（なぜ？）で種類ごとに説明</sub></p>

### スクリーンショット

設定の「触控」（タッチ）ページでオンにすると、下部のインジケータバーの左にカメラボタンが表示されます。1 タップで全画面ウィンドウをネイティブピクセルのまま Mac のクリップボードにキャプチャし、リモート圧縮の影響を受けません。左下のサムネイルをタップするとトリミングできます。既定ではオフ。オンにするには別途「画面とシステムオーディオの収録」権限（macOS 14 では画面収録）が必要です。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/phone-screenshot-thumbnail.3dfb4e94.png" width="30%" alt="キャプチャ後に左下に表示されるサムネイル"> <img src="https://dl.zephyrxiang.com/snug/media/phone-screenshot-crop.0bd33902.png" width="30%" alt="トリミング：角や辺をドラッグして範囲を狭める"><br><sub>左：キャプチャ後のサムネイル · 右：タップしてトリミング</sub></p>

<br>

<h1 id="desktop">🖥 デスクトップモード</h1>

操作側デバイスの画面いっぱいに表示してリモート映像の上下・左右の黒帯をなくし、文字もより大きく鮮明に表示します。複数のウィンドウを自由に配置でき、キーボード、マウス、トラックパッドはそのまま使えます。

**利用シーン**：コンピュータからのリモート操作、Magic Keyboard を接続した iPad、Bluetooth キーボード・マウスを接続したスマートフォンやタブレット。

### 黒帯なし・大きな文字

リモートデスクトップアプリはデスクトップ全体を操作側デバイスに縮小して表示するため、黒帯が残り、文字も小さくなります。rustdesk-snug は操作側デバイスに合わせて画面の比率とサイズを決め、2x HiDPI で描画します。黒帯なしで画面いっぱいに表示し、文字は鮮明さを保ったまま大きくなります。コンピュータでは操作側デバイスの解像度と同じで、MacBook のノッチ領域は空けたまま、ピクセル等倍で、文字は本体と同じサイズです。

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/macbook-uu-original.4c593493.png" width="46%" alt="MacBook Air 上の UU远程 単体：4K ディスプレイの上下に黒帯があり、文字が小さい"> <img src="https://dl.zephyrxiang.com/snug/media/macbook-snug.32bf15ab.png" width="46%" alt="MacBook Air 上の rustdesk-snug デスクトップモード：同じウィンドウが画面いっぱいに表示され、文字がネイティブサイズ"><br><sub>同じウィンドウ · 左：UU远程 単体 · 右：rustdesk-snug デスクトップモード</sub></p>

> コンピュータの黒帯除去は、Snug の前身である [UUyc-companion](https://github.com/aoyamashou/UUyc-companion)（AoyamaShou 作の UU Remote Companion）に由来します。Snug はこれを追加の画面として引き継いでいます。既存のディスプレイはそのまま残り、メインディスプレイは既定では変更されません。

### App ライブラリ

画面左端の細いタブをタップして開きます。リモート側が他の画面を見られない、またはウィンドウをドラッグできない場合に、ウィンドウの切り替えと移動に使います。

- **場所ごとにグループ化**：実行中のウィンドウを「此屏幕」（この画面）「其他位置」（他の場所）「无窗口」（ウィンドウなし）の 3 グループに分け、グループ名がそのまま操作を示します：切り替え、この画面へ移動、起動。他の場所にあるウィンドウには所在の画面を表示
- **ワンクリックで復元**：移動したウィンドウは「この画面」グループから元の場所に戻せます
- **上部**：画面名とモードを表示し、ワンクリックでタッチモードに切り替え。すべて・検索はタッチモードと同じ

<p align="center"><img src="https://dl.zephyrxiang.com/snug/media/desktop-library-panel.e3156ec6.png" width="38%" alt="デスクトップモードの App ライブラリ：左端のタブから開き、ウィンドウを場所ごとにグループ化、ワンクリックで切り替え・移動・復元"><br><sub>デスクトップモード：左端のタブから開く App ライブラリ</sub></p>

<br>

<h1 id="compare">🆚 他の方法との比較</h1>

| 方法 | 制限 | rustdesk-snug |
| :--- | :--- | :--- |
| **AI アシスタント内のリモート操作** | 例：Claude Remote Control や ChatGPT の Codex。ベンダー自身の AI セッションに限定 | 任意のターミナルやアプリ。[全画面ウィンドウ](#全画面ウィンドウ)を参照 |
| **UU远程 の組み込みターミナル** | UU远程 独自の tmux で動作し、ローカルのターミナルとは別物。Mac 上で進行中の作業を再開できない | Mac の既存のターミナルウィンドウ |
| **ディスプレイエミュレータや仮想ディスプレイツール** | 比率が 1 種類のみで、デバイスを切り替えるたびに黒帯が戻る。タッチジェスチャーもウィンドウ管理もない | デバイスごとに専用の画面。タッチモードではネイティブなジェスチャー、両モードで App ライブラリ |

<br>

<h1 id="isolation">🔒 分離と復元</h1>

- **セッション終了時に復元**：ウィンドウが戻り、文字サイズが復元され、rustdesk-snug の画面が削除されます。メインディスプレイに設定した画面と事前に準備した画面は残ります
- **影響は rustdesk-snug の画面のみ**：ディスプレイをオフにすることも、他のウィンドウに触れることもありません。rustdesk-snug の画面に切り替えていなければ、リモートアプリは従来どおりに動作します。メインディスプレイは既定では変更されません
- **まず記録、それから変更**：元のウィンドウ位置と文字サイズを事前に記録し、rustdesk-snug が予期せず終了しても復元できます。モバイルデバイス上で直接閉じたウィンドウも、次にそのアプリが rustdesk-snug 画面のサイズで開くときに元の場所に戻り、文字サイズも復元されます
- **削除前にクリア**：rustdesk-snug 画面上で直接開いたウィンドウは、画面の削除前にメインディスプレイへ移動されます
- **応答のないアプリはそのまま**：アプリが応答していない間はウィンドウを強制的に移動せず、その理由を画面に表示します
- **データ収集なし**：アップデート確認以外のサーバー接続はありません。スクリーンショットは Mac のクリップボードにのみ送られ、保存されません

<br>

<h1 id="limits">🚧 既知の制限</h1>

文書化されていない macOS API に依存しており、macOS のメジャーアップデート後に動作しなくなる可能性があります。rustdesk-snug は独立したプロジェクトです。RustDesk、UU远程、CrossDesk、AskLink のアップデートが一部の機能に影響する場合があります。各リモートアプリの画面認識やジェスチャーの違いと対処法は[既知の制限](docs/limitations.ja.md)を参照してください。

<br>

<h1 id="development">🔧 開発</h1>

**ソースからビルド**（Xcode と Swift 6 が必要）

```bash
git clone https://github.com/TangSY/rustdesk-snug.git
cd rustdesk-snug && ./rustdesk-snug dev install
```

開発、リリース、運用はコマンドラインツール `rustdesk-snug` ひとつで行います。コマンドはグループ別に整理され、各グループにヘルプがあります。生成されるファイルはすべて `.rustdesk-snug/` にまとめ、バージョン管理には含めません。

```
rustdesk-snug
├── dev       ゲート、テスト版、インストール、リモートアプリ互換チェック、実験台
├── release   パッケージ作成、公証、GitHub と中国ミラーへの公開
├── ops       README の画像と動画、ダウンロード数
└── self      rustdesk-snug コマンドの追加と削除
```

```bash
./rustdesk-snug self link           # rustdesk-snug コマンドを追加。以後どのディレクトリでも使用可（依存のインストールなし、シェル設定は変更しない）
rustdesk-snug dev check             # ゲート：アダプター境界と CLI 自己チェックの後、ビルドして全テストを実行
rustdesk-snug dev install           # ビルド、インストールして起動
rustdesk-snug dev remote-check uu   # リモートアプリ更新後の互換チェック
rustdesk-snug release ship          # リリース：ゲート → 公証 → GitHub Release と中国ミラー → 両方を照合
```

- 3 層構造：`RustDeskSnugCore`（純粋なロジック）→ `RustDeskSnugSystem`（システムインターフェース）→ `rustdesk-snug`（UI）。RustDesk、UU远程、CrossDesk、AskLink のアダプターは `Sources/Remotes` にあります
- GitHub Actions で正式版の署名、公証、公開が可能です。実行条件は [開発ガイド](docs/development.md#自动构建与发布)（中国語）を参照してください
- 全コマンド、リリース手順、起動引数、データの場所：[開発ガイド](docs/development.md)（中国語）
- 接続検知、ウィンドウ配置、ジェスチャー変換：[仕組み](docs/how-it-works.md)（中国語）

**他のリモートアプリへの対応**：アーキテクチャは整備済みです。コアは特定のリモートアプリに依存せず、新たに対応するにはそのアプリ用のアダプターを追加するだけです。対応を追加する PR を歓迎します。フォークして独自に対応することもできます：[リモートアプリの追加](docs/remotes/README.md)

<br>

<h1 id="uninstall">🧹 アンインストール</h1>

1. メニューバーから rustdesk-snug を終了します（先にウィンドウが復元されます）
2. rustdesk-snug を Applications からゴミ箱に移動します
3. 任意：`rm -rf ~/Library/Application\ Support/rustdesk-snug ~/Library/Logs/rustdesk-snug.log*` で設定とログを削除します
4. 任意：システム設定のアクセシビリティから rustdesk-snug を削除し、スクリーンショットを使った場合は「画面とシステムオーディオの収録」からも削除します

<br>

<h1 id="thanks">🙏 謝辞</h1>

上流プロジェクト [zephyr4123/snug](https://github.com/zephyr4123/snug) に感謝します。

<br>

<h1 id="stars">⭐ スター履歴</h1>

<p align="center"><a href="https://www.star-history.com/#TangSY/rustdesk-snug&Date"><picture><source media="(prefers-color-scheme: dark)" srcset="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date&theme=dark"><source media="(prefers-color-scheme: light)" srcset="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date"><img src="https://api.star-history.com/svg?repos=TangSY/rustdesk-snug&type=Date" width="80%" alt="rustdesk-snug の GitHub スターの推移"></picture></a></p>

<br>

<h1 id="license">📄 ライセンス</h1>

[MIT](LICENSE) © 2026 AoyamaShou, © 2026 zephyr4123
