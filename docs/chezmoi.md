# chezmoi 運用ガイド

自分用、新PCセットアップと日常運用のメモ。設計の経緯は `.steering/20260428-chezmoi-migration/` に集約。

---

## クイックリファレンス（使用頻度順）

```
【毎日】
chezmoi diff                # ローカル状態と source-state の差分
chezmoi apply               # 差分を反映（symlink/ファイル/スクリプト）

【週に数回】
chezmoi cd                  # source-state ディレクトリへ移動（編集後 git commit）
chezmoi edit ~/.zshrc       # source の dot_zshrc を $EDITOR で開く
chezmoi re-add              # 手元の変更を source-state に取り込み

【たまに】
chezmoi data                # template に渡る変数を JSON で確認
chezmoi managed             # 管理対象パスの一覧
chezmoi execute-template < FILE   # 単一テンプレを試し展開
chezmoi state delete-bucket --bucket=scriptState   # run_once の再実行
chezmoi state delete-bucket --bucket=entryState    # run_onchange の再実行
```

**source-state 場所:** `chezmoi source-path` で確かめる（`chezmoi init zerebom/dotfiles` した PC では `~/.local/share/chezmoi/home/`）。`.chezmoiroot` (= "home") で `home/` 配下のみが管理対象。

---

## 新PCセットアップ

手順は [`migration.md`](migration.md) にある。

会社用かどうかは `home/.chezmoi.toml.tmpl` がマシン名で判定する（`CMPC0397` と `CMPC0113` が会社用、それ以外は私用）。会社用でだけ入るものは次の場所で分けている。

| 対象 | 分ける場所 |
|---|---|
| アプリとコマンド | `home/.chezmoidata/packages.yaml` の `work` |
| ファイルとディレクトリ | `home/.chezmoiignore` の `if not .isWork` |
| `~/.claude/CLAUDE.md` の一部の行 | `home/dot_claude/CLAUDE.md.tmpl` の `if .isWork` |
| clone するリポジトリ | `home/run_once_after_clone-ghq-repos.sh.tmpl` |
| git のメールアドレス | `home/.chezmoi.toml.tmpl` の `email` |

`CLAUDE.md.tmpl` はテンプレートなので `chezmoi re-add` で取り込めない。`~/.claude/CLAUDE.md` を直接直したときは、同じ変更をソースに手で書き写す。

---

## 日常運用

### 既存ファイルの編集

```bash
# 直接 ~/ 配下を編集 → re-add で source-state に取り込む
vim ~/.zshrc
chezmoi re-add ~/.zshrc

# あるいは source-state 側を直接編集
chezmoi edit ~/.zshrc        # = $EDITOR ~/.local/share/chezmoi/home/dot_zshrc
chezmoi diff
chezmoi apply
```

### 新しい dotfile を取り込む

```bash
chezmoi add ~/.foo                          # 通常ファイル
chezmoi add --template ~/.foo               # template 化（中で {{ }} を使えるよう）
chezmoi add --encrypt ~/.foo                # gpg 暗号化（今回は未使用）
```

### パッケージを追加する

`home/.chezmoidata/packages.yaml` を編集 → コミット → 次回 `chezmoi apply` で hash が変わり `run_onchange_before_install-packages-darwin.sh` が再実行される。

```yaml
packages:
  darwin:
    common:
      brews:
        - <new-formula>
```

### 新しいホストを追加する

`home/.chezmoi.toml.tmpl` の host 判定に分岐を追加。`scutil --get ComputerName` で取得した名前を使う。

### Cursor / VS Code 拡張機能の差分を取り込む

```bash
cursor --list-extensions > home/.assets/cursor-extensions.txt
code   --list-extensions > home/.assets/vscode-extensions.txt
```

ファイル内容が変われば `run_onchange_install-*-extensions.sh` の hash が変わり、次回 apply で再実行。

### CI

