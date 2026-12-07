# audio-switcher-win11

[English](README.en.md) | 日本語

Windows の既定の出力（再生）デバイスを、デスクトップのショートカット1つで切り替えるための PowerShell スクリプトです。

- PC 内の有効な出力デバイスを自動でスキャンし、デバイスごとの切り替えショートカットをデスクトップに作成します。
- 「既定のデバイス」と「既定の通信デバイス」を同時に切り替えます。
- Windows 標準の Windows PowerShell 5.1 のみで動作。

## 動作環境

| 項目 | 内容 |
|---|---|
| OS | Windows（動作確認は Windows build 10.0.26300 の 1 環境のみ） |
| PowerShell | Windows PowerShell 5.1（Windows 標準） |
| 権限 | 管理者権限は不要 |

## ファイル構成

| ファイル | 役割 |
|---|---|
| `Set-AudioOutput.ps1` | 出力デバイスの一覧表示・切り替えを行う本体 |
| `Install-AudioShortcuts.ps1` | デバイスをスキャンし、デスクトップにショートカットを作成する |
| `Install-AudioShortcuts.bat` | `Install-AudioShortcuts.ps1` をダブルクリックで実行するための起動用ファイル |
| `Setup.bat` | 上記 2 つの `.ps1` を GitHub からダウンロードし、ショートカットを作成する導入用ファイル（これ 1 つで導入できる） |
| `Uninstall.bat` | `Setup.bat` で導入したフォルダーとショートカットを削除するファイル（これ 1 つで削除できる） |

## 導入手順

### `Setup.bat` で導入する（推奨）

1. `Setup.bat` だけをダウンロードします（GitHub で `Setup.bat` を開き、「Download raw file」）。
2. `Setup.bat` をダブルクリックします。
3. `Download and install? (y/n):` と表示されたら `y` を押します（`n` を押すと何もせずに終了します）。
4. `main` ブランチの最新の `Set-AudioOutput.ps1` と `Install-AudioShortcuts.ps1` が `%LOCALAPPDATA%\audio-switcher-win11` にダウンロードされます。
5. デスクトップに「デバイス名」のショートカットが作成されます。ショートカットのアイコンは Windows 標準の `mmres.dll` のアイコン（番号 1）です。

- ショートカットは `%LOCALAPPDATA%\audio-switcher-win11` の `Set-AudioOutput.ps1` を参照します。このフォルダーは削除しないでください。`Setup.bat` 自体は導入後に削除してもかまいません。
- `Setup.bat` を実行するたびに、その時点の `main` の最新版を取得して上書きします。
- インターネット（`raw.githubusercontent.com`）に接続できる必要があります。

### 手動で導入する

1. このリポジトリを取得します（GitHub の「Code」→「Download ZIP」、または `git clone`）。
2. `Set-AudioOutput.ps1`、`Install-AudioShortcuts.ps1`、`Install-AudioShortcuts.bat` の 3 つを同じフォルダーに置きます（例：`C:\Tools\`）。
   - ショートカットはこのフォルダーの `Set-AudioOutput.ps1` を参照します。導入後にフォルダーを移動・削除しないでください。
3. `Install-AudioShortcuts.bat` をダブルクリックします。
4. デスクトップに「デバイス名」のショートカットが作成されます。

## 削除手順

### `Setup.bat` で導入した場合

1. `Uninstall.bat` だけをダウンロードします（GitHub で `Uninstall.bat` を開き、「Download raw file」）。
2. `Uninstall.bat` をダブルクリックします。
3. 削除する対象の一覧が表示されます。
   - `[Folder]`：`%LOCALAPPDATA%\audio-switcher-win11`
   - `[Shortcut]`：デスクトップのショートカットのうち、`%LOCALAPPDATA%\audio-switcher-win11\Set-AudioOutput.ps1` を参照しているもの
4. `Delete these items? (y/n):` と表示されたら `y` を押します（`n` を押すと何も削除せずに終了します）。

- 手動で導入したショートカット（ほかのフォルダーを参照しているもの）は削除しません。
- `Uninstall.bat` 自体は削除されません。不要なら手動で削除してください。

### 手動で導入した場合

デスクトップのショートカットと、スクリプトを置いたフォルダー（例：`C:\Tools\`）を手動で削除してください。

## 使い方

### ショートカットから切り替える

デスクトップのショートカットをダブルクリックすると、そのデバイスに切り替わります。

- 成功時：緑色の「OK」と切り替え先のデバイス名を表示し、約 2 秒で閉じます。
- 失敗時：赤色の「NG」と理由を表示し、何かキーを押すまで閉じません。

```
   ____   _  __
  / __ \ | |/ /     Changes complete!
 | |  | || ' /      スピーカー (Realtek(R) Audio)
 | |__| || . \
  \____/ |_|\_\
```

ショートカットのプロパティで「ショートカット キー」を設定すれば、キー操作だけで切り替えられます。

### コマンドで使う

```bat
rem 出力デバイスの一覧
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Tools\Set-AudioOutput.ps1 -List

