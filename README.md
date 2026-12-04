# 2026年度「計算機システム（演習）」第1回

東京科学大学，数理・計算科学系の学部2年生向け教材である．CプログラムからRISC-Vアセンブリ・機械語を生成し，式，レジスタ，配列アクセスの対応を観察する．

**目次**

- [1．使用環境と動作確認](#1使用環境と動作確認)
- [2．教材の取得とリポジトリ構成](#2教材の取得とリポジトリ構成)
- [3．ツールの導入](#3ツールの導入)
- [4．例題・課題の生成と観察](#4例題課題の生成と観察)
- [5．レポート作成・提出・評価](#5レポート作成提出評価)
- [6．トラブルシューティング](#6トラブルシューティング)
- [7．教材の出典](#7教材の出典)

## 1．使用環境と動作確認

- ISA：RV32I，ABI：ILP32
- ツールチェーン：xPack GNU RISC-V Embedded GCC **15.2.0-1**
- 例題の実行環境：xPack QEMU RISC-V **9.2.4-1**
- xPackの配布物が用意されている環境：Windows x64，macOS Intel／Apple Silicon，GNU/Linux x64／arm64
- Git，GNU Make，テキストエディタ，PDFを作成できる環境

GitとGNU Makeを準備し，GCCとQEMUの配布ファイルをホームフォルダーの `compsys-tools` へ展開する．別の場所に置く場合の設定は第3節を参照する．GCCで生成したRISC-Vアセンブリと機械語を読み，例題 `calc` はエミュレータのQEMU上で実行し，デバッガのGDBでレジスタ値を観察する．RARSやJavaはこの回では使用しない．

### 動作確認状況

| 環境 | 確認内容 |
| --- | --- |
| macOS 27.2／Apple Silicon | 指定ツールによる生成・命令トレース |
| Debian GNU/Linux 13.6／x86_64 | 指定ツールによる生成・命令トレース |
| Windows 11 x64／Windows PowerShell 5.1.26100.9818 | 新規cloneで `make check` と `make trace-example`（3回）がすべて終了値0．実測版は [a86e092e4a66c78e374f740409a1d2a15480bdcd](https://github.com/compsys-titech/compsys-ex01/commit/a86e092e4a66c78e374f740409a1d2a15480bdcd)． |

Windowsの実機では，`make check` に `Paused QEMU virt startup: OK.` が表示された．トレースは3回とも `add → and → ret` の順で，`a0` は `5 → 12 → 8` と変化し，`a1 = 7`，`a2 = 10` のままだった．実行前と各回終了後を比較し，新たなQEMUプロセスの残存はなかった．

西8計算機実習室のUbuntu 24.04.5 LTS／x86_64でも動作確認の報告がある．[実測したコミット（6f86f3d）](https://github.com/compsys-titech/compsys-ex01/commit/6f86f3d6606a2cfbf4e26d0b5f23cf79e10c66f3)

## 2．教材の取得とリポジトリ構成

初めて取得するときは，Gitが使える端末で書き込み可能なフォルダーを開き，次を実行する．

```sh
git clone https://github.com/compsys-titech/compsys-ex01.git
cd compsys-ex01
```

取得済みの場合は，課題開始時と提出前にリポジトリ内で最新版を取得する．

```sh
git pull
```

競合やエラーが出た場合は，自分のレポートを退避して教員・TAへ相談する．元の公開リポジトリへのpushやPull Requestは不要である．以降のコマンドは，`Makefile`があるリポジトリのルートで実行する．

### リポジトリの構成

```text
compsys-ex01/
├── README.md
├── Makefile
├── AGENTS.md
├── .gitignore
├── src/
│   ├── example.c
│   └── task.c
├── tools/
│   ├── trace_start.S
│   ├── trace.ld
│   └── trace-example.gdb
├── build/
│   ├── .gitkeep
│   └── （makeによって生成されるファイル）
└── report/
    ├── README.md
    └── ex01-report-template.docx
```

| ファイル・ディレクトリ | 役割 | 受講者が編集するか |
| --- | --- | --- |
| `README.md` | 環境構築，実行方法，提出方法の説明 | 編集しない |
| `Makefile` | コンパイル，逆アセンブル，命令トレースを実行 | 編集しない |
| `src/example.c` | 授業中に扱う例題 | 編集しない |
| `src/task.c` | レポートで分析する課題コード | 編集しない |
| `tools/` | QEMU・GDBによる命令トレース用の補助ファイル | 編集しない |
| `build/` | makeによって生成されるファイルの置き場 | 自動生成 |
| `report/README.md` | レポートの記入方法と注意事項 | 編集しない |
| `report/ex01-report-template.docx` | 標準のレポート雛形 | リポジトリ外へコピーして使用 |
| `AGENTS.md` | 教材保守時の作業指針 | 受講者は読む必要なし |
| `.gitignore` | 生成物等をGit管理対象から除外する設定 | 編集しない |

`build/` 内の `.s`，`.o`，`.dump`，`.elf` はmakeが自動生成する．演習では `src/`，`tools/`，`Makefile` を変更しない．`report/ex01-report-template.docx` は `compsys-ex01` の外の作業用フォルダーへコピーし，コピーに記入する．こうすると，`git pull` で教材が更新されても，記入中のレポートと競合しない．

## 3．ツールの導入

この授業では，どのOSでもGUIで同じ場所を見つけられるように，**ホームフォルダー直下に `compsys-tools` を作り，その中へ展開済みのツールを置く**．教材を置いた `compsys-ex01` とは別のフォルダーである．GCCとQEMUの配布物はどちらも教材リポジトリの外に置く．

`make check` を実行するにはGNU Makeが必要である．以下の手順でGNU Makeを準備し，GCCとQEMUを配置したら，教材のルートで実行する．標準の場所に配置すれば，MakefileがGCCとQEMUを見つけるので，この2つのツールのPATHを設定する必要はない．

### OSとCPUに合うツールを取得する

自分のOSとCPUに合う行を選び，GCCとQEMUのアーカイブを1個ずつダウンロードする．ファイルは各リリースの「Assets」にある．[GCC 15.2.0-1](https://github.com/xpack-dev-tools/riscv-none-elf-gcc-xpack/releases/tag/v15.2.0-1) ／ [QEMU 9.2.4-1](https://github.com/xpack-dev-tools/qemu-riscv-xpack/releases/tag/v9.2.4-1)

| OS・CPU | GCCのアーカイブ名 | QEMUのアーカイブ名 |
| --- | --- | --- |
| Windows x64 | `xpack-riscv-none-elf-gcc-15.2.0-1-win32-x64.zip` | `xpack-qemu-riscv-9.2.4-1-win32-x64.zip` |
| macOS Intel | `xpack-riscv-none-elf-gcc-15.2.0-1-darwin-x64.tar.gz` | `xpack-qemu-riscv-9.2.4-1-darwin-x64.tar.gz` |
| macOS Apple Silicon | `xpack-riscv-none-elf-gcc-15.2.0-1-darwin-arm64.tar.gz` | `xpack-qemu-riscv-9.2.4-1-darwin-arm64.tar.gz` |
| GNU/Linux x64 | `xpack-riscv-none-elf-gcc-15.2.0-1-linux-x64.tar.gz` | `xpack-qemu-riscv-9.2.4-1-linux-x64.tar.gz` |
| GNU/Linux arm64 | `xpack-riscv-none-elf-gcc-15.2.0-1-linux-arm64.tar.gz` | `xpack-qemu-riscv-9.2.4-1-linux-arm64.tar.gz` |

Windowsでは「設定」→「システム」→「バージョン情報」でx64ベースのPCであることを確認する．macOSでは「このMacについて」でIntelかApple Siliconかを確認する．GNU/Linuxでは `uname -m` が `x86_64` ならx64，`aarch64` ならarm64である．

### Windows x64

1. エクスプローラーを開く．アドレス欄へ `%USERPROFILE%` と入力してEnterを押し，自分のホームフォルダーを開く．
2. ホームフォルダーに `compsys-tools` フォルダーを作る．すでにある場合はそのフォルダーを使う．
3. ダウンロードしたRISC-VツールチェーンのZIPを右クリックし，「すべて展開」を選ぶ．展開先を開き，`bin` が入っている `xpack-riscv-none-elf-gcc-15.2.0-1` フォルダーを `compsys-tools` に移動する．
4. エクスプローラーのアドレス欄に `%USERPROFILE%\compsys-tools\xpack-riscv-none-elf-gcc-15.2.0-1\bin` と入力する．この場所に `riscv-none-elf-gcc.exe`，`riscv-none-elf-objdump.exe`，`riscv-none-elf-gdb.exe` があることを確認する．拡張子を非表示にしていると，末尾の `.exe` は表示されない．
5. QEMUのZIPも「すべて展開」し，`xpack-qemu-riscv-9.2.4-1` フォルダーを同じ `compsys-tools` に移動する．`%USERPROFILE%\compsys-tools\xpack-qemu-riscv-9.2.4-1\bin` を開き，`qemu-system-riscv32.exe` を確認する．

GNU Makeには[xPack Windows Build Tools 4.4.1-3](https://github.com/xpack-dev-tools/windows-build-tools-xpack/releases/tag/v4.4.1-3)を使う．`xpack-windows-build-tools-4.4.1-3-win32-x64.zip` を「すべて展開」し，Windows Build Toolsの `xpack-windows-build-tools-4.4.1-3` フォルダーも，GCCとQEMUのフォルダーと同じ `compsys-tools` の直下に置く．次のファイルを確認する．

```text
%USERPROFILE%\compsys-tools\xpack-windows-build-tools-4.4.1-3\bin\make.exe
```

教材のルートでPowerShellを開き，次の行を1回実行する．このPowerShell内で `make` と入力すると，配置した `make.exe` を使える．ウィンドウを閉じるとこの設定は消えるため，次回は新しいPowerShellで同じ行を実行する．

```powershell
Set-Alias -Name make -Value "$env:USERPROFILE\compsys-tools\xpack-windows-build-tools-4.4.1-3\bin\make.exe"
```

### macOS Intel／Apple Silicon

1. Finderを開き，「移動」→「ホーム」を選ぶ．ホームフォルダーに `compsys-tools` フォルダーを作る．すでにある場合はそのフォルダーを使う．
2. 「ダウンロード」で取得した `.tar.gz` をダブルクリックして展開する．`bin` が入っている `xpack-riscv-none-elf-gcc-15.2.0-1` フォルダーを，作成した `compsys-tools` に移動する．
3. Finderの「移動」→「フォルダへ移動」で `~/compsys-tools/xpack-riscv-none-elf-gcc-15.2.0-1/bin` を開き，`riscv-none-elf-gcc`，`riscv-none-elf-objdump`，`riscv-none-elf-gdb` があることを確認する．
4. QEMUの `.tar.gz` もFinderでダブルクリックして展開する．`xpack-qemu-riscv-9.2.4-1` フォルダーを同じ `compsys-tools` に移し，`~/compsys-tools/xpack-qemu-riscv-9.2.4-1/bin/qemu-system-riscv32` を確認する．

GNU MakeとGitには，Xcode Command Line Toolsに含まれるものを使う．

### GNU/Linux x64／arm64

1. ファイルマネージャーの「ホーム」を開き，`compsys-tools` フォルダーを作る．すでにある場合はそのフォルダーを使う．
2. 「ダウンロード」で取得した `.tar.gz` をアーカイブマネージャーで展開する．`bin` が入っている `xpack-riscv-none-elf-gcc-15.2.0-1` フォルダーを，作成した `compsys-tools` に移動する．
3. ホームから `compsys-tools/xpack-riscv-none-elf-gcc-15.2.0-1/bin` を開き，`riscv-none-elf-gcc`，`riscv-none-elf-objdump`，`riscv-none-elf-gdb` があることを確認する．
4. QEMUの `.tar.gz` もファイルマネージャーから展開する．`xpack-qemu-riscv-9.2.4-1` フォルダーを同じ `compsys-tools` に移し，その中の `bin/qemu-system-riscv32` を確認する．

GNU MakeとGitには，PCで利用できるものを使う．

### 配置を確認する

ホームから `compsys-tools` を開くと，GCCとQEMUのフォルダーが並ぶ．各ツールのフォルダーの直下に `bin` フォルダーがあることを確認する．

```text
compsys-tools/
├── xpack-riscv-none-elf-gcc-15.2.0-1/
│   └── bin/
└── xpack-qemu-riscv-9.2.4-1/
    └── bin/
```

GCCとQEMUの実行ファイルの場所は次のとおりである．

| OS | GCC | QEMU |
| --- | --- | --- |
| Windows | `%USERPROFILE%\compsys-tools\xpack-riscv-none-elf-gcc-15.2.0-1\bin\riscv-none-elf-gcc.exe` | `%USERPROFILE%\compsys-tools\xpack-qemu-riscv-9.2.4-1\bin\qemu-system-riscv32.exe` |
| macOS／GNU/Linux | `~/compsys-tools/xpack-riscv-none-elf-gcc-15.2.0-1/bin/riscv-none-elf-gcc` | `~/compsys-tools/xpack-qemu-riscv-9.2.4-1/bin/qemu-system-riscv32` |

展開時に同名のフォルダーが二重になることがある．次の配置なら，**内側の** `xpack-riscv-none-elf-gcc-15.2.0-1` を一度ホームの空いている場所へ移し，外側が空であることを確かめてから取り除く．その後，内側だったフォルダーを `compsys-tools` に置く．

```text
compsys-tools/
└── xpack-riscv-none-elf-gcc-15.2.0-1/
    └── xpack-riscv-none-elf-gcc-15.2.0-1/
        └── bin/
```

教材のルートで次を実行する．Windowsでは，先ほど `make` の別名を設定したPowerShellを使う．GitやGNU Makeが使えない場合は，利用できる環境について教員・TAへ相談する．

```sh
git --version
make --version
make check
```

`make check` の出力で，ツールを見つけた場所（`COMPSYS_TOOLS`，ホームの `compsys-tools`，または `PATH`），各実行ファイルの絶対パス，GCC・objdump・GDB・QEMUのバージョン，RV32I／ILP32での最小コンパイルの結果を確認する．QEMUはこのPC上で起動して動作を確かめる．QEMUのバージョンは `xPack QEMU emulator version 9.2.4` と表示される．GCCとQEMUのバージョン表示には，xPackの配布ファイルの改訂番号 `-1` は含まれない．公式リリースの取得元・ファイル名・SHA-256で配布ファイルを照合する．

### 別の場所に配置する場合

標準配置では追加設定は不要である．Makefileは次の順にGCC配布物の `riscv-none-elf-gcc`，`riscv-none-elf-objdump`，`riscv-none-elf-gdb` と，QEMU配布物の `qemu-system-riscv32` を探し，検出した実行ファイルの絶対パスを使う．

| 優先順 | 探す場所 |
| --- | --- |
| 1 | 環境変数 `COMPSYS_TOOLS` で指定した親フォルダー内の `xpack-riscv-none-elf-gcc-15.2.0-1/bin` と `xpack-qemu-riscv-9.2.4-1/bin` |
| 2 | ホーム直下の `compsys-tools` 内にある同じ2つの `bin` |
| 3 | PATHを順に調べ，各配布物に必要な実行ファイルがそろう最初のディレクトリ（見つかったツールのバージョンを確認し，指定と異なればエラーで停止） |

指定されたバージョンのツールを別の場所に展開済みの場合は，**GCCとQEMUの両フォルダーを収めた親フォルダー**を `COMPSYS_TOOLS` に指定する．例えば `/opt/compsys-tools/xpack-riscv-none-elf-gcc-15.2.0-1` を使う場合，値は `/opt/compsys-tools` である．以下は現在のターミナルだけで有効な指定例である．実際に配置した親フォルダーのパスへ置き換える．

```sh
# macOS／GNU/Linux
export COMPSYS_TOOLS="/opt/compsys-tools"
```

```powershell
# Windows PowerShell
$env:COMPSYS_TOOLS = "D:\compsys-tools"
```

設定後に `make check` を実行し，検出した場所を確認する．

### アーカイブの確認とmacOSで実行が止められる場合

以下の `取得したファイル名` は実際の名前に置き換える．表示されたSHA-256を，公式リリースの同名の `.sha` ファイルにある値と照合する．QEMUのSHA-256は公式のリリース記事にも掲載されている．[QEMU 9.2.4-1のChecksums](https://xpack-dev-tools.github.io/qemu-riscv-xpack/blog/2025/10/09/qemu-riscv-v9-2-4-1-released/#checksums)

```powershell
# Windows
Get-FileHash "$HOME\Downloads\取得したファイル名" -Algorithm SHA256
```

```sh
# macOS
shasum -a 256 ~/Downloads/取得したファイル名
# GNU/Linux
sha256sum ~/Downloads/取得したファイル名
```

macOSで `make check` を実行したときに「開発元を確認できない」などの警告が表示された場合は，次の手順で対象のツールを個別に許可する．

1. 警告に表示されたツール名を確認する．そのツールを含むGCCまたはQEMUのアーカイブについて，入手元が公式リリースであり，上記の方法で計算したSHA-256が公式値と一致することを確かめてから次へ進む．
2. Appleメニュー →「システム設定」→「プライバシーとセキュリティ」を開き，「セキュリティ」までスクロールする．警告に出たツール名を確認し，その項目の「このまま開く」を選ぶ．「開く」と表示される場合は，クリックして次の画面で「このまま開く」を選ぶ．
3. 確認画面で対象のツールを許可したら，ターミナルに戻って `make check` をもう一度実行する．

Mac全体の「ダウンロードしたアプリケーションの実行許可」は変更しなくてよい．画面の案内は[Appleの公式手順](https://support.apple.com/ja-jp/102445)を参照する．

端末に `Killed: 9` とだけ表示された場合は，原因をこの表示だけで特定できない．開発元に関する警告が見当たらないときは，`make check` の出力を添えて教員・TAに相談する．

### 授業後にツールを削除する

教材を削除しても，別の場所にあるGCCとQEMUはホームの `compsys-tools` に残る．不要になったら，エクスプローラー，Finderまたはファイルマネージャーでホームを開く．この授業のツールだけを入れている場合は `compsys-tools` をごみ箱に移す．他の用途でも使っている場合は，不要になったツールのサブフォルダーだけをごみ箱に移す．

## 4．例題・課題の生成と観察

最初に環境を確認する．失敗した場合は，エラーを読み，ツールを置いた場所，バージョン，起動できるかを確認する．

```sh
make check
```

授業の例題を生成する．

```sh
make example
```

レポート課題を生成する．

```sh
make task
```

| 用途 | Cソースと関数 | 生成物 |
| --- | --- | --- |
| 例題（採点対象外） | `src/example.c`：`calc`，`pair_sum` | `build/example.s`，`build/example.o`，`build/example.dump` |
| 課題（採点対象） | `src/task.c`：`scalar_task`，`array_task` | `build/task.s`，`build/task.o`，`build/task.dump` |

生成順序は`.c → .s → .o → .dump`である．`.o`はバイナリなので，テキストエディタでの観察には`.s`と`.dump`を使う．`make example` と `make task` の通常の生成はここまでである．実行用ELFをリンクするのは，次の例題トレースを行うときだけである．

コンパイル条件はMakefileに固定する．ISAは`-march=rv32i`，ABIは`-mabi=ilp32`，最適化は`-O1`である．スタック操作などを増やさず，資料の短い関数を観察できる条件として`-O1`を使用する．授業では`src/task.c`とコンパイル条件を変更しない．

命令順や使用レジスタは，必ず自分が生成したファイルで確認する．資料の生成例をそのまま転記しない．RV32Iでは1命令は32ビット＝4バイトである．`.dump` の命令行の左端には，未リンクのオブジェクトの `.text` 先頭からのオフセットが16進数で表示される．`example.dump` の `calc` の3命令は `0`，`4`，`8` と4バイトずつ進む．

例題では次を確認する．

- `calc`：Cの引数，`+`と`&`，途中結果，戻り値がどのレジスタ・命令に対応するか．指定入力は`a=5`，`b=7`，`c=10`とする．
- `pair_sum`：配列先頭アドレス，`a[0]`と`a[1]`の読み出し，バイト単位のオフセット，ロード後の加算を確認する．

### 例題 `calc` の命令を1つずつ実行する

```sh
make trace-example
```

Makefileがトレース用の実行ファイル `build/example-trace.elf` を作り，QEMU上で例題 `calc` を実行する．このELFの開始番地は `0x80000000` である．GDBがQEMUと標準入出力経由で通信し，命令を1つ進めるたびに，その時点のレジスタ `$a0`，`$a1`，`$a2` を読み出して表示する．コマンドを実行した後のGDB操作は自動で進む．

次の表は，入力を `a=5`，`b=7`，`c=10` として `calc` を1命令ずつ実行したときの例である．端末に表示される命令とレジスタ値を，自分の `build/example.s` の `calc` と照らし合わせる．

| 確認する時点 | 次に実行する命令 | `a0` | `a1` | `a2` |
| --- | --- | ---: | ---: | ---: |
| `calc` の先頭命令を実行する直前 | `add` | 5 | 7 | 10 |
| `add` を実行した後 | `and` | 12 | 7 | 10 |
| `and` を実行した後 | `ret` | 8 | 7 | 10 |

関数に入るとき，ABI上の `a0`，`a1`，`a2` は順に第1～第3引数を受け取る．`a0` は加算の途中結果を保持し，最後に戻り値を渡す．この例では `ret` を実行する直前の `a0` が8である．トレースはそこで終了する．

レポート課題では `report/README.md` の記入ガイドを参照し，自分の `build/task.s` と `build/task.dump` を読み，命令・レジスタと値の変化を手で追う．例題のトレース出力やそのスクリーンショットは提出不要である．`ret` の詳しい動作は第2回で扱う．

補助ターゲットは次のとおりである．

| コマンド | 処理 |
| --- | --- |
| `make help` | ターゲットの案内 |
| `make all` | 例題と課題を両方生成 |
| `make clean` | ビルド生成物を削除し，`build/.gitkeep`を残す |

## 5．レポート作成・提出・評価

[標準のWord雛形](report/ex01-report-template.docx)をリポジトリ外へコピーし，`学籍番号_ex01_report.docx` に名前を変更する．`学籍番号` は自分の学籍番号に置き換える．[レポートの記入ガイド](report/README.md)に従ってコピーに記入し，提出用の `学籍番号_ex01_report.pdf` を出力する．Wordファイル自体は提出しない．

実習室UbuntuでWord雛形を開けない場合は，Wordを使えるPCでコピーに記入する．大学のMicrosoft 365でブラウザ版Wordを利用できる場合は，そこでコピーを編集してもよい．[大学のMicrosoft 365利用案内](https://portal.isct.ac.jp/ja/sys/MS/) ／ [利用できるシステム](https://portal.isct.ac.jp/ja/sys/intro_sys.html)

LaTeX等を使う場合は，Word雛形と同じ見出し・設問番号，表の行・列，回答順序を保ち，PDFで提出してもよい．文書作成環境固有の問題は授業では原則サポートしない．

- **課題A**　教材ルートで `make check` と `make task` を実行し，コマンド，使用ツールとバージョン，RV32I／ILP32，正常終了が読める画面を1枚載せる．OSとホストCPUはPCの情報画面等で確認する．クロスコンパイルを説明し，`scalar_task` の演算を命令・オフセット・機械語に対応付け，3種類の生成物の違いを整理する．
- **課題B**　`scalar_task` に `x = 13`，`y = 5`，`z = 3` を与えた場合のレジスタの読み書き，値の変化，戻り値を追う．`a0` の再利用と，ISA名・ABI名の関係を説明する．
- **課題C**　配列先頭 `0x00001000`，要素 `{5, 11, 20}`，`sizeof(int) = 4` バイトを仮定する．`array_task` のロード順を自分の生成物で読み，アドレス，レジスタ，演算結果を対応付ける．

各短答は2文以内で答える．設問で指定された用語を使って説明する．設問に必要な命令などを抜き出して記入し，Cソースや生成物の全文は貼り付けない．

### 評価の観点

Cの処理に対応する命令・レジスタ・機械語を，自分で生成した `task.s` と `task.dump` で確かめる．レジスタ値とメモリアドレスは，指定入力と命令から計算する．採点では，これらの対応と計算が正しいか，設問で指定された用語を正しく使い，処理の内容を正確に説明しているかを確認する．指定項目と提出形式も確認する．文章量，装飾，色使い，デザインは評価しない．

教員・TAが提出物を確認して採点する．詳細配点，部分点，減点条件は公開しない．提出前に，自分の生成物と回答を照合し，指定入力で計算を確かめる．不整合がある場合は該当箇所の説明を求めることがある．

### 提出先と締切

授業資料で案内された提出先は**Science Tokyo LMS**，提出物は次の2ファイルである．具体的な提出欄は授業の案内で確認する．

- `学籍番号_ex01_code.zip`
- `学籍番号_ex01_report.pdf`

資料に記載された締切は**2026年12月18日（金）23:59（日本時間）**である．変更がある場合はScience Tokyo LMSの案内に従う．期限後も受け付けるが減点対象となる．

### コードZIPの作成

リポジトリの外に`学籍番号_ex01_code`フォルダーを作り，次をコピーしてOSの圧縮機能でZIPにする．`make example`と`make task`を済ませ，生成物を含める．

```text
学籍番号_ex01_code/
├── README.md
├── AGENTS.md
├── Makefile
├── src/
│   ├── example.c
│   └── task.c
├── tools/
│   ├── trace_start.S
│   ├── trace.ld
│   └── trace-example.gdb
├── build/
│   ├── example.s
│   ├── example.o
│   ├── example.dump
│   ├── task.s
│   ├── task.o
│   └── task.dump
└── report/
    └── README.md
```

ZIPの `report/` には記入ガイドの `README.md` を入れる．Word雛形をコードZIPに含める必要はない．

`tools/` の3ファイルは例題トレースを再現する教材としてZIPに含める．トレース専用の `build/example-trace.elf` などの生成物，GCC・QEMUの配布物，ダウンロードしたアーカイブ，`.git/` は提出不要である．PDFはZIPとは別ファイルとして提出する．ZIPを開いて内容を確認し，PDFも開いて文字・表・画像の欠けがないことを確認する．

## 6．トラブルシューティング

- `make`が見つからない：GNU Makeの準備を確認する．WindowsではBuild Toolsの配置を確認し，`make` の別名を設定した同じPowerShellで実行する．
- ツールが見つからない：ホームの `compsys-tools` を開き，GCCとQEMUのフォルダーがそれぞれ二重でないか，その直下に `bin` があるか，OS・CPUに合う配布物かを確認する．
- バージョンが指定と異なる：指定リリースを使用し，`make check` に表示された，ツールを見つけた場所と実行ファイルの絶対パスを確認する．`COMPSYS_TOOLS` を設定した場合は，値がGCCとQEMUを収めた親フォルダーを指しているか確認する．
- 命令が資料と違う：`make check`で設定を確認し，`make clean`の後に再生成する．それでも異なる場合は，実際の生成物とエラーを教員・TAへ示す．
- GDBやQEMUのエラーでトレースが中断した場合は，使用したOS・CPU，`make check` のツール情報，`make trace-example` のエラーメッセージと最後に表示された命令・レジスタ値を教員・TAへ知らせる．

質問・連絡には授業のSlackチャンネル`#dp-compsys-mcs-t233-2026`を使用する．SlackとScience Tokyo LMSを定期的に確認する．

### Windowsでの文字コード変換警告

Windowsで `make trace-example` を実行すると，GDBが文字コード変換の警告を表示することがある．

```text
warning: could not convert 'main' from the host encoding (CP1252) to UTF-32.
This normally should not happen, please file a bug report.
```

今回の実機確認では，この警告は命令列・レジスタ値の表示，終了値，QEMUの終了に影響しなかった．この警告だけが表示され，`add → and → ret`，`a0 = 5 → 12 → 8`，`a1 = 7`，`a2 = 10`，終了値0，新たなQEMUプロセスの残存なしを確認できれば，作業を続けてよい．PowerShellでは，実行直後の `$LASTEXITCODE` で終了値を確認できる．ほかのエラー，非0の終了値，命令や値の不一致，QEMUの残存があれば，出力を添えて教員・TAへ連絡する．

## 7．教材の出典

本教材は提供された`Compsys2026_ex01.pptx`に基づく．レポートの設問と記入方法は，[レポート記入ガイド](report/README.md)にまとめている．

教材の配布先は [compsys-titech/compsys-ex01](https://github.com/compsys-titech/compsys-ex01) である．