`feat/*` または `master` への push / PR で `.github/workflows/chezmoi-test.yml` が ubuntu + macos の matrix で走る。`env.CI=true` で `secrets.zsh.tmpl` は fake 値。

---

## 設定の継続同期

dotfile だけで完結しない macOS の設定やアプリのデータを同期する仕組み。

### カバー範囲

| 種別 | 仕組み | 対応 |
|---|---|---|
| dotfile（`~/.zshrc` 等） | chezmoi で直接ミラー | ✅ 既定 |
| Karabiner | `~/.config/karabiner/karabiner.json` を chezmoi 管理 | ✅ |
| **macOS defaults**（KeyRepeat / Dock / Finder 等の単一値） | **`bin/capture-macos-defaults` → YAML → run_onchange で defaults write** | ✅ |
| **Hot Corners** | macos-defaults.yaml の `wvous-*-corner` で表現 | ✅ |
| **Cursor user settings** | `home/Library/Application Support/Cursor/User/` を chezmoi 直接管理 | ✅ |
| **Claude Code カスタム** | `home/dot_claude/{agents,commands,skills,output-styles,hooks,settings.json}` | ✅ |
| **SSH config** | `home/private_dot_ssh/config` で chezmoi 管理（鍵は除外） | ✅ |
| **Dock pinned apps の順序** | `defaults export` で plist、apply で `defaults import` | ✅ |
| **Login Items（自動起動アプリ）** | osascript で list → YAML、apply で再構築 | ✅ |
| **ghq クローン済みリポ一覧** | `ghq list` → txt、apply で `xargs ghq get` | ✅ |
| **Text Replacements / 日本語IMEユーザ辞書** | `plutil -extract NSUserDictionaryReplacementItems` で plist 化、apply で PlistBuddy 経由で書き戻し | ✅ |
| **AppleSymbolicHotKeys**（Spotlight Cmd+Space 無効化など） | `defaults export com.apple.symbolichotkeys` で plist、apply で `defaults import` | ✅ |
| **Raycast** | アプリの Export/Import（`.rayconfig` を commit） | ✅（手動 GUI） |
| 秘密鍵 / GPG / AWS / GCP creds | keychain or 1Password（commit しない） | ❌ 別管理 |
| iCloud 同期物（Cursor account, Obsidian Vault） | 諦める（アプリ任せ） | ❌ |

### 設定が最新の PC での吸い上げ

capture は会社用の Mac だけで実行する。私用の Mac で `capture-claude` や `capture-ghq` を実行すると、私用に入れていない会社用のスキルとリポジトリがソースから消える。このリポジトリは公開なので、commit する前に差分に会社の情報が無いことを確かめる。

```bash
cd "$(chezmoi source-path)/.."
git pull

# 全部まとめて吸い上げ
make capture

# 個別なら
make capture-macos       # macOS defaults
make capture-cursor      # Cursor settings.json / keybindings.json / snippets/
make capture-claude      # Claude Code agents/commands/skills/output-styles/settings.json
make capture-ssh         # ~/.ssh/config（鍵は除外）
make capture-dock        # Dock plist
make capture-login-items # Login Items YAML
make capture-ghq         # ghq list
make capture-text-replacements # Text Replacements / 日本語IMEユーザ辞書
make capture-symbolichotkeys   # システムホットキー全般（Spotlight 無効化など）

# 差分確認 → commit & push
git diff home/
git add home/ bin/
git commit -m "chore: refresh captures from CMPC0113"
git push
```

`capture-macos-defaults` は `home/.chezmoidata/macos-defaults.yaml` に既存リストされた **キーのみ** 読みに行く。新規キーを足すには YAML に空エントリを足してから capture を再実行。

### Raycast の手動 export

CLI で吸い上げられないので GUI 操作:

1. Raycast を起動 → `⌘,` で Settings
2. **Advanced** タブ → **Export** ボタン
3. 出力先をリポジトリの `home/.assets/raycast-settings.rayconfig` に指定
4. `git add home/.assets/raycast-settings.rayconfig && git commit && git push`

