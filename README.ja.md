# model-router

English → [README.md](README.md)

タスクの難易度に応じてモデルを使い分けるためのスキルです。Claude Code、Codex など、Agent Skills 形式に対応したツールで動きます。

typo 修正に最上位モデルを使う必要はない、という発想で作っています。導入すると、エージェント自身がタスクを T0〜T3 に分類し、足りる範囲でいちばん安いモデルに投げます。難しいタスクは今までどおり強いモデルが担当します。使い方は変わりません。普通にタスクを頼むだけで振り分けが働き、雑用に最上位モデルの枠を使わなくなるぶんプランの消費が遅くなります。

## 必要なもの

- Claude Code か Codex CLI(片方だけでも可)。インストールとログインが済んでいること
- git
- Node.js 18 以上(オプションの相談スクリプトを使う場合のみ)

これだけです。サーバーも常駐プロセスもなく、中身は指示書と設定ファイルの集まりです。

## インストール

```bash
git clone https://github.com/Renga154/model-router.git ~/.agents/skills/model-router
bash ~/.agents/skills/model-router/install/install.sh
```

1行目でリポジトリを `~/.agents/skills/` に置きます。スキル対応ツールが共通で読みに来るパスです。2行目のスクリプトが、Claude Code / Codex 向けのリンク作成、ティア別エージェント3つ(`~/.claude/agents/`)、ティア別プロファイル3つ(`~/.codex/`、Codex がなければスキップ)の配置をやります。既存ファイルは上書きしません。何度実行しても結果は同じです。

反映は新しいセッションからです。起動中のセッションには効きません。

アプリ版 Claude(claude.ai / デスクトップ)の場合は、このフォルダを `.git` を除いて zip にし、Settings → Capabilities → Skills からアップロードしてください。アプリ版はタスクごとのモデル切替ができないので、思考をどこまで深くするかの判断だけに使われます。

```bash
cd ~/.agents/skills && zip -r model-router.zip model-router -x "model-router/.git/*"
```

### プロジェクト配下へのインストール

ホームディレクトリではなく特定のリポジトリの中に入れることもできます。git 経由でチームに配布したい場合はこちらが便利です:

```bash
git clone https://github.com/Renga154/model-router.git /tmp/model-router
bash /tmp/model-router/install/install.sh --project /path/to/your/project
```

プロジェクト内に実ファイルがコピーされます(symlink は使いません)。スキル本体は `.agents/skills/model-router/`(Codex が読む)と `.claude/skills/model-router/`(Claude Code が読む)、ティアエージェントは `.claude/agents/` に入ります。これらをコミットすれば、リポジトリを clone した全員に振り分けが効きます。Codex のプロファイルはユーザー単位の設定なので従来どおり `~/.codex` です。更新したいときは、コピーされたフォルダを消して再実行してください。

## 振り分けの仕組み

| ティア | 典型的なタスク | Claude Code | Codex |
|---|---|---|---|
| T0 Lite | typo修正、リネーム、定型コード、ファイル調査 | Haiku / low | 小型モデル / low |
| T1 Standard | 原因の明確なバグ修正、小機能、テスト追加 | Sonnet / medium | 中位モデル / medium |
| T2 Deep | 複数ファイル横断の変更、難解なデバッグ、性能改善 | Opus / high | 上位モデル / xhigh |
| T3 Frontier | アーキテクチャ判断、要件が曖昧な相談 | メインセッションが全力で担当 | 通常設定のまま |

スキルに組み込んであるルール:

- 迷ったら1段上に送る
- 任された側が手に負えないときは無理をせず `ESCALATE` と返す。1段上で1回だけやり直し、それでもだめなら本体が引き取る
- セキュリティ・認証・課金がらみは T2 以上に固定
- ユーザーがモデルを指定したら常にそれが優先

タスクの最後に、どのティアで実行したかが1行で報告されます。

## 常時有効にする

毎回 `/model-router` と打つ必要はありません。一度発動すれば、そのチャットの間は有効なままです。セッションの1件目から効かせたい場合は、グローバル設定に1行足します。

Claude Code は `~/.claude/CLAUDE.md`(なければ新規作成):

```markdown
- 実装・修正・デバッグ系のタスクに着手する前に、model-router スキルのルーブリックで難易度を T0〜T3 に判定し、対応するティアのエージェント(route-lite / route-std / route-deep)へ委譲する。ユーザーがモデルを明示指定した場合はそれを常に優先する。
```

Codex は `~/.codex/AGENTS.md`:

```markdown
- 実装・修正・デバッグ系のタスクに着手する前に、model-router スキル(~/.agents/skills/model-router/SKILL.md)で難易度を T0〜T3 に判定し、/model でティアを切り替えるか `codex exec --profile lite|std|deep` で委譲する。ユーザーがモデルを明示指定した場合はそれを常に優先する。
```

この行がなくても、タスク内容とスキルの説明文がマッチすれば自動で発動します。ただし確実ではないので、常用するなら追記しておくのが無難です。

