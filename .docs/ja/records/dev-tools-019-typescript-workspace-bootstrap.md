# 決定記録: dev-tools-019-typescript-workspace-bootstrap

## Metadata
- 作成日: 2026-12-12
- 範囲: root と child target に対する pnpm workspace、TypeScript、Vitest bootstrap の確定

## Notes
- このファイルは追記専用の議論履歴。
- status、残作業、未完了アクションなどの可変な追跡情報を追加しない。
- 未解決の質問一覧を置かない。確認が必要な場合はチャットで質問し、解決した内容を追記する。
- 事実が実装上の拘束条件になった場合は `DECISIONS.yml` に昇格する。
- 各エントリーは可能な限り簡潔にする。
- エントリーが明瞭であれば、根拠や昇格の詳細は省略できる。

記録の境界:
- 1つの記録は1つのまとまった決定テーマに限定する。独立した質問、要素、後続作業が現れたら、新しい `discussion-id` を作成し、無関係な履歴を追加しない。既存の議論を継続する場合は、根拠・参照に以前の記録を記す。
- レビューしやすさの目安として、約10エントリーまたは1,000語に達したら、自然な区切りで新しい `discussion-id` の記録に続ける。これは厳密な制約ではなく、次の同一テーマのエントリーを簡潔に保てる場合は現在の記録を継続してよい。

追記ルール:
- EOF のみへ追記し、以前のセクションを編集しない。
- status や残作業などの追跡情報を追加しない。

## Entry List

### Entry 0001 (2026-12-12T17:14:58+09:00)
- Why now: 先行する `dev-tools-018-typescript-monorepo-init` が記録のレビュー性ガイドを超え、実装に必要な workspace/tooling default をユーザーが確定した。
- Broad-scan findings:
  - 有効な language-tool 決定 `installer-011-26-4-language-tool-modes` と `installer-011-26-5-typescript-setup` は議論中。現在の helper は current directory の `init ts` のみで、target path、workspace 作成、shared config、test setup はない。manifest 作成は `pnpm init`。
  - pnpm workspace root には `pnpm-workspace.yaml` が必要。ユーザーが選択した `apps/*` と `packages/*` は `apps/web` の例を含む。既存 workspace config は保持し、pattern に含まれない target は拒否する。
  - ユーザーは内部 config package ではなく root `tsconfig.base.json` を選択し、root と各 child target に `typescript`、`@types/node`、`vitest`、`happy-dom`、`@vitest/coverage-v8` の同一 dev dependency set を選んだ。
  - TypeScript 6 では `compilerOptions.types` の既定値が空配列。選択された `@types/node` を Node global に使うには新規 config に `"types": ["node"]` が必要。新規 config は `noEmit: true` と root base の extends を使い、既存 config は保持する。
  - `npm init --yes` は非対話形式。workspace root manifest を新規作成する場合は `private: true` とし、既存 manifest と child manifest はこの設定のため変更しない。
  - npm が生成する `test` placeholder は失敗で終了する。ユーザーはその完全一致 placeholder のみ Vitest に置き換え、不足 script を追加する案を選択した。Vitest は default の Node environment のまま、DOM test は file ごとに `happy-dom` を選ぶ。既定で Vitest config は生成しない。
- Focus areas:
  - 引数/path と workspace root の厳密な動作を定義する。
  - workspace / TypeScript config の作成を冪等にし、user file を保持する。
  - 選択された dev dependency と test script を root と child package に追加する。
  - 既存 pnpm 要件、package-manager 競合検知、明示的エラーを維持する。
- Candidate direction:
  - `init ts [path]` を受け付ける。path 省略時は current directory、relative path はそこを基準とし、存在しない target directory を作成する。
  - workspace file がなければ `apps/*` と `packages/*` で作成する。既存ファイルを保持し、その package pattern に含まれない target は拒否する。
  - root `tsconfig.base.json` は未作成の場合だけ生成する。新規 target `tsconfig.json` はその base を extends し、`noEmit: true` と `types: ["node"]` を設定する。既存 config は保持する。
  - 各 target で選択された5 package を dev dependency として確保する。不足する `test: "vitest run"`、`test:watch: "vitest"`、`test:coverage: "vitest run --coverage"` script を追加する。`test` は npm の生成 placeholder と完全一致する場合のみ置き換える。他の script は保持する。
  - workspace root の manifest がない場合だけ `npm init --init-private --yes`、child manifest がない場合は `npm init --yes` を実行する。依存導入には既存 pnpm を要求する。
  - framework 固有 dev-server script、Vitest config、TypeScript project references、および選択済み shared setting を超える compiler option は生成しない。
