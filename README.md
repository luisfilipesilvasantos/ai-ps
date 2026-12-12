# ai-ps — Local LLM PowerShell Assistant

Um assistente de terminal leve e rápido para Windows (**PowerShell 7+**) que traduz pedidos em linguagem natural para comandos PowerShell executáveis, utilizando uma instância local do `llama.cpp` (`llama-server.exe`) através da API compatível com OpenAI.

Projetado para ser minimalista, sem *frameworks* pesados, sem *bloat* de contexto e 100% *offline* na tua própria máquina.

---

## Funcionalidades

- **Execução 100% Local:** Comunica diretamente com o endpoint `/v1/chat/completions` do `llama-server.exe` (`http://127.0.0.1:8080`).
- **Baixíssima Latência e Pegada Mínima:** Um único script PowerShell sem dependências externas, ideal para modelos locais MoE ou quantizados (ex.: Qwen, DeepSeek, Gemma).
- **Segurança por Confirmação (`[S/n]`):** Mostra sempre o comando gerado antes de o executar no terminal e instrui o modelo a evitar operações destrutivas por omissão.
- **Alias Global (`ai`):** Integração direta no `$PROFILE` do PowerShell para invocar o assistente a partir de qualquer diretório sem precisar de aspas.
- **Limpeza Automática de Output:** Remove automaticamente blocos de formatação Markdown (` ```powershell `, ` ``` `) caso o modelo os inclua na resposta.

---

## Pré-requisitos

- **Windows 10 / 11** com **PowerShell 7+** (`pwsh`)
- **llama.cpp** (`llama-server.exe`) a correr localmente na porta `8080` (ou outra configurável)

### Exemplo de arranque do servidor local

```powershell
llama-server.exe -m caminho\para\o\modelo.gguf --host 127.0.0.1 --port 8080 -c 65536
```

---

## Código Completo

### 1. Script Principal (`ai-ps.ps1`)

Guarda este ficheiro em `C:\Users\<TEU_UTILIZADOR>\ps1\ai-ps.ps1`:

```powershell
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
```

### 2. Perfil Global do PowerShell (`$PROFILE`)

Ficheiro `C:\Users\<TEU_UTILIZADOR>\Documents\PowerShell\Microsoft.PowerShell_profile.ps1` com consolidação do `PATH` e a função global `ai` (que permite passar frases soltas sem precisar de aspas):

```powershell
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
```

---

## Instalação Rápida (Copiar e Colar no PowerShell)

Podes executar o bloco abaixo diretamente no terminal para criar o diretório, gravar o script, desbloqueá-lo e atualizar o teu `$PROFILE`:

```powershell
# 1. Criar pasta e gravar ai-ps.ps1
New-Item -ItemType Directory -Path "$env:USERPROFILE\ps1" -Force | Out-Null

@'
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
'@ | Set-Content -Path "$env:USERPROFILE\ps1\ai-ps.ps1" -Encoding UTF8

# 2. Desbloquear o ficheiro para evitar avisos de ExecutionPolicy
Unblock-File -Path "$env:USERPROFILE\ps1\ai-ps.ps1"

# 3. Atualizar e recarregar o $PROFILE
New-Item -ItemType File -Path $PROFILE -Force | Out-Null

@'
# --- $PROFILE: Carregamento e consolidação robusta do PATH ---
$sys = [Environment]::GetEnvironmentVariable('Path', 'Machine') -split ';'
$usr = [Environment]::GetEnvironmentVariable('Path', 'User') -split ';'
$cur = $env:Path -split ';'

$extraPaths = @(
    "$env:USERPROFILE\.cargo\bin"
) | Where-Object { $_ -and (Test-Path $_) }

$combined = $sys + $usr + $cur + $extraPaths
$env:Path = ($combined | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | ForEach-Object { $_.Trim() } | Select-Object -Unique) -join ';'

function ai {
    param(
        [Parameter(Mandatory = $true, ValueFromRemainingArguments = $true)]
        [string[]]$Texto
    )
    & "$env:USERPROFILE\ps1\ai-ps.ps1" ($Texto -join " ")
}
'@ | Set-Content -Path $PROFILE -Encoding UTF8

. $PROFILE
```

---

## Exemplos de Utilização

### Espaço livre nos discos

```text
PS C:\Users\luisf\ps1> .\ai-ps.ps1 "mostra o espaco livre em todos os discos"
A contactar llama-server...

Comando sugerido:
Get-PSDrive -PSProvider FileSystem | Select-Object Name, @{n='Usado(GB)';e={[math]::Round($_.Used/1GB,2)}}, @{n='Livre(GB)';e={[math]::Round($_.Free/1GB,2)}}, @{n='Total(GB)';e={[math]::Round(($_.Used+$_.Free)/1GB,2)}} | Format-Table -AutoSize

Executar este comando? [S/n]: S

--- A executar ---

Name Usado(GB) Livre(GB) Total(GB)
---- --------- --------- ---------
C       903,01     27,46    930,46
D      1829,51     33,51   1863,02
E        98,10     13,68    111,78
F         0,00     14,41     14,41
Temp    903,01     27,46    930,46
```

### Processos com maior consumo de memória (usando o comando global `ai`)

```text
PS C:\Users\luisf> ai mostra os processos que estao a gastar mais memoria
A contactar llama-server...

Comando sugerido:
Get-Process | Sort-Object WorkingSet64 -Descending | Select-Object -First 10 Name, Id, @{Name="MemoriaMB";Expression={[math]::Round($_.WorkingSet64 / 1MB, 2)}}

Executar este comando? [S/n]: S

--- A executar ---

Name                  Id MemoriaMB
----                  -- ---------
llama-server       27788  22248,15
Memory Compression  3524   1233,65
chrome             28248   1082,05
explorer            9808    469,27
MsMpEng             5008    427,80
```

### Outros exemplos práticos

```powershell
ai lista todos os ficheiros maiores que 500MB nesta pasta
ai mostra as portas TCP abertas e os respetivos processos
ai mostra o uso de GPU e memoria de video
```

---

## Parâmetros Avançados

Caso pretendas apontar para outra porta, servidor na rede local ou modelo específico:

```powershell
.\ai-ps.ps1 -Pedido "ver servicos parados" -Url "http://127.0.0.1:8080/v1/chat/completions" -Model "qwen"
```

---

## Estrutura do Repositório

```text
ai-ps/
├── ai-ps.ps1       # Script principal que comunica com o llama-server
├── profile.ps1     # Exemplo de configuração do $PROFILE com a função global 'ai'
└── README.md       # Documentação do projeto
```

---

## Licença

MIT