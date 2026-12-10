@echo off
setlocal EnableExtensions DisableDelayedExpansion
set "setup_file="
set "setup_dir="
set "apply_settings="
if /i "%~1"=="--apply-settings" set "apply_settings=1"
chcp 65001 >nul
title iPhone AirPlay 投屏

set "app_dir=%ProgramFiles%\uxplay-windows"
if defined ProgramW6432 set "app_dir=%ProgramW6432%\uxplay-windows"
if exist "%app_dir%\uxplay-windows.exe" goto launch

set "native_arch=%PROCESSOR_ARCHITECTURE%"
if defined PROCESSOR_ARCHITEW6432 set "native_arch=%PROCESSOR_ARCHITEW6432%"
if /i not "%native_arch%"=="AMD64" goto unsupported

rem Fixed version and SHA-256 from the project's GitHub release.
set "download_url=https://github.com/leapbtw/uxplay-windows/releases/download/2.0.0.1736/uxplaywindows-installer.msi"
set "expected_sha256=d499873a18403e7594ca5e780cc0833cfa58d6e3a794fa1d360f41be3eb78077"
set "setup_dir=%TEMP%\uxplay-setup-%RANDOM%-%RANDOM%"
mkdir "%setup_dir%"
if errorlevel 1 goto download_error
set "setup_file=%setup_dir%\uxplaywindows-installer.msi"
if exist "%~dp0uxplaywindows-installer.msi" goto local_installer

echo 正在从 GitHub 下载 uxplay-windows，约 96 MB。
"%SystemRoot%\System32\curl.exe" --fail --location --retry 2 --connect-timeout 15 --speed-limit 1024 --speed-time 60 --progress-bar --output "%setup_file%" "%download_url%"
if errorlevel 1 goto download_error
goto verify

:local_installer
copy /b /y "%~dp0uxplaywindows-installer.msi" "%setup_file%" >nul
if errorlevel 1 goto download_error

:verify
echo 正在校验安装包。
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command "$ErrorActionPreference = 'Stop'; if ((Get-FileHash -Algorithm SHA256 -LiteralPath $env:setup_file).Hash -ne $env:expected_sha256) { exit 1 }; exit 0"
if errorlevel 1 goto hash_error

echo 请在弹出的窗口中完成安装。安装时可能需要管理员授权。
"%SystemRoot%\System32\msiexec.exe" /i "%setup_file%" /norestart
set "setup_code=%errorlevel%"
call :cleanup
if "%setup_code%"=="3010" goto reboot
if not "%setup_code%"=="0" goto install_error
if not exist "%app_dir%\uxplay-windows.exe" goto custom_location

:launch
set "uxplay_settings=%APPDATA%\leapbtw\uxplay-windows"
set "uxplay_config=%uxplay_settings%\arguments.txt"
set "uxplay_timing=%uxplay_settings%\launcher-timing.conf"
if exist "%ProgramData%\uxplay-windows\arguments.txt" goto run_receiver
if not defined apply_settings if exist "%uxplay_config%" goto start_receiver

rem Apply the tested settings on first use or on explicit request.
"%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop'; $config = $env:uxplay_config; $timing = $env:uxplay_timing;" ^
  "[IO.Directory]::CreateDirectory($env:uxplay_settings) | Out-Null; $name = [Environment]::MachineName -replace '[^A-Za-z0-9_-]', '-';" ^
  "$arguments = '-n ' + $name + ' -nh -fps 60 -vsync 130';" ^
  "if ($timing -match '^[!-~]+$') { $arguments += ' -rc ' + $timing.Replace('\', '/') };" ^
  "if (Test-Path -LiteralPath $config) { Copy-Item -LiteralPath $config -Destination ($config + '.bak-' + [guid]::NewGuid().ToString('N')) };" ^
  "$sink = 'd3d11videosink ts-offset=-100000000 fullscreen-toggle-mode=alt-enter';" ^
  "[IO.File]::WriteAllText($timing, 'vs ' + [char]34 + $sink + [char]34 + [Environment]::NewLine);" ^
  "$settings = 'HKCU:\Software\leapbtw\uxplay-windows'; if (-not (Test-Path -LiteralPath $settings)) { New-Item -Path $settings -Force | Out-Null };" ^
  "New-ItemProperty -LiteralPath $settings -Name renderer_mode -Value auto -PropertyType String -Force | Out-Null;" ^
  "New-ItemProperty -LiteralPath $settings -Name force_fs_enabled -Value false -PropertyType String -Force | Out-Null;" ^
  "[IO.File]::WriteAllText($config, $arguments + [Environment]::NewLine)"
if errorlevel 1 goto config_error

:start_receiver
rem The wrapper splits -rc paths on spaces. Use a process-only path when needed.
if exist "%uxplay_timing%" if exist "%uxplay_config%" (
  "%SystemRoot%\System32\findstr.exe" /l /c:" -rc " "%uxplay_config%" >nul
  if errorlevel 1 (
    "%SystemRoot%\System32\findstr.exe" /l /c:" -fps 60 -vsync " "%uxplay_config%" >nul
    if not errorlevel 1 set "UXPLAYRC=%uxplay_timing%"
  )
)