- Current conclusion: root/child の動作、workspace pattern、shared config、dependency bundle、npm manifest 動作、Vitest script/environment は選択済みで、decision validation と昇格に進める。
- Next validation target: CLI/path 契約が有効な mode decision と整合すること、default workspace pattern と TypeScript inheritance が十分であること、missing-item の追加と npm placeholder 置換以外は user-owned workspace/config/script を変更しないことを確認し、実装前に昇格する。
- Promotion to DECISIONS.yml: validation 待ち。対象は `installer-011-26-4-language-tool-modes`、`installer-011-26-5-typescript-setup`、新規 monorepo sub-decision。
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-018-typescript-monorepo-init.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [pnpm workspaces](https://pnpm.io/10.x/workspaces); [pnpm-workspace.yaml](https://pnpm.io/10.x/pnpm-workspace_yaml); [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [Vitest environments](https://vitest.dev/config/environment); [Vitest CLI](https://vitest.dev/guide/cli).

### Entry 0002 (2026-12-12T17:15:55+09:00)
- Why now: ユーザーの最終選択を既存の language-tool / package-manager 境界に照らし、昇格前に検証する。
- Landscape and focus validation: PASS。helper interface/test、既存 decision/record、pnpm workspace file 要件、npm init、TypeScript 6 の type 読み込みと `noEmit`、Vitest scripts/environment を調査した。
- Directional fit: PASS。root と child target に同じ明示的な TypeScript/test baseline を適用し、shared config と workspace membership は root に集約する。
- Contract fit: PASS。`init` は既存 pnpm を要求し、既存 workspace/config/package file を保持し、競合を明示する。不足 dependency/script のみ追加し、合意済みの npm test placeholder だけ置換する。framework dev-server 作成と TypeScript project references は対象外。
- Hidden bindings and ownership: CLI/path 構文は `installer-011-26-4-language-tool-modes`、共通 pnpm/TypeScript 動作は `installer-011-26-5-typescript-setup`、workspace pattern・root base config・dependencies・Vitest script は新規の monorepo bootstrap child decision に昇格する。README は説明用途とし、別の decision contract にしない。
- Current conclusion: PASS。選択された方向は実装可能な程度に完結し、利用者向け default、既存ファイルの保持、失敗条件が明確。
- Promotion to DECISIONS.yml: `installer-011-26-4-language-tool-modes` と `installer-011-26-5-typescript-setup` を更新し、`installer-011-26-6-typescript-workspace-bootstrap` を追加する。
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-018-typescript-monorepo-init.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [pnpm workspaces](https://pnpm.io/10.x/workspaces); [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [Vitest environments](https://vitest.dev/config/environment); `git diff --check`.

## Append Template (Copy and Append at EOF)

### Entry {next-sequence} ({timestamp})
- Why now:
- Findings / trade-offs:
- Current conclusion:
- Promotion to DECISIONS.yml:
- Evidence / references (optional):

### Entry 0003 (2026-12-12T17:34:56+09:00)
- Why now: 検証・昇格済みの TypeScript workspace bootstrap を root と child target に実装した。
- Findings / trade-offs:
  - `language-tools.sh init ts [path]` は current directory から target を解決し、最も近い workspace root を検出する。target directory や default workspace metadata がなければ作成し、workspace 外の target は拒否する。
  - npm init や dependency 変更の前に、pnpm の path filter と `--fail-if-no-match` で workspace membership を確認する。`package.json` がない target では一時 manifest を使い、確認後に削除する。
  - 不足している root/target TypeScript config のみ生成し、`noEmit: true` と `types: ["node"]` を設定する。target config は root shared config を継承する。各 target に選択済み dev dependency と Vitest script を追加し、既存 config と placeholder 以外の script は保持する。
  - 新規 root manifest は private npm init、child manifest は通常の npm init とする。package-manager conflict は workspace や dependency を変更する前に拒否する。
  - 検証結果: language-tools test 32件、installer integration test 18件、ShellCheck warning severity、Bash 構文、`git diff --check` が成功。root manifest がない temporary workspace で実 pnpm filter を確認し、package install なしで npm の root/child init default も確認した。
- Current conclusion: 選択済みの root/child bootstrap 契約と実装が一致し、新しい binding constraint は発生していない。
- Promotion to DECISIONS.yml: 追加の decision 変更は不要。実装は `installer-011-26-4-language-tool-modes`、`installer-011-26-5-typescript-setup`、`installer-011-26-6-typescript-workspace-bootstrap` の範囲内。
- Evidence / references: `DECISIONS.yml`; `README.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; `tests/install.test.sh`; `bash tests/language-tools.test.sh`; `bash tests/install.test.sh`; `templates/bin/shellcheck --severity=warning`; `bash -n`; `git diff --check`; [pnpm filtering](https://pnpm.io/10.x/filtering); [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/).
