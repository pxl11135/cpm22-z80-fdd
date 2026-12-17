# CP/M 2.2 Z80 FDD System

Jun Watanabe / 渡辺 潤

## 概要 / Overview

実フロッピーディスクを使用する自作Z80 CP/M 2.2システムのBIOS、ブートROM、起動プログラムおよびユーティリティのソースコードです。ディスク形式はFM、128バイト/物理セクタ、26セクタ/トラック、80トラックです。

Source code for the BIOS, boot ROM, startup program and utilities of a homebuilt Z80 CP/M 2.2 system using real floppy disks (FM, 128 bytes per physical sector, 26 sectors per track, 80 tracks).

## ファイル一覧 / Files

| File | Purpose / 用途 | ORG (hex) |
|---|---|---|
| `bios/BIOS(JH).asm` | CP/M BIOS | Integration dependent |
| `bios/bootromj.asm` | Boot ROM / ブートROM | 0000 |
| `bios/startupj.asm` | Startup / 起動 | 8000 |
| `tools/COPYMEM.ASM` | Memory copy / メモリー転送 | 8200 |
| `tools/MAKBOT1.ASM` | System boot disk creation / 起動ディスク作成 | 0100 |
| `tools/PRIME255.asm` | Prime number demo / 素数計算 | 0100 |
| `tools/fomat3.asm` | Disk formatter / フォーマッター | 8000 |
| `tools/read.asm` | Disk read test / 読み込み試験 | 8300 |
| `tools/sdump.asm` | Raw sector dump / セクターダンプ | 0100 |
| `tools/write.asm` | Disk write test / 書き込み試験 | 8200 |
| `tools/xr.asm` | XMODEM receiver / 受信ツール | 0100 |

## ビルドと使用 / Build and usage

Z80ニーモニックに対応するアセンブラが必要です。開発時にはZASMを使用しています。ORGはソース内の指定値であり、すべての実行条件を保証するものではありません。BIOSはCCP/BDOSとの統合が必要です。CP/M本体およびアセンブラは同梱していません。各プログラムのI/Oポート、メモリ配置、FDD制御は自作機に依存します。別の機種にそのまま適用しないでください。XRは8251、9600 bps、8N1を前提としています。

A Z80 assembler is required; ZASM was used during development. ORG values are taken from the sources, not a guarantee of all execution requirements. The BIOS requires integration with CCP/BDOS. The CP/M operating system and assembler are not included. I/O ports, memory layout and floppy control are hardware-specific. XR assumes an 8251 USART at 9600 bps, 8N1.

**注意 / Warning:** `fomat3.asm`, `write.asm` and `MAKBOT1.ASM` can overwrite disk data. Use expendable test media only. `COPYMEM.ASM` overwrites memory and changes memory-bank settings. / ディスク書き込み系はデータを破壊する可能性があります。試験用メディアを使用してください。メモリー転送も実行環境を確認してください。

## ライセンス / License

Copyright (c) 2026 Jun Watanabe

本リポジトリの著者オリジナルのソースコードは、MITライセンスのもとで公開する予定です。

第三者由来のコードはMITライセンスの適用対象外とし、原著作者のライセンス条件に従います。

CP/M本体は本リポジトリに含まれていません。

The original source code developed by the author is intended to be released under the MIT License.

Third-party code is excluded from the MIT License and remains subject to its original licensing terms.

The CP/M operating system itself is not included in this repository.