### 設定を取り込む側の PC

```bash
chezmoi git pull
chezmoi status        # 手元で書き換わったファイルがあれば、先にソースへ取り込む
chezmoi apply --force

# Raycast だけ GUI Import が必要
make -C "$(chezmoi source-path)/.." raycast-import
```

`chezmoi apply` で以下が走る:
- macOS defaults（`run_onchange_after_apply-macos-defaults.sh`）
- Dock plist の import（`run_onchange_after_apply-dock.sh`）
- Login Items の再構築（`run_onchange_after_apply-login-items.sh`）
- Text Replacements / ユーザ辞書の再構築（`run_onchange_after_apply-text-replacements.sh`）
- システムホットキーの再構築（`run_onchange_after_apply-symbolichotkeys.sh`、Spotlight 無効化＋Raycast 再起動）
- ghq の一括 clone（`run_once_after_clone-ghq-repos.sh`、初回のみ）
- Cursor / Claude のファイルが配置される（chezmoi 直接管理）

### 追加したい設定キーがあるとき

#### macOS defaults

`home/.chezmoidata/macos-defaults.yaml` に空項目を足してから `make capture-macos`:

```yaml
- domain: "com.apple.menuextra.battery"
  key: "ShowPercent"
  type: "-bool"
  value: null
```

#### 別アプリの設定ファイル

`home/` 以下に直接置けば chezmoi が管理する。例えば `~/Library/Application Support/Foo/Bar.json` なら:

```bash
mkdir -p home/Library/Application\ Support/Foo
cp ~/Library/Application\ Support/Foo/Bar.json home/Library/Application\ Support/Foo/Bar.json
git add home/Library
git commit -m "chore: capture Foo settings"
```

### 制限

- **Spotlight `orderedItems`** など array/dict 型の defaults は YAML key/value で表現できない。`defaults export com.apple.Spotlight home/.assets/spotlight.plist` 方式にした方が良い場合がある（必要時に追加）。
- **Login Items** は **アプリのフルパスがマッチする** 必要あり。新PC で `/Applications/X.app` が無いと skip される。
- **Karabiner-Elements** 等 sudo インストールが必要な cask は `brew bundle` 内で必ず失敗するが apply 全体は止まらない（`run_onchange_before_install-packages-darwin.sh.tmpl` が失敗を警告にする）。これらは初回 GUI 操作が必須。

---

## トラブルシューティング

| 症状 | 対処 |
|---|---|
| `chezmoi apply` が TTY を要求 | `--force` を付ける（自動判断 = 上書き） |
| `run_onchange_*` が再実行されない | 内容が変わっていない。`bash <(chezmoi execute-template < "$(chezmoi source-path)/<スクリプト名>.tmpl")` で個別に実行する |
| `keyring` / `security` が値を返さない | `secrets.zsh.tmpl` は空文字 fallback で展開されるが、実行時 `echo $GITHUB_TOKEN` が空。投入し直し |
| `scutil --get ComputerName` が想定と違う | `sudo scutil --set ComputerName <name>` で設定。`HostName` / `LocalHostName` は別物だが今回は触らない |
| Apple Silicon で `/usr/local/bin/brew` が混在 | 旧 Intel brew を `/usr/local/bin/brew uninstall` してから新規セットアップ |
| `brew bundle` が手動 .dmg を「未インストール」と判定 | 既存 .dmg を一度ゴミ箱に → `brew install --cask <name>` で再投入。新PCではフレッシュなので問題化しない |

---

## 関連ドキュメント

- 設計: `.steering/20260428-chezmoi-migration/design.md`
- 新PCの手順: `docs/migration.md`
- 実装タスク: `.steering/20260428-chezmoi-migration/tasklist.md`
- 棚卸し: `.steering/20260428-chezmoi-migration/app-inventory.md`
- chezmoi 公式: https://www.chezmoi.io/
