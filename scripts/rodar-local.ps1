# Robo dos cadernos tecnicos SINAPI rodando no PC do Milton (desde 01/12/2026 a Caixa responde 403 aos
# servidores do GitHub). Faz o mesmo que o workflow cadernos-semanal.yml e abre uma issue (vira e-mail)
# quando ha novidade ou falha.
#   powershell -File rodar-local.ps1            -> roda uma vez
#   powershell -File rodar-local.ps1 -Instalar  -> registra a tarefa agendada "Milton - Cadernos local" (segunda, 09:30)
param([switch]$Instalar)
$repo = Split-Path -Parent $PSScriptRoot
if ($Instalar) {
    $acao = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -WindowStyle Hidden -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    $gat = New-ScheduledTaskTrigger -Weekly -DaysOfWeek Monday -At 09:30
    $cfg = New-ScheduledTaskSettingsSet -StartWhenAvailable -ExecutionTimeLimit (New-TimeSpan -Hours 4)
    Register-ScheduledTask -TaskName "Milton - Cadernos local" -Action $acao -Trigger $gat -Settings $cfg -Description "Robo dos cadernos tecnicos SINAPI (Caixa bloqueia o GitHub): publica em engmiltonjose/miltonjose-cadernostecnicos" -Force | Out-Null
    Write-Output "Tarefa 'Milton - Cadernos local' registrada (segunda, 09:30; se o PC estiver desligado, roda quando ligar)."
    exit 0
}
Set-Location $repo
$PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'   # >> tambem em UTF-8
$env:PYTHONUTF8 = "1"
$env:PYTHONIOENCODING = "utf-8"
$log = Join-Path $repo "saida\execucao-local.log"
$dono = "engmiltonjose"

if (Test-Path saida) { Remove-Item -Recurse -Force saida }
New-Item -ItemType Directory -Force saida | Out-Null
"Inicio: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')" | Out-File $log -Encoding utf8

git pull -q *>> $log
python scripts/atualizar_cadernos.py *>> $log
$codigo = $LASTEXITCODE

git add dados/
git diff --cached --quiet
if ($LASTEXITCODE -ne 0) {
    git commit -q -m "Cadernos tecnicos: atualizacao automatica (PC) $(Get-Date -Format yyyy-MM-dd)" *>> $log
    git push -q *>> $log
}

if (Test-Path saida\novidades.md) {
    $titulo = (Get-Content saida\titulo.txt -Raw -Encoding UTF8).Trim()
    gh issue create -R "$dono/miltonjose-cadernostecnicos" --assignee $dono --title $titulo --body-file saida\novidades.md *>> $log
} elseif ($codigo -ne 0) {
    gh issue create -R "$dono/miltonjose-cadernostecnicos" --assignee $dono --title "Robo dos cadernos tecnicos (PC) falhou antes do relatorio" --body "O robo parou antes de montar o relatorio. Log no PC: $log - peca ao Claude para olhar." *>> $log
}
"Fim: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') (codigo $codigo)" | Out-File $log -Append -Encoding utf8