rem 名前の一部で切り替え（部分一致・1 件に絞れること）
powershell -NoProfile -ExecutionPolicy Bypass -File C:\Tools\Set-AudioOutput.ps1 -Name "Realtek"
```

### 引数一覧（`Set-AudioOutput.ps1`）

| 引数 | 内容 |
|---|---|
| `-List` | 有効な出力デバイスの一覧と、既定／既定の通信デバイスかどうかを表示する（引数なしでも同じ） |
| `-AsObject` | `-List` と併用。一覧を表ではなくオブジェクト（Name, Id, IsDefault, IsDefaultCommunications）で返す |
| `-Name <文字列>` | デバイス名の部分一致で切り替える。0 件または複数件に一致した場合はエラー |
| `-Id <文字列>` | デバイス ID の完全一致で切り替える（ショートカットはこちらを使用） |
| `-Wait` | `-Name` / `-Id` と併用。成功時は約 2 秒待ち、失敗時はキー入力まで待ってから終了する |
| `-Quiet` | `-Name` / `-Id` と併用。アスキーアートを出さず、1 行のメッセージだけ表示する |

終了コードは、成功で `0`、失敗で `1` です。

## 注意点

- **非公開 API を使用しています。** 既定デバイスの設定には、Microsoft が公開していない `IPolicyConfig` インターフェースを使用しています。Windows の更新で動作しなくなる可能性があります。
- **実行ポリシー**：ショートカットは `-ExecutionPolicy Bypass` 付きで PowerShell を起動します。組織のルールで許可されているか確認してください。グループポリシーで実行ポリシーが固定されている場合は動作しないことがあります（[about_Execution_Policies](https://learn.microsoft.com/ja-jp/powershell/module/microsoft.powershell.core/about/about_execution_policies)）。
- **デバイスの追加・変更時**：ショートカットはデバイス ID で切り替え先を指定しています。新しいデバイスを接続したときは `Setup.bat`（手動で導入した場合は `Install-AudioShortcuts.bat`）を再実行してください。
- **ショートカットの扱い**：
  - 同じ名前のショートカットがある場合は上書きします（手動で設定したショートカットキーは引き継がれます）。
  - 取り外したデバイスのショートカットは自動では削除されません。不要なら手動で削除してください。`Setup.bat` で導入した場合は、`Uninstall.bat` で一度すべて削除してから `Setup.bat` を再実行する方法もあります。
  - ファイル名に使えない記号（`\ / : * ? " < > |`）はショートカット名から削除します。
- **起動時の待ち時間**：毎回 C# コードをコンパイルするため、切り替えまで少し時間がかかります（その間「Switching...」と表示されます）。

## トラブルシューティング

| 症状 | 原因と対処 |
|---|---|
| `-File パラメーターの引数 '...' は存在しません` | 指定したパスにファイルがありません。配置場所を確認してください。 |
| `Set-AudioOutput.ps1 not found` | `Install-AudioShortcuts.ps1` と `Set-AudioOutput.ps1` を同じフォルダーに置いてください。 |
| ショートカットで「NG」と `No output device matches ...` が表示される | デバイスが外れているか、ID が変わっています。`Install-AudioShortcuts.bat` を再実行してください。 |
| 「NG」と `Unexpected error (line N):` が表示される | 想定外のエラーです。`Set-AudioOutput.ps1` の N 行目でエラーが起きています。表示されたエラー内容と行番号を控えて、保守担当者に連絡してください。 |
| `Setup.bat` で `Download failed:` が表示される | ネットワークに接続できないか、`raw.githubusercontent.com` への接続が遮断されています。接続を確認してから `Setup.bat` を再実行してください。 |

## 仕組み

`Set-AudioOutput.ps1` は `Add-Type` で C# コードを埋め込み、Windows の Core Audio API を COM 経由で呼び出します。

| 処理 | 使用しているインターフェース | 資料 |
|---|---|---|
| 出力デバイスの列挙・既定デバイスの取得 | `IMMDeviceEnumerator`（`EnumAudioEndpoints`, `GetDefaultAudioEndpoint`） | [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/api/mmdeviceapi/nn-mmdeviceapi-immdeviceenumerator) |
| デバイス名の取得 | `IPropertyStore`（`PKEY_Device_FriendlyName`） | [Microsoft Learn](https://learn.microsoft.com/en-us/windows/win32/api/propsys/nn-propsys-ipropertystore) |
| 既定デバイスの設定 | `IPolicyConfig`（`SetDefaultEndpoint`） | 非公開（公式資料なし） |

- 切り替え時は `ERole` の `eConsole` / `eMultimedia`（既定のデバイス）と `eCommunications`（既定の通信デバイス）の 3 つすべてに設定します（[ERole](https://learn.microsoft.com/en-us/windows/win32/api/mmdeviceapi/ne-mmdeviceapi-erole)）。
- 対象は状態が `DEVICE_STATE_ACTIVE` の再生デバイス（`eRender`）のみです。
- `Install-AudioShortcuts.ps1` は `Set-AudioOutput.ps1 -List -AsObject` でデバイス一覧を取得し、`WScript.Shell` の `CreateShortcut` でショートカットを作成します。

### 編集時の注意

- スクリプト内のメッセージとコメントはすべて英語です。日本語を追加する場合は、`.ps1` を **UTF-8 (BOM 付き)** で保存してください。BOM がないと Windows PowerShell 5.1 で日本語が文字化けします。
- 改行コードは `.gitattributes` で CRLF に統一しています。
