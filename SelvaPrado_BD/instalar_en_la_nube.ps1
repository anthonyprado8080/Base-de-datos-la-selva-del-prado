<#
.SYNOPSIS
  Instala bd_selva_prado en un PostgreSQL de la nube (por ejemplo Railway) desde esta computadora.

.DESCRIPTION
  1. Ejecuta 01, 02, 03 (datos de prueba, opcional), 04, 06 y 08 sobre la base indicada.
  2. Crea el usuario de la aplicación (selva_web) con una contraseña aleatoria.
  3. Muestra las variables de entorno para pegar en el servicio web.
  4. Opcional: asigna la contraseña web del administrador.

.EXAMPLE
  .\instalar_en_la_nube.ps1 -Url "postgresql://postgres:CLAVE@HOST:PUERTO/railway"
  (en Railway: servicio Postgres > Variables > DATABASE_PUBLIC_URL)

.EXAMPLE
  .\instalar_en_la_nube.ps1 -Url "..." -SinDatosDePrueba
#>
param(
    [Parameter(Mandatory = $true)] [string] $Url,
    [switch] $SinDatosDePrueba,
    [string] $UsuarioApp = "selva_web"
)
$ErrorActionPreference = "Stop"
$carpeta = $PSScriptRoot

# ---------- psql ----------
$psql = (Get-Command psql -ErrorAction SilentlyContinue).Source
if (-not $psql) {
    $psql = Get-ChildItem "C:\Program Files\PostgreSQL\*\bin\psql.exe" -ErrorAction SilentlyContinue |
            Sort-Object FullName -Descending | Select-Object -First 1 -ExpandProperty FullName
}
if (-not $psql) { throw "No encontré psql.exe. Instala PostgreSQL o agrega su carpeta bin al PATH." }
$env:PGCLIENTENCODING = "UTF8"

function Invoke-Psql([string[]] $argumentos) {
    & $psql $Url -X -q -v ON_ERROR_STOP=1 @argumentos
    if ($LASTEXITCODE -ne 0) { throw "psql terminó con error (código $LASTEXITCODE)." }
}

Write-Host "Conectando a la base de la nube..." -ForegroundColor Cyan
$existe = & $psql $Url -X -At -c "SELECT to_regclass('public.pedido') IS NOT NULL"
if ($LASTEXITCODE -ne 0) { throw "No pude conectarme. Revisa la dirección (DATABASE_PUBLIC_URL)." }
if ($existe -eq "t") {
    throw "La base ya tiene las tablas instaladas. Para reinstalar, borra el servicio Postgres y crea uno nuevo."
}

# ---------- scripts ----------
$scripts = @("01_tablas", "02_funciones_triggers")
if (-not $SinDatosDePrueba) { $scripts += "03_datos" }
$scripts += @("04_vistas", "06_seguridad", "08_aplicacion_web")
foreach ($s in $scripts) {
    Write-Host "  Ejecutando $s.sql" -ForegroundColor Gray
    Invoke-Psql @("-f", (Join-Path $carpeta "$s.sql")) | Out-Null
}

# ---------- usuario de la aplicación ----------
function New-Secreto([int] $bytes) {
    $b = New-Object byte[] $bytes
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b)
    return $b
}
$claveApp = ([Convert]::ToBase64String((New-Secreto 24))).TrimEnd("=").Replace("+", "-").Replace("/", "_")
$appKey = "base64:" + [Convert]::ToBase64String((New-Secreto 32))

$sqlRol = @"
SELECT format('CREATE ROLE %I LOGIN', :'usuario')
 WHERE NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = :'usuario') \gexec
SELECT format('ALTER ROLE %I LOGIN PASSWORD %L', :'usuario', :'clave') \gexec
SELECT format('GRANT rol_selva_app TO %I', :'usuario') \gexec
"@
$sqlRol | & $psql $Url -X -q -v ON_ERROR_STOP=1 -v "usuario=$UsuarioApp" -v "clave=$claveApp" -f - | Out-Null
if ($LASTEXITCODE -ne 0) { throw "No pude crear el usuario $UsuarioApp." }
Write-Host "Base instalada y usuario $UsuarioApp creado." -ForegroundColor Green

# ---------- variables para el servicio web ----------
$variables = @"
APP_NAME="La Selva del Prado"
APP_ENV=production
APP_DEBUG=false
APP_KEY=$appKey
APP_LOCALE=es
APP_FALLBACK_LOCALE=es
LOG_CHANNEL=stderr
DB_CONNECTION=pgsql
DB_HOST=`${{Postgres.PGHOST}}
DB_PORT=`${{Postgres.PGPORT}}
DB_DATABASE=`${{Postgres.PGDATABASE}}
DB_USERNAME=$UsuarioApp
DB_PASSWORD=$claveApp
SESSION_DRIVER=file
CACHE_STORE=file
QUEUE_CONNECTION=sync
RAILPACK_SKIP_MIGRATIONS=true
"@
$archivo = Join-Path $carpeta "variables_railway.txt"
Set-Content -Path $archivo -Value $variables -Encoding utf8
Write-Host ""
Write-Host "Variables para el servicio web guardadas en:" -ForegroundColor Yellow
Write-Host "  $archivo"
Write-Host "Cópialas en Railway (servicio web > Variables > Raw Editor) y luego BORRA ese archivo:"
Write-Host "contiene la contraseña de la base y la clave de la aplicación." -ForegroundColor Yellow

# ---------- contraseña del administrador ----------
$respuesta = Read-Host "`n¿Asignar ahora la contraseña web del administrador (DNI 40000001)? (s/n)"
if ($respuesta -match '^[sS]') {
    $php = (Get-Command php -ErrorAction SilentlyContinue).Source
    $web = Join-Path (Split-Path $carpeta -Parent) "SelvaPrado_Web"
    if (-not $php -or -not (Test-Path (Join-Path $web "artisan"))) {
        Write-Host "No encontré PHP o la carpeta SelvaPrado_Web; hazlo después con: php artisan selva:clave 40000001" -ForegroundColor Yellow
    } else {
        $u = [System.Uri]($Url -replace '^postgres(ql)?://', 'http://')
        $dni = Read-Host "DNI del administrador [40000001]"
        if (-not $dni) { $dni = "40000001" }
        # Variables solo para este proceso: Laravel les da prioridad sobre el .env local.
        $env:DB_CONNECTION = "pgsql"; $env:DB_HOST = $u.Host; $env:DB_PORT = "$($u.Port)"
        $env:DB_DATABASE = $u.AbsolutePath.TrimStart('/'); $env:DB_USERNAME = $UsuarioApp; $env:DB_PASSWORD = $claveApp
        try { & $php (Join-Path $web "artisan") selva:clave $dni }
        finally { Remove-Item Env:DB_CONNECTION, Env:DB_HOST, Env:DB_PORT, Env:DB_DATABASE, Env:DB_USERNAME, Env:DB_PASSWORD -ErrorAction SilentlyContinue }
    }
}
Write-Host "`nListo." -ForegroundColor Green
