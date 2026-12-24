# MyDevSetup

自分で作って自分で使うための、AI 開発環境セットアップ用リポジトリです。

## First setup (Linux/WSL)

`install.sh` は最後に `.dev/dev-tools.sh` を実行するため、その前に OS の初期セットアップを実行してください。`curl` が必要です。

```bash
curl -fsSL https://raw.githubusercontent.com/mkgask/mydevsetup/main/first-setup.sh | bash
```

通常ユーザーで実行してください。`sudo` を使うのは apt の操作だけです。proto と mise は未導入の場合だけユーザー単位で導入し、HackGen フォントもユーザー単位で導入します。proto/mise のactivation hookや言語ランタイム、plugin、その他の開発ツールは導入しません。managerの実行ファイルが標準導入先にある場合だけ、そのPATHを `~/.bashrc` に追加します。

現在の対話shellでmanager commandを使う場合は、sourceするか新しいshellを開いてください。これは対話shellのPATHを更新するための案内で、`.dev/dev-tools.sh` のmanager検出には必須ではありません。

```bash
source ~/.bashrc
```

### VS Code font

VS CodeでHackGen Console NFを使う場合は、`settings.json`でフォントファミリーを指定します。

```json
{
  "editor.fontFamily": "'HackGen Console NF', Consolas, 'Courier New', monospace",
  "terminal.integrated.fontFamily": "HackGen Console NF"
}
```

VS CodeのUIがWindowsで動作し、WSLへ接続している場合は、Windows側にもフォントをインストールしてください。

旧版で配置された `.dev/first-setup.sh` は自動で削除・更新しません。不要な場合は手動で削除してください。

## Install

導入先のプロジェクトのルートディレクトリで実行してください。

```bash
curl -fsSL https://raw.githubusercontent.com/mkgask/mydevsetup/main/install.sh | bash
```

既定では GitHub Copilot 向けに導入します。Cursor を使う場合は `cursor` を指定してください。

```bash
curl -fsSL https://raw.githubusercontent.com/mkgask/mydevsetup/main/install.sh | bash -s -- cursor
```

## Development tools

導入後、対象プロジェクトのルートで `.dev/dev-tools.sh` を実行します。

```bash
# 現在の状態を確認
bash .dev/dev-tools.sh status

# 導入予定を確認
bash .dev/dev-tools.sh install --dry-run

# 不足しているツールを導入
bash .dev/dev-tools.sh install

# 不足しているツールをグローバルに導入
bash .dev/dev-tools.sh install --global

# 現在のプロジェクトを Copilot 向けに初期化
bash .dev/dev-tools.sh init

# Cursor 向けに初期化する場合
bash .dev/dev-tools.sh init --agent cursor

# podman-compose を直接使う
podman-compose up

# podman compose で provider を明示する
PODMAN_COMPOSE_PROVIDER=podman-compose podman compose up
```

`init` の対象は `--agent copilot|cursor` で指定できます。省略時は Copilot です。Cursor 向けに導入した場合は、init 実行時にも `--agent cursor` を指定してください。

### 対象ツール

- Python (`python3`)
- Ruby (`ruby`)
- Node.js (`node`)
- Podman (`podman`)
- Podman Compose (`podman-compose`)
- ripgrep (`rg`)
- RTK (`rtk`)
- CodeGraph (`codegraph`)
- uv (`uv`)
- Serena (`serena`)

以下のパッケージマネージャーがインストールされていれば、利用可能な導入経路として考慮します: `apt-get`、`dnf`、`yum`、`pacman`、`zypper`、`apk`、`nix`、`proto`、`mise`、`asdf`、`brew`

Podman Compose はPodmanの外部providerです。`podman compose` は `docker-compose` がインストール済みならそちらを優先するため、`podman-compose` を使う場合は上記のように `PODMAN_COMPOSE_PROVIDER` をコマンド単位で指定します。Podman本体は別途導入されている必要があります。

`install` で新たに `proto` または `mise` 経由の導入に成功した場合は、現在のシェルを有効化し、次回以降の Bash でも利用できるように必要な manager 設定と `~/.bashrc` の activation 行を冪等に更新します。既存ツール、`status`、`init`、`install --dry-run` はこの設定を変更しません。

## Project language setup

プロジェクト用言語ツールの導入と初期化には `.dev/language-tools.sh` を使います。`install.sh` はこのスクリプトを配置しますが、自動実行はしません。mode とツールを明示して実行してください。

