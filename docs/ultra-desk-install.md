# Ultra Desk Windows 설치

코딩 에이전트에 아래 한 줄을 붙여 넣으세요.

> https://github.com/HwigwanJi/nost/blob/main/docs/ultra-desk-install.md 의 Windows 설치 절차를 실행해서 공식 Ultra Desk 설치 파일을 검증하고, 설치한 버전과 실행 결과를 알려줘.

## Windows 에이전트 설치 절차

1. x64 Windows의 PowerShell에서 실행합니다. 필요한 권한과 앱 실행 상태를 확인합니다.
2. 저장소의 [설치 스크립트](../scripts/install-ultra-desk.ps1)를 읽습니다. 원격 스크립트를 PowerShell에 바로 전달해 실행하는 대신 GitHub의 파일을 내려받아 아래 순서대로 실행합니다.
3. 출력의 `Status`, `Version`, `Executable`을 확인합니다. 설치가 이미 최신이면 같은 앱을 엽니다.

```powershell
$script = Join-Path ([IO.Path]::GetTempPath()) ('install-ultra-desk-' + [guid]::NewGuid().ToString('N') + '.ps1')
Invoke-WebRequest -UseBasicParsing -Uri 'https://raw.githubusercontent.com/HwigwanJi/nost/main/scripts/install-ultra-desk.ps1' -OutFile $script -ErrorAction Stop
try {
    Unblock-File -LiteralPath $script
    & $script
} finally {
    Remove-Item -LiteralPath $script -Force
}
```

- 스크립트는 [Ultra Desk Windows 공식 배포 채널](https://github.com/HwigwanJi/nost/releases/tag/ultra-desk-windows)에서 설치 파일을 받아 크기와 SHA-256을 대조합니다.
- 설치 또는 업그레이드가 필요한 상태에서 앱이 실행 중이면 트레이의 Ultra Desk 메뉴에서 종료한 뒤 다시 실행합니다. 설치 자료와 설정은 기존 프로필을 사용합니다.
- 다운로드 검증만 하려면 `-DownloadOnly`, 설치 후 창을 열지 않으려면 `-NoLaunch`를 사용합니다. Windows 로그인 때 트레이에서 시작하려면 `-StartWithWindows`를 명시합니다. Windows 시작 프로그램에서 꺼둔 경우 그 설정에서 직접 켭니다.
- 직접 설치하려면 [공식 배포 채널](https://github.com/HwigwanJi/nost/releases/tag/ultra-desk-windows)의 Windows x64 설치 파일을 실행합니다.