## 料金

| 機能 | 動作経路 | 支払い |
|---|---|---|
| Claude Code の振り分け | 普段の Claude Code ログイン経由 | 既存の Claude サブスクまたは API キー |
| Codex の振り分け | 普段の Codex ログイン経由 | 既存の ChatGPT サブスクまたは API キー |
| 相談スクリプト(オプション) | OpenRouter 経由で Kimi / Qwen / DeepSeek | 自分で用意する OpenRouter クレジット |

振り分けは普段と同じログイン経路を通るので、消費されるのはいま払っているサブスクの枠です。普段より安いティアで動くぶん、枠の減りはむしろ遅くなります。OpenRouter が絡むのは下のオプション機能だけで、キーを設定しない限り一切使われません。

## 他モデルへの相談(オプション・BYOK)

`scripts/consult.mjs` は、設計判断のセカンドオピニオンを Claude / OpenAI 以外のモデル(Kimi、Qwen、DeepSeek)に聞くスクリプトです。[OpenRouter](https://openrouter.ai) 経由で動きます。

リポジトリにキーは入っていません。使う場合は自分で用意します(BYOK):

1. [openrouter.ai/settings/keys](https://openrouter.ai/settings/keys) でキーを作成(`sk-or-...` という形式)
2. クレジットを少額チャージ。数ドルで十分です。相談1回はだいたい1円未満です
3. シェル設定(macOS なら `~/.zshrc`)に次の1行を足して、ターミナルを開き直す

   ```bash
   export OPENROUTER_API_KEY=sk-or-作成したキー
   ```

キーがない場合、スクリプトは送信予定の内容を表示するだけで正常終了します(dry-run)。他の機能はキーなしですべて動きます。キーは実行のたびに環境変数から読むだけで、どこにも保存せず、ログにも出しません。

```bash
echo "このリトライ設計の落とし穴は?" | node ~/.agents/skills/model-router/scripts/consult.mjs
node ~/.agents/skills/model-router/scripts/consult.mjs --models qwen   # モデルID一覧。キー不要
```

## カスタマイズ

振り分けポリシーは [`references/routing.md`](references/routing.md) の表がすべてです。この表と、表が指す先を編集してください。

- Claude Code のティア: `~/.claude/agents/route-*.md` の `model:` / `effort:` 行
- Codex のティア: `~/.codex/lite.config.toml`、`std.config.toml`、`deep.config.toml`

Codex の補足: 使えるモデル名は CLI のバージョンとアカウント種別で変わります。「model not supported」と出たら、プロファイルを手持ちのモデル名に書き換えれば直ります。エラーは即座に出て、料金もかかりません。

## アンインストール

```bash
rm -f  ~/.claude/skills/model-router          # symlink
rm -rf ~/.agents/skills/model-router          # clone した本体(ディレクトリなので -r が必要)
rm -f  ~/.claude/agents/route-lite.md ~/.claude/agents/route-std.md ~/.claude/agents/route-deep.md
rm -f  ~/.codex/lite.config.toml ~/.codex/std.config.toml ~/.codex/deep.config.toml
```

プロジェクト配下にインストールした場合は、プロジェクト内のコピーを消してください:

```bash
rm -rf .agents/skills/model-router .claude/skills/model-router
rm -f  .claude/agents/route-lite.md .claude/agents/route-std.md .claude/agents/route-deep.md
```

`~/.claude/CLAUDE.md` / `~/.codex/AGENTS.md` に足した行があれば、それも消してください。

## FAQ

**追加費用はかかる?**
かかりません。Claude / Codex ぶんは既存サブスクの枠内です。有料になり得るのは OpenRouter の相談機能だけで、使うかどうかは任意です。

**キーの扱いは安全?**
リポジトリにキーは含めていません。スクリプトは実行時に環境変数から読むだけで、保存もログ出力もしません。念のため `.gitignore` で `.env` と `*.key` もブロックしています。

**安いモデルに任せて品質は大丈夫?**
下位ティアに行くのは単純作業だけです。迷えば上に切り上げますし、詰まったら自動で昇格します。

**振り分けが発動しないことがある**
説明文とのマッチによる自動発動は確実ではありません。上の「常時有効にする」の1行を足せば毎回発動します。チャットの最初に `/model-router` と打つのでも、その会話中は有効です。

## 構成

```
SKILL.md                  # スキル本体: 難易度ルーブリックと振り分け手順
references/routing.md     # ティア → モデル/推論レベル対応表(カスタマイズはここ)
references/platforms.md   # プラットフォーム別の委譲方法
scripts/consult.mjs       # オプションの OpenRouter 相談スクリプト(依存ゼロ・BYOK・キーなしは dry-run)
install/install.sh        # インストーラー(何度実行しても安全)
install/agents/           # Claude Code 用ティアエージェント
install/codex/            # Codex 用ティアプロファイル
```

## ライセンス

[MIT](LICENSE)
