# --- $PROFILE: Carregamento e consolidação robusta do PATH ---
$sys = [Environment]::GetEnvironmentVariable('Path', 'Machine') -split ';'
$usr = [Environment]::GetEnvironmentVariable('Path', 'User') -split ';'
$cur = $env:Path -split ';'

# Diretórios adicionais de ferramentas (adicione aqui se precisar de mais caminhos específicos)
$extraPaths = @(
    "$env:USERPROFILE\.cargo\bin"
) | Where-Object { $_ -and (Test-Path $_) }

# Junta o PATH do sistema, utilizador, sessão atual e caminhos extra, mantendo a ordem e eliminando duplicados
$combined = $sys + $usr + $cur + $extraPaths
$env:Path = ($combined | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object { $_.Trim() } | Select-Object -Unique) -join ';'

# --- Comando global 'ai' ---
function ai {
    param(
        [Parameter(Mandatory = $true, ValueFromRemainingArguments = $true)]
        [string[]]$Texto
    )
    & "$env:USERPROFILE\ps1\ai-ps.ps1" ($Texto -join " ")
}