```bash
# ShellCheck を導入
bash .dev/language-tools.sh install shell

# pnpm を利用可能にする（Node.js と npm が必要）
bash .dev/language-tools.sh install ts

# workspace root の TypeScript プロジェクトを初期化
bash .dev/language-tools.sh init ts

# apps/web の TypeScript プロジェクトを初期化
bash .dev/language-tools.sh init ts apps/web
```

### shell

`install shell` は ShellCheck v0.11.0 をセットアップします。公式リリースがある OS / architecture では `.dev/bin/shellcheck` にプロジェクトローカルで配置します。公式リリースがない場合に限り、利用可能な OS package manager でグローバルに導入します。公式リリースのダウンロードに失敗した場合はエラーで終了し、グローバル導入には切り替えません。

```bash
# プロジェクトローカルに導入された場合
.dev/bin/shellcheck path/to/script.sh

# グローバル導入にフォールバックした場合
shellcheck path/to/script.sh
```

`install shell` は ShellCheck を導入しますが、`init shell` は対応していません。プロジェクトローカルに導入・再利用した場合は、既定では `.dev/.gitignore` に `bin/` を追加します。インストール先を変更した場合は、変更後のディレクトリにある `.gitignore` に `bin/` を追加します。セットアップ成功時は AGENTS.md の管理ブロックへ ShellCheck の利用案内と実際の実行 command を登録します。インストール先の `.gitignore` または AGENTS.md を安全に更新できない場合はエラーとなりますが、導入済みの ShellCheck は取り消しません。

スクリプトは ShellCheck の実行や PATH / shell 設定の変更を行いません。未対応の mode / tool の組み合わせは Usage とエラーを表示して終了します。共有開発ツールの導入や AI 向けプロジェクト初期化は `.dev/dev-tools.sh install` / `init` が扱います。

### ts

```bash
.dev/language-tools.sh install ts

.dev/language-tools.sh init ts

.dev/language-tools.sh init ts path/to/apps-or-packages
```

`install ts` は pnpm が未導入の場合に npm でグローバル導入します。Node.js / npm は事前に利用可能である必要があり、このスクリプトは Node.js を導入しません。必要であれば先に `.dev/dev-tools.sh install node` を実行してください。

#### `init ts [path]`

`init ts` は既存の pnpm を使って TypeScript の初期設定を行います。pnpm が未導入の場合は、先に `install ts` を実行してください。

**対象の決まり方**

- `path` を省略すると、current directory が初期化対象です。
- `path` を指定すると、current directory を基準に解決した directory が対象です。directory がなければ作成します。
- workspace root は current directory から最も近い `pnpm-workspace.yaml` がある directory です。見つからない場合は current directory です。

**workspace root に用意するもの**

- `pnpm-workspace.yaml` がなければ、`apps/*` と `packages/*` を含む既定値を作成します。既存 file は保持します。
- target は workspace の package pattern に含まれている必要があります。含まれない場合は初期化に失敗します。
- `tsconfig.base.json` がなければ、`noEmit: true` と `types: ["node"]` を設定した base config を作成します。

**初期化対象に用意するもの**

- `package.json` がない場合は、target に応じて初期化方法を使い分けます。
  - workspace root: `npm init --init-private --yes`
  - child target: `npm init --yes`
- どの target にも、不足している `typescript`、`@types/node`、`vitest`、`happy-dom`、`@vitest/coverage-v8` を dev dependency として追加します。
- `tsconfig.json` がなければ `npx tsc --init` を実行し、workspace root の `tsconfig.base.json` を継承する設定にします。`noEmit: true` と `types: ["node"]` も設定します。
- 不足している `test`、`test:watch`、`test:coverage` script をそれぞれ `vitest run`、`vitest`、`vitest run --coverage` として追加します。
- Vitest は Node environment を使います。DOM test では file の先頭に `// @vitest-environment happy-dom` を指定してください。Vitest config は自動作成しません。

**既存設定と競合の扱い**

- 既存の workspace file、manifest、config は作り直しません。不足する dependency と script だけを追加します。ただし `test` が npm の生成 placeholder と完全一致する場合に限り、`vitest run` に置き換えます。
- workspace root または target の `packageManager` / lockfile が npm・Yarn・Bun を示す場合は、pnpm の状態を書き込む前に初期化に失敗します。
