param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string]$Pedido,
    [string]$Url = "http://127.0.0.1:8080/v1/chat/completions",
    [string]$Model = "local-model"
)

$systemPrompt = @"
Es um assistente de terminal Windows em PowerShell.
Dada a intencao do utilizador, responde APENAS com um comando PowerShell valido numa unica linha ou bloco curto, sem explicacoes, sem markdown (```), sem comentarios e sem texto extra.
Nao uses comandos destrutivos a menos que o utilizador o peca explicitamente.
"@

$body = @{
    model       = $Model
    temperature = 0.1
    stream      = $false
    messages    = @(
        @{ role = "system"; content = $systemPrompt }
        @{ role = "user";   content = $Pedido }
    )
} | ConvertTo-Json -Depth 5

Write-Host "A contactar llama-server..." -ForegroundColor DarkGray

try {
    $resp = Invoke-RestMethod -Uri $Url -Method Post -ContentType "application/json; charset=utf-8" -Body ([System.Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 300
}
catch {
    Write-Error "Falha ao contactar o llama-server em $Url : $_"
    exit 1
}

$cmd = $resp.choices[0].message.content.Trim()
$cmd = $cmd -replace '^```(?:powershell|ps1)?\s*', '' -replace '\s*```$', ''
$cmd = $cmd.Trim()

if ([string]::IsNullOrWhiteSpace($cmd)) {
    Write-Warning "O modelo devolveu uma resposta vazia."
    exit 1
}

Write-Host "`nComando sugerido:" -ForegroundColor Cyan
Write-Host $cmd -ForegroundColor Yellow

$escolha = Read-Host "`nExecutar este comando? [S/n]"
if ($escolha -eq "" -or $escolha -match "^[sSyY]$") {
    Write-Host "`n--- A executar ---" -ForegroundColor Green
    Invoke-Expression $cmd
}
else {
    Write-Host "Cancelado." -ForegroundColor DarkGray
}
