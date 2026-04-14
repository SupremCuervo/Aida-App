# Despliega las Edge Functions que usa la app móvil Aida (no modifica aida-web Next.js).
# Requisitos: Node.js + npm, `supabase login` y `supabase link` en aida-web\supabase.
# La CLI se instala en aida-web\supabase\node_modules (no uses npm install -g supabase).
#
# Uso (PowerShell):
#   cd "...\AppAida\aida\scripts"
#   .\desplegar_edge_supabase.ps1
#
# Una sola función:
#   cd "...\aida-web\supabase"
#   npm install
#   .\node_modules\.bin\supabase.cmd functions deploy aida-data

$ErrorActionPreference = "Stop"

function Escribir-AyudaInstalacionSupabase {
	Write-Host ""
	Write-Host "No se encontró Node/npm para instalar la CLI en esta carpeta del repo." -ForegroundColor Red
	Write-Host ""
	Write-Host "Opciones en Windows:" -ForegroundColor Yellow
	Write-Host "  • Instala Node.js LTS: https://nodejs.org/"
	Write-Host "  • O instala la CLI global con winget: winget install Supabase.Supabase"
	Write-Host "  • O Scoop: scoop bucket add supabase https://github.com/supabase/scoop-bucket.git"
	Write-Host "           scoop install supabase"
	Write-Host ""
	Write-Host "(npm install -g supabase no está soportado por Supabase.)" -ForegroundColor DarkGray
	Write-Host ""
	Write-Host "Luego: supabase login"
	Write-Host "       cd aida-web\supabase"
	Write-Host "       supabase link --project-ref TU_PROJECT_REF"
	Write-Host ""
	Write-Host "Documentación: https://supabase.com/docs/guides/cli/getting-started" -ForegroundColor DarkGray
	Write-Host ""
}

function Get-RutaSupabaseBin {
	param([Parameter(Mandatory = $true)][string] $SupabaseDir)
	$globalCli = Get-Command supabase -ErrorAction SilentlyContinue
	if ($globalCli) {
		return @{ Tipo = "path"; Valor = $globalCli.Source }
	}
	$binDir = Join-Path $SupabaseDir "node_modules\.bin"
	if (-not (Test-Path -LiteralPath $binDir)) {
		return $null
	}
	$cmd = Join-Path $binDir "supabase.cmd"
	if (Test-Path -LiteralPath $cmd) {
		return @{ Tipo = "path"; Valor = $cmd }
	}
	$exe = Join-Path $binDir "supabase.exe"
	if (Test-Path -LiteralPath $exe) {
		return @{ Tipo = "path"; Valor = $exe }
	}
	$unix = Join-Path $binDir "supabase"
	if (Test-Path -LiteralPath $unix) {
		return @{ Tipo = "path"; Valor = $unix }
	}
	return $null
}

function Invoke-DeploySupabaseFunction {
	param(
		[Parameter(Mandatory = $true)][string] $NombreFuncion,
		[Parameter(Mandatory = $true)][string] $RutaSupabase
	)
	& $RutaSupabase functions deploy $NombreFuncion
	if ($null -ne $LASTEXITCODE -and $LASTEXITCODE -ne 0) {
		throw "Deploy falló para $NombreFuncion (código de salida $LASTEXITCODE)"
	}
}

$scriptsDir = $PSScriptRoot
$repoRoot = Resolve-Path (Join-Path $scriptsDir "..\..\..")
$supabaseDir = Join-Path $repoRoot "aida-web\supabase"

if (-not (Test-Path $supabaseDir)) {
	Write-Error "No se encontró aida-web\supabase en: $supabaseDir"
	exit 1
}

$pkgJson = Join-Path $supabaseDir "package.json"
if (-not (Test-Path -LiteralPath $pkgJson)) {
	Write-Error "Falta package.json en: $supabaseDir"
	exit 1
}

$info = Get-RutaSupabaseBin -SupabaseDir $supabaseDir
if (-not $info) {
	# Preferir el .cmd real de Node (evita alias/función "npm" rota).
	$npmCmd = Get-Command npm.cmd -CommandType Application -ErrorAction SilentlyContinue
	if (-not $npmCmd) {
		$npmCmd = Get-Command npm -CommandType Application -ErrorAction SilentlyContinue
	}
	if (-not $npmCmd) {
		$npmCmd = Get-Command npm -ErrorAction SilentlyContinue
	}
	if (-not $npmCmd) {
		Escribir-AyudaInstalacionSupabase
		exit 1
	}
	Write-Host 'Instalando CLI en aida-web\supabase (npm install; la primera vez puede tardar)…' -ForegroundColor DarkYellow
	Push-Location $supabaseDir
	try {
		# Argumentos en array: evita rarezas de parseo en algunos entornos (p. ej. que se ejecute "pm").
		& $npmCmd.Source @('install', '--no-fund', '--no-audit')
		if ($null -ne $LASTEXITCODE -and $LASTEXITCODE -ne 0) {
			throw ('npm install falló (código ' + $LASTEXITCODE + ')')
		}
	}
	finally {
		Pop-Location
	}
	$info = Get-RutaSupabaseBin -SupabaseDir $supabaseDir
}

if (-not $info) {
	Write-Error "No se encontró el ejecutable supabase tras npm install. Revisa errores de npm o usa winget install Supabase.Supabase."
	exit 1
}

Write-Host "Usando: $($info.Valor)" -ForegroundColor DarkGray
Write-Host "Desplegando desde: $supabaseDir" -ForegroundColor Cyan
Push-Location $supabaseDir

$funcs = @(
	"orientador-sync-auth",
	"alumno-validar-clave",
	"alumno-acceso",
	"aida-data"
)

try {
	foreach ($f in $funcs) {
		Write-Host "--- deploy $f ---" -ForegroundColor Yellow
		Invoke-DeploySupabaseFunction -NombreFuncion $f -RutaSupabase $info.Valor
	}
}
finally {
	Pop-Location
}

Write-Host "Listo. Revisa en Supabase Dashboard -> Edge Functions." -ForegroundColor Green
