# 決定記録: dev-tools-018-typescript-monorepo-init

## Metadata
- 作成日: 2026-12-12
- 範囲: pnpm workspace root と TypeScript 子アプリに必要な最小セットアップの分離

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

### Entry 0001 (2026-12-12T14:25:11+09:00)
- Why now: ユーザーは pnpm monorepo の root と `apps/web` のような子アプリで必要な TypeScript セットアップが異なると考え、target path の実装前に最小要件を整理したい。
- Broad-scan findings:
  - 言語ツール関連の有効な決定（`installer-011-26-project-language-tool-setup`、`installer-011-26-4-language-tool-modes`、`installer-011-26-5-typescript-setup`）は実装承認済み。関連する議論記録は `records/dev-tools-017-language-tool-modes.md`。
  - 現在の `init ts` は current working directory を対象にする。`package.json` がなければ作成し、TypeScript を dev dependency に追加し、local compiler を利用可能にし、存在しない場合は `tsconfig.json` を作る。`pnpm-workspace.yaml` があるディレクトリでは TypeScript を workspace root に追加する。workspace metadata の作成、root/child の区別、target path の受け付けは未対応であり、現在の CLI では `apps/web` は追加の tool 引数とみなされ拒否される。
  - この repository には monorepo 規約の参照となる package manifest、pnpm workspace、TypeScript config がない。
  - pnpm workspace の root には `pnpm-workspace.yaml` が必要で、`packages` glob が member directory を定義する。root は常に含まれるが `packages` を省略すると root のみとなるため、既定の glob を安全に推測することはできない。
  - TypeScript project references は pnpm workspace membership とは別の仕組み。複数 project の build/incremental coordination に有用だが、参照先では `composite` が必要で、workspace member 化だけには不要。shared base config とは独立して検討できる。
- Focus areas:
  - root workspace metadata と child app package/compiler setup の責務を分ける。
  - root が TypeScript tooling/configuration を所有するか、workspace coordination のみを担うかを決める。
  - child target の指定方法、存在しない directory の作成可否、workspace glob の編集可否を決める。
  - framework が選ばれていない状態で、汎用 TypeScript initializer に framework-specific scaffolding を含めない。
- Findings / trade-offs:
  - root の実用的な baseline は private な root `package.json` と、明示された package pattern を持つ `pnpm-workspace.yaml`。root 自身が TypeScript command を実行する場合や project-reference build を調整する場合に限り、root の TypeScript dependency / root `tsconfig.json` が必要。複数 app で compiler option を共有するなら `tsconfig.base.json` が便利だが、workspace membership には不要。
  - child app は自身の `package.json`、TypeScript dev dependency、app-specific な `tsconfig.json` を持つ。shared root config があればそれを extends できる。workspace root は child path を含む必要がある。web framework、bundler、script、lint、test、project references は共通の最低要件ではない。
  - `init ts apps/web` は分かりやすい positional form だが、現在の構文では mode の後の引数はすべて tool 名として扱われるため、target path の明示的な CLI 契約が必要。`--path` option は曖昧さが少ない一方、提案された shorthand とは異なる。
- Candidate direction:
  - root setup は repository root で `npx tsc --init` を実行するのではなく、pnpm workspace の設定として扱う。workspace package pattern を明示して作成または要求し、root が publish される意図がない限り private とする。root command が必要としない TypeScript dependency/config は作らない。
  - child setup は既存 workspace member 内の package-local TypeScript setup とする。manifest を追加・保持し、その child に TypeScript dev dependency を確保し、存在しない場合だけ app 向け config を作る。既存 workspace 定義を暗黙に書き換えない。
  - `tsc -b` orchestration や cross-package build boundary が必要になるまで project references は保留する。web framework が決まるまで framework scaffolding も保留する。
  - workspace glob、path が存在しない場合の挙動、root shared TypeScript config の要否が確認されるまでは、この候補を非拘束とする。
