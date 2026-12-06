# 3D_escaping
Escape the room :)

## Playable 3D Room v0.1

接上 Basys 3 的 USB 與 VGA，使用 Vivado Hardware Manager 將
`build/room404_top.bit` 載入 FPGA。SW0 往上重設，往下開始。上方向鍵前進、
下方向鍵後退、左右方向鍵轉向。長按可持續操作。

### 使用 Vivado 2022.1 重建

從 Repository 根目錄執行以下 PowerShell 指令。建置在暫存目錄執行，
以便 Vivado 使用全英文路徑。成功後將目前版本的 bitstream 與報告複製到 `build/v0.2/`。

```powershell
$roomBuild = Join-Path ([IO.Path]::GetTempPath()) ("room404-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $roomBuild | Out-Null
Copy-Item -LiteralPath rtl,constraints,scripts -Destination $roomBuild -Recurse
Push-Location -LiteralPath $roomBuild
try {
    vivado -mode batch -source scripts/build_basys3.tcl
    if ($LASTEXITCODE -ne 0) { throw "ROOM404 build failed in $roomBuild" }
} finally {
    Pop-Location
}
New-Item -ItemType Directory -Path build/v0.2 -Force | Out-Null
Copy-Item -LiteralPath (Join-Path $roomBuild 'room404_top.bit') -Destination build/v0.2
Get-ChildItem -LiteralPath $roomBuild -Filter '*.rpt' | Copy-Item -Destination build/v0.2
```

## 牆面辨識與碰撞除錯（v0.2）

使用 `build/v0.2/room404_top.bit`。SW1 開啟左上角小地圖，關閉時恢復完整
3D 畫面。灰白是牆，深灰是空地，綠點是玩家，黃色短線是面向。
正撞牆時綠點應停在原位。斜撞時綠點可沿牆走，垂直牆面的分量會被阻擋。

東側外牆中段為青色，北側內牆為琥珀色。暗色垂直接縫標出牆面格界。
原始 `build/room404_top.bit` 仍是 v0.1，完整備份在 `build/room404-v0.1.zip`。
