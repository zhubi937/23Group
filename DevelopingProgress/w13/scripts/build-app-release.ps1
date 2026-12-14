param([string]$DevEcoHome=(Join-Path $env:USERPROFILE 'Desktop/DevEco Studio'))
$ErrorActionPreference='Stop'
$projectRoot=Split-Path -Parent $PSScriptRoot
if(!(Test-Path -LiteralPath (Join-Path $DevEcoHome 'tools/hvigor/bin/hvigorw.js'))){throw '请通过 -DevEcoHome 指定DevEco Studio安装目录'}
$env:DEVECO_SDK_HOME=Join-Path $DevEcoHome 'sdk'
$env:JAVA_HOME=Join-Path $DevEcoHome 'jbr'
$env:PATH=(Join-Path $DevEcoHome 'tools/node')+';'+(Join-Path $DevEcoHome 'jbr/bin')+';'+$env:PATH
$utf8=[Text.UTF8Encoding]::new($false)
[IO.File]::WriteAllText((Join-Path $projectRoot 'local.properties'),'sdk.dir='+$env:DEVECO_SDK_HOME.Replace('\','/')+[Environment]::NewLine,[Text.Encoding]::ASCII)
$nativeTypes=Join-Path $projectRoot 'entry/src/main/cpp/types/libjtocr'
$nativeDep=Join-Path $projectRoot 'entry/oh_modules/libjtocr.so'
New-Item -ItemType Directory -Force -Path $nativeDep | Out-Null
Get-ChildItem -LiteralPath $nativeTypes -File | ForEach-Object {Copy-Item -LiteralPath $_.FullName -Destination $nativeDep}
Push-Location $projectRoot
try {
 & (Join-Path $DevEcoHome 'tools/node/node.exe') (Join-Path $DevEcoHome 'tools/hvigor/bin/hvigorw.js') --mode project -p product=default -p buildMode=release assembleApp --no-daemon
 if($LASTEXITCODE -ne 0){throw 'Release APP构建失败'}
 Write-Host '构建完成。使用Build > Upload Product，经本人登录创建/关联应用、云签名后上传；未补齐隐私等资料前不要提交公开审核。'
} finally {Pop-Location}