- Current conclusion: root と child app の初期化は分ける必要がある。最小構成の候補は root の workspace metadata と app ごとの package-local TypeScript setup。generic root `tsconfig.json`、project references、framework scaffolding は必須ではない。CLI/path と workspace pattern は validation とユーザー確認が必要。
- Next validation target: 承認済み TypeScript setup 契約に沿い、既存 package-manager state を暗黙に変更しないことを確認する。pnpm の仕様に沿って workspace glob と child membership の挙動を検証し、root/private/package config と child dependency/config の所有を決める。昇格前に target-path syntax と directory 作成方針を確認する。
- Promotion to DECISIONS.yml: ユーザー確認待ち
- Evidence / references: `DECISIONS.yml`（`installer-011-26-project-language-tool-setup`、`installer-011-26-4-language-tool-modes`、`installer-011-26-5-typescript-setup`）; `records/dev-tools-017-language-tool-modes.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; `README.md`; [pnpm Workspaces](https://pnpm.io/workspaces); [pnpm-workspace.yaml](https://pnpm.io/10.x/pnpm-workspace_yaml); [TypeScript Project References](https://www.typescriptlang.org/docs/handbook/project-references.html).

### Entry 0002 (2026-12-12T14:42:03+09:00)
- Why now: 昇格前に、root/child の候補分割を有効な TypeScript / CLI 契約に照らして検証する。
- Landscape and focus validation: PASS。現在の helper と test、README の契約、既存の language-tool decision record、pnpm workspace の要件、TypeScript project references の挙動を調査した。root と app の差に焦点を絞ることは、依頼内容に沿っている。
- Directional fit: 概念レベルで PASS。workspace root の調整と package-local TypeScript setup を分けることで、すべての monorepo root がコンパイル対象であるかのように扱わずに済む。
- Contract fit: `init` で pnpm を導入しないこと、別 package manager との競合検知、既存 manifest/config の安全な保持という現行契約を維持できる。現在の `init ts` 契約を拡張し CLI 文法も変更するため、詳細確認後に `installer-011-26-5-typescript-setup` と `installer-011-26-4-language-tool-modes` を昇格対象とするのが妥当。
- Hidden bindings and ownership: workspace package glob、target directory の作成可否、root の `private` / TypeScript dependency の所有、shared config と project references の要否、positional と flag のどちらで path を渡すかが実装を拘束する。framework が選ばれていない段階で framework-specific scaffolding を決めない。README は動作確定後に使用方法を説明し、decision contract を重複させない。
- Current conclusion: 概念的な分離は検証済みだが、実装方向はまだ昇格できない。workspace pattern と child directory の扱い、shared TypeScript config / project references を保留するかを確認してから CLI と TypeScript の契約を昇格する。
- Promotion to DECISIONS.yml: ユーザー確認待ち。更新候補は `installer-011-26-4-language-tool-modes` と `installer-011-26-5-typescript-setup`。
- Evidence / references: `DECISIONS.yml`; `records/dev-tools-017-language-tool-modes.md`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [pnpm Workspaces](https://pnpm.io/workspaces); [TypeScript Project References](https://www.typescriptlang.org/docs/handbook/project-references.html).

### Entry 0003 (2026-12-12T16:34:26+09:00)
- Why now: ユーザーは root の script / dev server にも TypeScript が必要と考え、target directory・manifest・config・共通 dev dependency を不足時に作成する案を提示した。
- Findings / trade-offs:
  - root も workspace coordination だけでなく TypeScript target とする。`init ts [path]` で存在しない directory を作り、manifest がなければ npm で初期化し、`tsconfig.json` がない場合だけ `npx tsc --init` を実行する案。
  - plain `npm init` は対話式。script では `npm init --yes` が非対話の等価手段となる。既存 manifest/config は承認済みの TypeScript 決定に従い保持する。新規 config の `noEmit: true` は type-check / 別 transpiler 前提の構成に適し、compiler output を抑止するが、`tsc` の build artifact 出力を期待する構成とは競合する。
  - `typescript` は各 target の基本依存。`@types/node` は root の tooling や Node ベースの config に有用だが、browser-only package に常に必須ではない。
  - `@workspace/typescript-config@workspace:*` は、その名前の local workspace package とそれを含む workspace 定義が必要。ユーザー記載の `worksppace:*` は `workspace:*` の typo と考えられる。config 専用 package が不要なら root の `tsconfig.base.json` の方が簡潔。
  - Vitest は test runner、`happy-dom` は browser-like DOM test に必要な場合だけ、`@vitest/coverage-v8` は V8 coverage に必要。これらは TypeScript 必須依存ではなく test stack の選択。Vitest の既定 environment は Node。
- Focus areas:
  - workspace glob や framework scaffolding を先走って決めず、確認済みの root 含有と不足時作成を昇格する。
  - shared config を root config file にするか workspace package にするか決める。
  - Vitest dependency を全 target、app のみ、または optional のどれにするか決める。
  - `noEmit` は新規 config のみに適用し、既存 config は保持するか確認する。
- Candidate direction:
  - `init ts [path]` を受け付け、path 省略時は current directory、relative path は current directory 基準とする。target directory がなければ作成する。
  - root を含むすべての target で、`package.json` がなければ非対話の `npm init --yes` で作成し、TypeScript tooling を確保し、`tsconfig.json` がない場合だけ `npx tsc --init` を実行する。既存 project file は上書きしない。
  - 新規作成する TypeScript config に `noEmit: true` を設定し、既存 config は変更しない。
  - TypeScript tooling と optional test tooling を分ける。shared-config package は、その directory と workspace membership が決まってから扱う。
- Current conclusion: root の対象化と不足分の冪等な作成は昇格できる程度に明確。workspace glob、shared-config の package 化、共通依存の範囲、test dependency、新規以外の config に対する `noEmit` は full contract の実装前に確認が必要。
- Next validation target: target-path grammar と workspace root の振る舞い、package glob、shared config を package/file のどちらにするかを決める。root/app 別の依存範囲と、新規 config のみに `noEmit` を適用して既存 config は保持するか確認する。
- Promotion to DECISIONS.yml: `installer-011-26-4-language-tool-modes` と `installer-011-26-5-typescript-setup` の更新候補。実装前に、確認済みの target/path と不足時作成の契約のみ先行昇格する。
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v7/commands/npm-init/); [pnpm Workspaces](https://pnpm.io/10.x/workspaces); [pnpm-workspace.yaml](https://pnpm.io/10.x/pnpm-workspace_yaml); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [Vitest environments](https://vitest.dev/config/environment).

### Entry 0004 (2026-12-12T16:46:18+09:00)
- Why now: ユーザーが明確にした root/child の動作を、独立して昇格可能な範囲で確認する。
- Landscape and focus validation: PASS。現在の CLI grammar / 実装、専用回帰テストと README、承認済みの mode / TypeScript 決定、および npm・pnpm・TypeScript・Vitest の公式資料を確認した。
- Directional fit: 確認済み範囲で PASS。root と child target を同じように扱い、不足する target directory / project file を作り、target path を受け付けることで monorepo の要望に応える。
- Contract fit: `init` が既存 pnpm を要求し、foreign package-manager 検知を維持し、既存ファイルを保持するなら PASS。`npm init --yes` は非対話形式であり、manifest がない場合だけ実行する。`noEmit: true` は新規作成する type-check / 別 transpiler 前提の config に適する。既存 config は変更しない。
- Hidden bindings and ownership: optional `ts` path について `installer-011-26-4-language-tool-modes`、root 含有と不足時作成について `installer-011-26-5-typescript-setup` を更新する。workspace glob、shared-config package と root base file のどちらにするか、`@types/node` の範囲、test dependency bundle は未確定であり、暗黙の前提にしない。README は説明用途のみ更新する。
- Current conclusion: target/path と不足時作成の契約、root 含有、新規 config の `noEmit: true` を昇格する。workspace の動作と dependency/config の所有を確認するまで実装を始めない。
- Promotion to DECISIONS.yml: `installer-011-26-4-language-tool-modes` と `installer-011-26-5-typescript-setup` は検証済み。workspace pattern、shared config、test stack は未決定のままとする。
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v7/commands/npm-init/); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [pnpm Workspaces](https://pnpm.io/10.x/workspaces); [Vitest environments](https://vitest.dev/config/environment).

### Entry 0005 (2026-12-12T16:52:27+09:00)
- Why now: ユーザーは default の pnpm workspace glob、root の tsconfig base file、Node typings、および全 target への Vitest dependency set を選択した。
- Findings / trade-offs:
  - `pnpm-workspace.yaml` がない場合は `apps/*` と `packages/*` で作成する。既存 workspace file は保持し、その pattern に含まれない target は拒否する。
  - `@workspace/typescript-config` package ではなく root `tsconfig.base.json` を使う。各 target に `typescript`、`@types/node`、`vitest`、`happy-dom`、`@vitest/coverage-v8` を dev dependency として導入する。
  - TypeScript 6 の `compilerOptions.types` は既定で空配列となるため、`@types/node` の導入だけでは Node global が有効にならない。新規 config は `"types": ["node"]` を明記し、root shared config を extends する。既存 config は変更しない。
  - Vitest の既定 environment は Node。`happy-dom` を install しただけでは DOM environment にならず、利用には config または file ごとの environment annotation が必要。
  - 現行 npm documentation では `npm init --yes` が失敗する placeholder の `test` script を生成する。Vitest scripts/config を自動配線するか、workspace root の新規 manifest を private にするかは未確認。
- Focus areas:
  - 選択された workspace、shared config、dependency を冪等な project file / package command にする。
  - root の private default と、Vitest dependency を scripts/config へ配線するかを確定する。
- Candidate direction:
  - 既存 `pnpm-workspace.yaml` と `tsconfig.base.json` は保持し、不足時だけ作成する。
  - root shared TypeScript options に `noEmit: true` と Node typings を設定し、新規 target `tsconfig.json` はそれを extends して Node types を明示する。
  - 選択された dependency bundle を root と child target に dev dependency として追加し、既存 dependency/config は保持する。
- Current conclusion: workspace glob、shared config の形、Node typings、test dependencies は選択済み。root `private` と Vitest scripts/config は dependency installation から推測せず、確定が必要。
- Next validation target: `npm init --yes` が生成する test placeholder の扱い、test scripts/config の作成と `happy-dom` を有効にするか、新規 workspace root package を private にするかを確認する。
- Promotion to DECISIONS.yml: dependency/workspace 契約と package/test の残りの挙動を検証後に昇格する。
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [pnpm workspaces](https://pnpm.io/10.x/workspaces); [Vitest environments](https://vitest.dev/config/environment); [Vitest CLI](https://vitest.dev/guide/cli).

### Entry 0006 (2026-12-12T17:06:05+09:00)
- Why now: package 作成と test runner の挙動を確定する前に、ユーザーが選択した workspace/config/dependency default を検証する。
- Landscape and focus validation: PASS。現在の helper/test、有効な language-tool 決定、pnpm workspace 規則、npm の非対話 init、TypeScript 6 の type 読み込み、`noEmit`、Vitest の default/test environment を確認した。
- Directional fit: PASS。選択された default は内部 config package を追加せず、既存 workspace/config file を変更せずに root と child の TypeScript workflow を支援する。
- Contract fit: 不足ファイルのみ作成し、依存導入には既存 pnpm を要求し、root と target の package-manager 競合を検知し、新規 TypeScript config が shared root config を extends して `noEmit: true` と Node typings を持つなら PASS。
- Hidden bindings and ownership: canonical owner は `installer-011-26-4-language-tool-modes` と `installer-011-26-5-typescript-setup` のままとする。README は invocation と dependency の説明だけにする。npm が生成する placeholder `test` script と root `private` flag は未決定。Vitest config の挙動を dependency 導入だけから推測しない。
- Current conclusion: 選択された workspace pattern、root `tsconfig.base.json`、dependency bundle は検証済み。完全な契約の昇格と実装の前に、root package の private 設定と Vitest script/config を配線するか確認する。
- Promotion to DECISIONS.yml: 最終確認待ち。対象は `installer-011-26-4-language-tool-modes` と `installer-011-26-5-typescript-setup`。
- Evidence / references: `DECISIONS.yml`; `templates/language-tools.sh`; `tests/language-tools.test.sh`; [npm init](https://docs.npmjs.com/cli/v11/commands/npm-init/); [TypeScript types](https://www.typescriptlang.org/tsconfig/types.html); [TypeScript noEmit](https://www.typescriptlang.org/tsconfig/noEmit.html); [pnpm workspaces](https://pnpm.io/10.x/workspaces); [Vitest environments](https://vitest.dev/config/environment); [Vitest CLI](https://vitest.dev/guide/cli).

## Append Template (Copy and Append at EOF)

### Entry {next-sequence} ({timestamp})
- Why now:
- Findings / trade-offs:
- Current conclusion:
- Promotion to DECISIONS.yml:
- Evidence / references (optional):
