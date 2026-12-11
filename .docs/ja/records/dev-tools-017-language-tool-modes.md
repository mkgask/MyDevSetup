# 決定記録: dev-tools-017-language-tool-modes

## Metadata
- 作成日: 2026-12-12
- 範囲: `language-tools.sh` の言語ツール導入とプロジェクト初期化を分離する

## Notes
- このファイルは追記専用の議論履歴。
- status、残作業、未完了アクションなどの可変な追跡情報を追加しない。
- 未解決の質問一覧を置かない。確認が必要な場合はチャットで質問し、解決した内容を追記する。
- 事実が実装上の拘束条件になった場合は `DECISIONS.yml` に昇格する。
- 各エントリーは可能な限り簡潔にする。
- エントリーが明瞭であれば、根拠や昇格の詳細は省略できる。

記録の境界:
- 1つの記録は1つのまとまった決定テーマに限定する。独立した質問、要素、後続作業が現れたら、無関係な履歴を追加せず、新しい `discussion-id` を作成する。新しい議論が既存の議論を継続する場合は、根拠・参照に以前の記録を記す。
- レビューしやすさの目安として、約10エントリーまたは1,000語に達したら、自然な区切りで新しい `discussion-id` の記録に続ける。これは厳密な制約ではなく、次の同一テーマのエントリーを簡潔に保てる場合は現在の記録を継続してよい。

追記ルール:
- EOF のみへ追記し、以前のセクションを編集しない。
- status や残作業などの追跡情報を追加しない。

## Entry List

### Entry 0001 (2026-12-12T02:50:32+09:00)
- Why now: 現在の `language-tools.sh` はツール引数をすべて導入要求として扱うが、ユーザーはツール導入と TypeScript プロジェクト初期化を分けたい。
- Broad-scan findings:
  - 有効な親決定 `installer-011-26-project-language-tool-setup` は、この helper を `dev-tools.sh` から独立させ、具体的な package manager の動作を未決定としている。ShellCheck の sub-decision は導入とメタデータ更新の動作を定義済み。
  - 現在の `install shell` は ShellCheck の導入・再利用、該当する場合の helper 内 `.gitignore` 更新、管理対象 AGENTS.md block への command 登録を行う。ユーザーはこれらの既存動作を install に残すと確認し、ShellCheck に init は不要とした。
  - `dev-tools.sh` は `install` と `init` の責務を分けている。init は未導入ツールを導入せず、この helper の範囲外である AI 向けツールも扱う。
  - `install.sh` は `language-tools.sh` を配置するが実行しない。README と専用テストは引き続き旧形式 `language-tools.sh shell` を使用している。
  - 既存の決定と記録には pnpm または TypeScript のワークフローがない。Node.js はすでに `dev-tools.sh` が管理する共有ツールであり、ここで自動導入すると既存の責務境界を越える。
- Focus areas:
  - `install` と `init` を明示的な mode とし、mode の後にツールを必須にする。ユーザーは旧形式を不要と確認した。
  - 現在の ShellCheck 導入動作を `install shell` として維持し、`init shell` は拒否する。
  - `install ts` は Node.js を導入せず pnpm を利用可能にし、`init ts` は pnpm/TypeScript のプロジェクト設定を行う。
  - プロジェクト初期化は繰り返し実行でき、既存の package manifest や TypeScript 設定を上書きしない。
  - 専用テストと利用者向け README の例を更新し、installer の配布と自動実行の有無は変更しない。
- Explicit exclusions: `first-setup.sh`、`dev-tools.sh`、`install.sh` は変更しない。helper を自動実行しない。Node.js runtime の導入、ShellCheck の初期化、プロジェクト全体の lint/test/build、今回の増分での他言語対応は行わない。
- Findings / trade-offs: ユーザーは `pnpm_and_ts_workflow` を pnpm の意味として確認し、TypeScript 初期化では `pnpm init` と `npx tsc --init` を実行し、既存ファイルを保持して冪等にするよう指定した。指定された `npx tsc` が TypeScript compiler を解決できるよう、候補では TypeScript を project の dev dependency として確保する。また、pnpm が未導入なら `npm install --global pnpm` を使う案とする。この方法には既存の Node/npm が必要で、pnpm のバージョンは固定しない。
- Candidate direction:
  - `language-tools.sh install <tool...>` と `language-tools.sh init <tool...>` のみを受け付ける。副作用前にすべての tool/mode 組み合わせを検証し、引数なしは Setup を行わず Usage のみを表示する。
  - `install shell` は、既存の pin 済み ShellCheck の local-first 導入、許可済み global fallback、`.gitignore` 更新、AGENTS.md 更新を維持する。`init shell` は明示的に失敗する。
  - `install ts` は動作する既存 `pnpm` を再利用し、未導入なら `npm install --global pnpm` で導入する。pnpm がなく npm も利用できない場合、または導入コマンドが失敗した場合は明確に失敗する。Node.js の導入や OS package manager は使わない。
  - `init ts` は pnpm を必須とする。`package.json` がない場合だけ `pnpm init` を実行し、TypeScript を dev dependency として利用可能にした後、`tsconfig.json` がない場合だけ `npx tsc --init` を実行する。既存ファイルは保持し、初期化は冪等にする。別の package manager で管理済みの project は、競合する lockfile を黙って作らず、pnpm の状態を書き込む前に失敗する。
