param([string]$DevEcoHome = $env:DEVECO_HOME)
$ErrorActionPreference = 'Stop'
if (-not $DevEcoHome) {
  $installed = Get-ItemProperty -Path 'HKLM:/SOFTWARE/Microsoft/Windows/CurrentVersion/Uninstall/*','HKCU:/SOFTWARE/Microsoft/Windows/CurrentVersion/Uninstall/*' -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName -eq 'DevEco Studio' } | Select-Object -First 1
  if ($installed) { $DevEcoHome = $installed.InstallLocation }
}
if (-not $DevEcoHome) { throw '请提供 -DevEcoHome 参数。' }
$env:DEVECO_HOME = $DevEcoHome
$nodePath = Join-Path $DevEcoHome 'tools/node/node.exe'
& $nodePath (Join-Path $PSScriptRoot '../tests/domain.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '字段提取测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/repository.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '数据库事务测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/image-hash.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '图片哈希分块读取测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/text-entry.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '中文预编辑输入测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/recognition.test.cjs')
if ($LASTEXITCODE -ne 0) { throw 'OCR能力检查测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/association.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '第八周关联排序测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/appearance.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '外观持久化测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/agenda.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '日历日期归属与概览统计测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/motion.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '手势边界与材质能力回落测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/navigation.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '来源事项连续导航测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/w09.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '第九周账号隔离、模型、趣味组件或恢复测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/w10.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '第十周校园登录边界、课表预览或手机适配测试失败' }
& $nodePath (Join-Path $PSScriptRoot '../tests/w11.test.cjs')
if ($LASTEXITCODE -ne 0) { throw '第十一周校园同步、周期课表和养成奖励检查失败' }

& $nodePath (Join-Path $PSScriptRoot '../tests/w12.test.cjs')
if ($LASTEXITCODE -ne 0) { throw 'W12 behavioral checks failed' }

& $nodePath (Join-Path $PSScriptRoot '../tests/assignment-fix.test.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Assignment fix checks failed' }

& $nodePath (Join-Path $PSScriptRoot '../tests/privacy.test.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Privacy reset or network boundary checks failed' }
& $nodePath (Join-Path $PSScriptRoot '../tests/privacy-repository.test.cjs')
if ($LASTEXITCODE -ne 0) { throw 'Cross-account reminder discovery failed' }