:run_receiver
"%SystemRoot%\System32\tasklist.exe" /fi "imagename eq uxplay-windows.exe" /nh | "%SystemRoot%\System32\findstr.exe" /i /b /c:"uxplay-windows.exe" >nul
if not errorlevel 1 goto already_running
if exist "%app_dir%\d3dcompiler_47.dll" (
  call :repair_renderer
  if errorlevel 1 goto renderer_error
)
start "" /D "%app_dir%" "%app_dir%\uxplay-windows.exe"
if errorlevel 1 goto launch_error
echo 已启动 uxplay-windows。请查看任务栏右下角的托盘图标。
echo 将两台设备连到同一局域网，再在 iPhone 的「控制中心」打开「屏幕镜像」。
pause
exit /b 0

:already_running
echo uxplay-windows 已在运行。要应用新设置，请先从托盘退出，再运行此脚本。
pause
exit /b 0

:download_error
call :cleanup
echo 无法取得安装包。可在项目发布页下载 uxplaywindows-installer.msi，
echo 将它放到本脚本旁边，再重新运行脚本。
echo https://github.com/leapbtw/uxplay-windows/releases/latest
goto failed

:hash_error
call :cleanup
echo 安装包校验失败，安装已取消。请重新运行脚本。
goto failed

:unsupported
echo 脚本的自动安装适用于 Windows 10/11 x64。
echo 如果使用 ARM64，请查看项目发布页上的 ARM64 版本说明。
echo https://github.com/leapbtw/uxplay-windows/releases/latest
goto failed

:reboot
echo 安装程序要求重新启动电脑。重启后可从开始菜单打开 uxplay-windows。
pause
exit /b 0

:install_error
echo 安装程序已退出，返回代码 %setup_code%。可重新运行脚本。
goto failed

:custom_location
echo 安装已完成。请从 Windows 开始菜单打开 uxplay-windows。
pause
exit /b 0

:config_error
echo 无法保存 UxPlay 启动参数。可从 Windows 开始菜单打开 uxplay-windows。
goto failed

:renderer_error
echo 无法应用 DLL 兼容修复。请确认 Windows 管理员授权，或参考 README 的手动修复方法。
goto failed

:launch_error
echo 启动失败。请从 Windows 开始菜单打开 uxplay-windows。
goto failed

:failed
pause
exit /b 1

:repair_renderer
rem The pinned release bundles a compiler DLL built for Windows build 26100.
set "uxplay_powershell=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "uxplay_powershell=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
"%uxplay_powershell%" -NoProfile -Command ^
  "$ErrorActionPreference = 'Stop'; $repair = {" ^
  "  $build = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion').CurrentBuildNumber;" ^
  "  if ([int]$build -ge 26100) { return };" ^
  "  $programFiles = [Environment]::GetFolderPath([Environment+SpecialFolder]::ProgramFiles);" ^
  "  $bundled = Join-Path $programFiles 'uxplay-windows\d3dcompiler_47.dll';" ^
  "  if (-not (Test-Path -LiteralPath $bundled -PathType Leaf)) { return };" ^
  "  Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Utility\Microsoft.PowerShell.Utility.psd1');" ^
  "  $expected = 'D4EB880C9E7DA8A28A74694B2221EF2B7B40C6CEDB745590FF5226F18846D067';" ^
  "  if ((Get-FileHash -Algorithm SHA256 -LiteralPath $bundled).Hash -ne $expected) { return };" ^
  "  Import-Module (Join-Path $PSHOME 'Modules\Microsoft.PowerShell.Security\Microsoft.PowerShell.Security.psd1');" ^
  "  $system = Join-Path ([Environment]::SystemDirectory) 'd3dcompiler_47.dll';" ^
  "  if ((Get-AuthenticodeSignature -LiteralPath $system).Status -ne 'Valid') { throw 'Could not verify the Windows compiler DLL' };" ^
  "  Rename-Item -LiteralPath $bundled -NewName 'd3dcompiler_47.dll.bak' -ErrorAction Stop;" ^
  "}; try { & $repair } catch [UnauthorizedAccessException] {" ^
  "  $command = '$ErrorActionPreference = ''Stop''; ' + $repair.ToString();" ^
  "  $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command));" ^
  "  $process = Start-Process -FilePath (Join-Path $PSHOME 'powershell.exe') -ArgumentList '-NoProfile','-EncodedCommand',$encoded -Verb RunAs -Wait -PassThru -WindowStyle Hidden;" ^
  "  if ($process.ExitCode -ne 0) { throw 'The elevated DLL repair failed' };" ^
  "}"
exit /b %errorlevel%

:cleanup
if defined setup_file if exist "%setup_file%" del /q "%setup_file%" >nul 2>&1
if defined setup_file if exist "%setup_dir%" rd "%setup_dir%" >nul 2>&1
exit /b 0