- Current conclusion: install/init を明示的に分離する。ShellCheck の既存動作は install のみとする。`ts` は pnpm 導入と、既存設定を上書きしない TypeScript 初期化フローを使い、Node.js の導入は行わない。
- Next validation target: この方向が `installer-011-26` の OS package 境界と helper 独立性を守ること、`init` が pnpm を導入しないこと、ローカル TypeScript dependency により `npx tsc --init` が確実に使えることを検証する。既存 manifest/configuration や別 package manager の状態を上書き・混在させないこと、tool/mode の不正な組み合わせが副作用前に失敗すること、新しい構文を文書とテストが正確に示すことも確認する。検証後に変更対象の親/ShellCheck command 契約と TypeScript workflow のみを昇格する。
- Promotion to DECISIONS.yml: pending
- Evidence / references: `DECISIONS.yml` (`installer-011-26-project-language-tool-setup`、`installer-011-26-1-shellcheck-installation`、`installer-011-26-2-shellcheck-agents-guidance`、`installer-011-26-3-shellcheck-gitignore`、`installer-011-15-mode-selection`、`installer-011-16-project-init-scope`); `records/dev-tools-011-project-language-tool-setup.md`; `records/dev-tools-012-shellcheck-project-tool-setup.md`; `templates/language-tools.sh`; `templates/dev-tools.sh`; `install.sh`; `README.md`; `tests/language-tools.test.sh`; この議論でのユーザー確認

### Entry 0002 (2026-12-12T02:50:32+09:00)
- Why now: 昇格前に、新しい mode と TypeScript の契約を有効な決定に照らして検証する。
- Landscape and focus validation: PASS。独立した helper の配布、ShellCheck の導入とメタデータ更新、共有ツール導入とプロジェクト初期化の境界、README/test、および有効な project-language 境界を確認した。選択した範囲はユーザーが明示した分離に沿っており、無関係な installer、runtime、AI tool の flow を維持する。
- Directional fit: PASS。明示的な `install` / `init` により、`install ts` の pnpm 用意と `init ts` のプロジェクト設定を分離できる。ShellCheck を `install shell` に限定することもユーザーの確認に沿い、現在の guidance/ignore 動作を保持する。
- Contract fit: PASS。npm global による pnpm 導入は tool-specific package の導入であり、OS package や Node.js runtime の導入ではない。`init ts` が pnpm を要求することで install/init の分離を保つ。pnpm の project state を書き込む前に既存 package manager の marker を確認し、既存 `package.json` と `tsconfig.json` は再作成しない。
- Hidden bindings and ownership: mode 構文と副作用前の失敗を mode-contract sub-decision に明記する。pnpm 導入経路、TypeScript dependency の要件、条件付きの `pnpm init` / `npx tsc --init`、冪等性、package manager 競合時の失敗を TypeScript sub-decision に明記する。ShellCheck の3つの有効な sub-decision は新しい `install shell` 表記を使う。`README.md` は利用方法の説明とし、実装契約を重複させない。`installer-011-15-mode-selection` と `installer-011-16-project-init-scope` は `dev-tools.sh` を対象にするため変更しない。
- Current conclusion: Discussion validation は PASS。言語ツールの親決定と影響する ShellCheck 子決定を更新し、mode 契約と TypeScript 導入/init の子決定を追加してから実装へ進む。
- Promotion to DECISIONS.yml: ready -> `installer-011-26-project-language-tool-setup`, `installer-011-26-1-shellcheck-installation`, `installer-011-26-2-shellcheck-agents-guidance`, `installer-011-26-3-shellcheck-gitignore`, `installer-011-26-4-language-tool-modes`, `installer-011-26-5-typescript-setup`
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-011-project-language-tool-setup.md`; `records/dev-tools-012-shellcheck-project-tool-setup.md`; `templates/language-tools.sh`; `templates/dev-tools.sh`; `install.sh`; `README.md`; `tests/language-tools.test.sh`; この議論でのユーザー確認

### Entry 0003 (2026-12-12T03:11:50+09:00)
- Why now: 昇格した言語ツール関連決定の実装と closeout 検証を記録する。
- Implementation outcome: `language-tools.sh` は明示的な `install` / `init` mode を必須とする。ShellCheck は install のみとし、TypeScript tool の導入と pnpm によるプロジェクト初期化を分離して安全に実行する。既存の project configuration を保持し、新しい interface に合わせて README と回帰テストを更新した。
- Validation: PASS — `bash tests/language-tools.test.sh`（25 tests）、`bash -n templates/language-tools.sh tests/language-tools.test.sh`、`templates/bin/shellcheck --severity=warning templates/language-tools.sh tests/language-tools.test.sh`、`git diff --check`。
- Validation limitation: pnpm の global install や network fetch は実行していない。導入 command の動作は command mock で検証した。
- New binding constraints: なし。
- Evidence / references: `DECISIONS.yml`; `README.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`.
