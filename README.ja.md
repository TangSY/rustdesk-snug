<div align="center">

[简体中文](README.md) · [English](README.en.md) · **日本語**

<img src="Assets/AppIcon/AppIcon-1024.png" width="96" alt="rustdesk-snug のアイコン">

# rustdesk-snug

**RustDesk の macOS・Windows ホストに仮想ディスプレイと App ライブラリを追加**

[macOS クイックスタート](#quick-start) · [Windows 開発版](#windows) · [開発と検証](#development)

</div>

スマートフォン、タブレット、PC から接続し、RustDesk のツールバーで rustdesk-snug のディスプレイを選びます。App ライブラリからウィンドウを開いたり切り替えたりできます。

| ホスト | RustDesk の要件 | ディスプレイとウィンドウ |
| --- | --- | --- |
| **macOS 14 以降** · Apple Silicon / Intel | 操作端末とホストの両方で標準の RustDesk を使用 | 接続の承認後、設定に合わせて仮想ディスプレイを作成します。タッチ・デスクトップモード、ウィンドウの切り替え、タッチモードでのスクリーンショットに対応します。 |
| **Windows 10 2004+ / Windows 11 x64** · 開発版 | 両端に Snug の表示領域プロトコル対応版 RustDesk、ホストにコンパニオンアプリと IddCx ドライバーが必要 | 操作端末の表示領域に合わせた画面作成、回転時のサイズ変更、実行中のウィンドウ移動を実装しています。ドライバーの読み込みとスマートフォンでの表示は Windows 環境での検証待ちです。 |

<h2 id="download">ダウンロードとインストール</h2>

macOS のインストーラーが公開されたら、[GitHub Releases](https://github.com/TangSY/rustdesk-snug/releases) から `rustdesk-snug-<バージョン>.dmg` をダウンロードできます。ソースからもビルドできます。両方の端末に [RustDesk](https://github.com/rustdesk/rustdesk) をインストールします。

<h2 id="quick-start">macOS クイックスタート</h2>

1. ホストの Mac で rustdesk-snug を開き、アクセシビリティの権限（macOS 27 以降ではデバイス制御とデータアクセス）を許可して、「屏幕」（ディスプレイ）でスマートフォン用の画面を有効にします。タブレット、PC、別の向きの画面も追加できます。
2. 操作端末から接続してデスクトップ操作を承認し、RustDesk のツールバーで新しい仮想ディスプレイを選びます。
3. **タッチモード**では、App ライブラリでウィンドウを選ぶと画面いっぱいに表示されます。下部バーの矢印をタップするとライブラリに戻ります。rustdesk-snug のジェスチャーを有効にし、RustDesk でタッチモードを選ぶと、App ライブラリや機種一覧を 1 本指でスクロールできます。
4. **デスクトップモード**では、画面左端のタブから App ライブラリを開き、ウィンドウを移動できます。複数のウィンドウをキーボードとマウスで操作できます。

スクリーンショットを撮るには、「触控」（タッチ）で機能を有効にして画面収録の権限を許可し、下部バーのカメラをタップします。サムネイルから切り抜けます。画像は Mac のクリップボードに入ります。

Mac アプリ内では RustDesk の入力操作を使用します。スマートフォンが 3 本指のスクロール操作を取得する場合は、RustDesk をマウスモードに切り替え、仮想マウスのスクロール矢印を使います。画面の設定、トラブルシューティング、権限は [macOS 利用・互換性ガイド](docs/remotes/rustdesk.md)（中国語）を参照してください。

「設定 → 画面」で「Dock を Snug 画面に移動させない」をオンにすると、Dock を Mac 本体に残せます。Dock が左右にある場合は仮想ディスプレイの配置を調整します。メインディスプレイに設定した仮想画面には引き続き Dock が表示されます。

<h2 id="windows">Windows 開発版</h2>

操作端末と Windows ホストにパッチ適用済みの RustDesk を使います。デスクトップ操作の承認後、操作端末が画面の表示領域を通知し、コンパニオンアプリが IddCx ドライバーを使って仮想ディスプレイを作成または調整します。RustDesk のツールバーで画面を選び、App ライブラリから実行中のウィンドウを移動します。

開発版は Windows 10 バージョン 2004 以降と Windows 11 の x64 版を対象としています。コンパニオンアプリは表示モードの反映を確認してからウィンドウを移動し、異常終了後は次回起動時に元の位置へ戻せます。ドライバーの読み込み、スマートフォンでの表示、ウィンドウの復元は両 OS で実機検証が必要です。

タグ付きのビルドでは、同じ [GitHub Release](https://github.com/TangSY/rustdesk-snug/releases) にコンパニオンアプリの ZIP と SHA-256 チェックサムを掲載します。パッチ適用済みの RustDesk は別途用意します。同じリリースでプロジェクトの開発用証明書で署名した IddCx ドライバーを配布できます。テスト機ではインストール手順に従って証明書を信頼してください。[Windows ビルド・検証ガイド](windows/README.md)（中国語）を参照してください。

<h2 id="development">開発と検証</h2>

Xcode と Swift 6 を用意して、macOS 開発版をビルド・インストールします。

```bash
git clone https://github.com/TangSY/rustdesk-snug.git
cd rustdesk-snug
./rustdesk-snug dev install
```

- [既知の制限と対処法](docs/limitations.ja.md)
- [プラットフォーム別ドキュメント](docs/remotes/README.md)（中国語）
- [macOS 開発とリリース](docs/development.md) · [macOS エンドツーエンド検証](docs/end-to-end.md)（中国語）
- [Windows ビルドと検証](windows/README.md) · [RustDesk の表示領域プロトコルとパッチ](windows/rustdesk/README.md)（中国語）

<h2 id="uninstall">macOS 版のアンインストール</h2>

メニューバーから rustdesk-snug を終了し、ウィンドウの復元と仮想ディスプレイの削除を待ちます。その後「アプリケーション」からゴミ箱に移動します。データや権限も削除する場合は [データと権限](docs/development.md#数据与日志)（中国語）を参照してください。

<h2 id="license">謝辞とライセンス</h2>

[zephyr4123/snug](https://github.com/zephyr4123/snug) がベースです。Windows ドライバーは [Microsoft の Indirect Display Driver サンプル](windows/README.md#驱动源码)を元にしています。

上流プロジェクトでは本プロジェクトをコミュニティ移植版として紹介しています。Dock 対応を提供した Nexmoe に感謝します。

[MIT](LICENSE) © 2026 AoyamaShou, © 2026 zephyr4123
