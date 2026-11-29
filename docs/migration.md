# 新しい Mac のセットアップ手順

この手順書は、新しい Mac の Claude Code が上から順に実行する。終わると、`zerebom/dotfiles` で管理しているアプリと設定が入る。

## 読み方

- **【ユーザーに依頼】** と書いた手順は、パスワード、サインイン、システムの権限の許可など、本人にしかできない操作が要る。Claude はユーザーに内容を伝え、終わったと返事があってから確かめるコマンドを実行して先へ進む
- 印の無い手順でも、印の付いた手順の中の本人にしかできない部分以外でも、Claude は自分で行う。画面の操作が要るアプリも、デバッグ用のポートなどで操作できるなら Claude が行う
- 印の無い手順は Claude が実行する
- 「ターミナル」は macOS の Terminal.app を指す。パスワードを聞くコマンドは Claude Code の中では入力できないので、ユーザーがターミナルで実行する
- Claude のシェルは環境変数を次のコマンドに引き継がないことがある。`brew` や `chezmoi` が見つからないときは、先頭で `eval "$(/opt/homebrew/bin/brew shellenv)"` を実行する
- 秘密の情報（SSH の秘密鍵、API キー、トークン）は dotfiles に入っていない。チャットにも貼らない

## 0. 始める前に

**【ユーザーに依頼】** Claude Code が未導入なら、ターミナルで次を実行してログインし、この手順書を渡す。

```bash
curl -fsSL https://claude.ai/install.sh | bash
~/.local/bin/claude
```

## 1. マシンを確かめる

```bash
sw_vers -productVersion
uname -m
scutil --get ComputerName
```

- 前提は Apple Silicon（`arm64`）と macOS 26 以上（Pages と Numbers の App Store 版が 26 以上を要求する）
- マシン名が `CMPC0397` か `CMPC0113` なら会社用として会社のアプリと設定も入る。それ以外は私用になる
- ふだん使うターミナルのアプリ（Orca、Ghostty、Herdr など）をユーザーに確かめる。手順 10 と 11 で、そのアプリの見た目まで確かめる
- どちらとして入れるかをユーザーに確かめる。名前を変えるときは **【ユーザーに依頼】** ターミナルで `sudo scutil --set ComputerName <名前>` を実行する

## 2. Xcode Command Line Tools

```bash
xcode-select -p || xcode-select --install
```

**【ユーザーに依頼】** ダイアログが出たら「インストール」を押し、完了まで待つ。`xcode-select -p` がパスを表示すれば済んでいる。

## 3. Homebrew と chezmoi

**【ユーザーに依頼】** ターミナルで次を実行する（管理者パスワードを聞かれる）。

```bash
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

Claude は続きを実行する。

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
brew install chezmoi
chezmoi --version
```

## 4. GitHub の SSH 鍵

鍵は新しい Mac で作る。古い Mac から秘密鍵を持ち込まない。

```bash
ls ~/.ssh/id_ed25519.pub 2>/dev/null && echo "鍵がすでにある"
```

**【ユーザーに依頼】** 鍵が無ければ、ターミナルで次を実行する（パスフレーズを決めて入力する）。最後の行で公開鍵がクリップボードに入る。

```bash
ssh-keygen -t ed25519 -C "$(scutil --get ComputerName)"
ssh-add --apple-use-keychain ~/.ssh/id_ed25519
pbcopy < ~/.ssh/id_ed25519.pub
```

**【ユーザーに依頼】** https://github.com/settings/ssh/new に公開鍵を貼って登録する。

**【ユーザーに依頼】** ターミナルで `ssh -T git@github.com` を実行する。初回は接続先の指紋が表示されるので、[GitHub が公開している指紋](https://docs.github.com/en/authentication/keeping-your-account-and-data-secure/githubs-ssh-key-fingerprints)と一致することを確かめて `yes` と入力する。

確かめる:

```bash
ssh -o BatchMode=yes -T git@github.com 2>&1 | grep 'successfully authenticated'
```

## 5. App Store

**【ユーザーに依頼】** App Store を開いて Apple アカウントでサインインする。

## 6. シークレット（後からでもよい）

**【ユーザーに依頼】** 使うキーがあれば、ターミナルで次を実行してキーチェーンに入れる。`-w` を末尾に置くと値を画面で聞かれるので、シェルの履歴に残らない。値は各サービスの管理画面で新しく発行する。

```bash
security add-generic-password -s github-token      -a zerebom -w
security add-generic-password -s gemini-api-key    -a zerebom -w
security add-generic-password -s anthropic-api-key -a zerebom -w
```

- 登録していないキーは空文字になる
- `anthropic-api-key` を入れると `ANTHROPIC_API_KEY` が設定され、Claude Code が API キーでの課金に切り替わることがある。使う場合だけ入れる
- 後から入れたときは `chezmoi apply ~/.zsh/secrets.zsh` で反映する
- 上の 3 つ以外のキーは、ユーザーが `~/.config/zsh/secrets.zsh` に `export 名前="値"` の形で書き、`chmod 600` する。このファイルは chezmoi の管理外

## 7. dotfiles を入れる

先に dotfiles を clone し（この時点では何も配置しない）、上書きされるファイルを退避する。

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
chezmoi init --ssh zerebom/dotfiles
backup=~/dotfiles-backup-$(/bin/date +%Y%m%d-%H%M%S)
chezmoi managed --include=files | while IFS= read -r f; do
  [ -e "$HOME/$f" ] && mkdir -p "$backup/$(dirname "$f")" && cp -p "$HOME/$f" "$backup/$f" && echo "退避: $f"
done
[ -e ~/.config/nvim ] && [ ! -L ~/.config/nvim ] && mv ~/.config/nvim ~/.config/nvim.bak && echo "退避: .config/nvim"
mkdir -p ~/ScreenShot
```

退避したファイルがあれば、中身を残す必要があるかをユーザーに確かめる。

次のコマンドは、アプリの導入、設定ファイルの配置、macOS の設定、リポジトリの clone まで行う。時間がかかるので Claude はバックグラウンドで実行し、終了を待つ。

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
chezmoi init --apply --force zerebom/dotfiles 2>&1 | tee ~/chezmoi-init.log
```

- **【ユーザーに依頼】** 途中で「System Events の制御を許可しますか」などの確認が出たら許可する（ログイン時に開くアプリの登録に使う）
- パスワードが要るアプリはここでは失敗し、警告が出て先へ進む。次の手順で入れる

終わったら判定と警告を確かめる。

```bash
chezmoi data --format=json | jq '{computerName, hostType, isWork, email}'
grep -niE 'warning|error|failed|not found' ~/chezmoi-init.log
```

## 8. パスワードが要るアプリを入れる

手順 7 の `chezmoi init --apply` が終わってから行う。chezmoi は動いている間ロックを持つので、終わる前に別の chezmoi を実行すると `timeout obtaining persistent state lock` で止まる。

**【ユーザーに依頼】** 新しいターミナルを開いて次を実行し、聞かれたら管理者パスワードを入力する。

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
bash <(chezmoi execute-template < "$(chezmoi source-path)/run_onchange_before_install-packages-darwin.sh.tmpl")
```

パスワードが要るのは karabiner-elements、azookey、google-drive、logi-options+ と、会社用の zoom。App Store のアプリも管理者権限が要る。ここでも App Store のアプリが入らないときは、App Store の画面から入れる。

手順 7 のログに `CLI not found` か `extensions: <数> failed` が出たエディタだけ、拡張を入れ直す。`vscode` の部分は対象に合わせて `cursor` に変える。

```bash
bash <(chezmoi execute-template < "$(chezmoi source-path)/run_onchange_install-vscode-extensions.sh.tmpl")
```

Neovim のプラグインを入れる。

```bash
nvim --headless "+Lazy! restore" +qa
```

## 9. 手動で入れるアプリ

Homebrew に無いので、配布元から入れる。**【ユーザーに依頼】** 配布元のページからダウンロードだけしてもらう。置くのは Claude が行う。`~/Downloads` の zip を新しい空のディレクトリに `ditto -x -k` で展開し、`spctl -a -vv` で `Notarized Developer ID` と出ることを確かめてから、`ditto` で `/Applications` に置く。

| アプリ | 配布元 |
|---|---|
| Kanary | https://kanary.to |
| Orca（stablyai） | https://github.com/stablyai/orca/releases 。Homebrew の `orca` は別のアプリ |

Google Docs、Sheets、Slides のアプリは Google Drive に付属する。Google Drive にサインインした後で `/Applications` にあるかを確かめる。

## 10. 画面で行う設定

**【ユーザーに依頼】** アプリを一つずつ開き、サインインと権限の許可を行う。

- Karabiner-Elements: 画面の案内に従ってドライバと入力監視を許可する
- azooKey: 再ログインしてから、システム設定の入力ソースに追加する
- Hammerspoon、MonitorControl、CleanShot X、ShowyEdge、Amical、Typeless、Raycast: 求められる権限（アクセシビリティ、画面収録、マイク）を許可する
- CleanShot X: ライセンスを入れる
- Google Chrome、Google Drive、Claude、ChatGPT、Notion、Todoist、Spotify などにサインインする
- Orca のターミナルの見た目: Orca は Ghostty の設定を読まないので、Ghostty の設定を取り込む。Claude が行う。Orca のターミナルの中で動く Claude Code は、Orca の画面を閉じても止まらない。`osascript -e 'quit app "Orca"'` で閉じ、`open -a /Applications/Orca.app --args --remote-debugging-port=9333` で開き直し、`agent-browser connect 9333` でつなぐ。設定（アカウントのメニューの「設定」）の「外観」で「Ghostty からインポート」を押す。フォント（PlemolJP Console NF、16）とダークテーマ（Catppuccin Frappe）が入ったかを確かめたら、Orca を閉じて、デバッグ用のポートを付けずに開き直す
- CLI のログイン: **【ユーザーに依頼】** `gh auth login`（PR を作るのに要る。先に済ませてもらう）。使うなら `gcloud auth login`、`atuin login` も
- zsh の見た目: 手順 7 より前に開いたターミナルは古い設定のままなので、新しいターミナルで確かめる
- Raycast の設定: 会社用の Mac から書き出したファイルなので、取り込むかをユーザーが決める。取り込むときは `make -C "$(chezmoi source-path)/.." raycast-import` を実行し、画面で Import を押す
- 最後に再起動する（Logi Options+ の反映に必要）

## 11. 入ったかを確かめる

Homebrew と App Store の分は、足りないものがあれば名前が表示される。揃っていれば `The Brewfile's dependencies are satisfied.` と出る。手動で入れるアプリは、足りないものだけが表示される。

```bash
eval "$(/opt/homebrew/bin/brew shellenv)"
chezmoi execute-template '{{ template "Brewfile" . }}' | brew bundle check --verbose --no-upgrade --file=-
for a in Kanary Orca; do
  [ -d "/Applications/$a.app" ] || echo "未導入 手動: $a"
done
```

設定を確かめる。

```bash
chezmoi status                 # 表示が無いか、アプリが自分で書き換えたファイルだけ
git config --get user.email    # 私用は gmail、会社用は会社のアドレス
readlink ~/.config/nvim        # chezmoi のソースの nvim を指す
gh auth status                 # Logged in と出る
ghq list | wc -l
```

私用の Mac では、会社用の代表的な項目が入っていないことも確かめる。次の 3 つはどれも何も表示しない。

```bash
chezmoi managed | grep -E 'linear-voice|prefect|smart-tag|sprint-planning'
grep -nE 'Voice|Commune|voice-agent-login' ~/.claude/CLAUDE.md
ghq list | grep dayone-jp
```

手順 1 で確かめたターミナルのアプリで新しいターミナルを開き、フォント、配色、プロンプトが古い Mac と同じかをユーザーに見てもらう。

確かめた結果と、残った未導入のものをユーザーに報告する。

## この手順で入らないもの

- `~/.claude/skills` のうち dotfiles に入れていないスキル、Claude Code のプラグインの中身
- Hammerspoon や Orca など、`home/` に無いアプリの設定
- bun、rustup など、Homebrew 以外の配布元から入れる開発ツール（必要になったときに入れる）
- Obsidian の保管庫など、各アプリの同期に任せるデータ
- 会社用の Mac で使う `voice-agent-login` などの自作コマンド

設定の継続同期と日常の運用は [`chezmoi.md`](chezmoi.md) を参照。
