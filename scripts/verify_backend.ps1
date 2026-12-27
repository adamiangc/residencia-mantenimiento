# =====================================================================
# Verificación integral del backend — PARTE 3
# Uso:  .\scripts\verify_backend.ps1
# Requiere: API corriendo en http://localhost:9888
# =====================================================================

$ErrorActionPreference = "Stop"
$base = "http://localhost:9888"
$suffix = Get-Random -Maximum 999999        # ← único por ejecución
$script:ok = 0
$script:fail = 0
$script:secciones = @{}

function Check($seccion, $nombre, $cond, $detalle = "") {
    if (-not $script:secciones.ContainsKey($seccion)) {
        $script:secciones[$seccion] = @{ ok = 0; fail = 0 }
    }
    if ($cond) {
        $script:ok++; $script:secciones[$seccion].ok++
        Write-Host ("  [OK]   {0} {1}" -f $nombre, $detalle) -ForegroundColor Green
    } else {
        $script:fail++; $script:secciones[$seccion].fail++
        Write-Host ("  [FAIL] {0} {1}" -f $nombre, $detalle) -ForegroundColor Red
    }
}

function Try-Call($scriptBlock) {
    try { return @{ ok = $true; value = & $scriptBlock } }
    catch {
        return @{
            ok = $false
            status = $_.Exception.Response.StatusCode.value__
            message = $_.ErrorDetails.Message
        }
    }
}

# =====================================================================
# 1. HEALTH & ROOT
# =====================================================================
Write-Host "`n=== 1. HEALTH & ROOT ===" -ForegroundColor Cyan
$sec = "1. Health"

$r = Try-Call { Invoke-RestMethod "$base/health" }
Check $sec "GET /health" ($r.ok -and $r.value -eq "Healthy") "-> $($r.value)"

$r = Try-Call { Invoke-RestMethod "$base/" }
Check $sec "GET /" ($r.ok -and $r.value.status -eq "ok") "-> $($r.value.name) v$($r.value.version)"

$r = Try-Call { Invoke-WebRequest "$base/swagger/v1/swagger.json" -UseBasicParsing }
Check $sec "GET /swagger/v1/swagger.json" ($r.ok -and $r.value.StatusCode -eq 200)

# =====================================================================
# 2. AUTH
# =====================================================================
Write-Host "`n=== 2. AUTH ===" -ForegroundColor Cyan
$sec = "2. Auth"

$login = $null
foreach ($pwd in @("admin", "Administrador1")) {
    $r = Try-Call {
        Invoke-RestMethod -Method Post -Uri "$base/api/auth/login" `
            -ContentType "application/json" `
            -Body ("{`"username`":`"admin`",`"password`":`"$pwd`"}")
    }
    if ($r.ok) { $login = $r.value; break }
}
Check $sec "POST /api/auth/login" ($null -ne $login) `
    "-> usuario=$($login.data.user.username) rol=$($login.data.user.rol)"

if (-not $login) {
    Write-Host "`nSin login no se puede continuar. Abortando." -ForegroundColor Red
    exit 1
}

$token = $login.data.token
$h = @{ Authorization = "Bearer $token" }

$r = Try-Call { Invoke-RestMethod -Method Post -Uri "$base/api/auth/logout" -Headers $h }
Check $sec "POST /api/auth/logout" ($r.ok)

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/auth/login" `
        -ContentType "application/json" `
        -Body '{"username":"admin","password":"mala"}'
}
Check $sec "Login incorrecto -> 401" (-not $r.ok -and $r.status -eq 401) "-> HTTP $($r.status)"

$r = Try-Call { Invoke-RestMethod "$base/api/usuarios" }
Check $sec "Sin token -> 401" (-not $r.ok -and $r.status -eq 401) "-> HTTP $($r.status)"

# =====================================================================
# 3. USUARIOS
# =====================================================================
Write-Host "`n=== 3. USUARIOS ===" -ForegroundColor Cyan
$sec = "3. Usuarios"

$r = Try-Call { Invoke-RestMethod "$base/api/usuarios" -Headers $h }
Check $sec "GET /api/usuarios" ($r.ok -and $r.value.data.Count -ge 1) `
    "-> $($r.value.data.Count) usuario(s)"

$uName = "test_$suffix"
$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/usuarios" -Headers $h `
        -ContentType "application/json" `
        -Body ("{`"username`":`"$uName`",`"password`":`"test1234`",`"rol`":`"Tecnico`"}")
}
Check $sec "POST /api/usuarios" ($r.ok -and $r.value.data.username -eq $uName)
$nuevoUuid = if ($r.ok) { $r.value.data.uuid } else { $null }

if ($nuevoUuid) {
    $r = Try-Call {
        Invoke-RestMethod -Method Post -Uri "$base/api/usuarios" -Headers $h `
            -ContentType "application/json" `
            -Body ("{`"username`":`"$uName`",`"password`":`"test1234`",`"rol`":`"Tecnico`"}")
    }
    Check $sec "Username duplicado -> 409" (-not $r.ok -and $r.status -eq 409) "-> HTTP $($r.status)"

    $r = Try-Call { Invoke-RestMethod -Method Delete -Uri "$base/api/usuarios/$nuevoUuid" -Headers $h }
    Check $sec "DELETE /api/usuarios/{uuid}" ($r.ok)
}

# =====================================================================
# 4. UBICACIONES
# =====================================================================
Write-Host "`n=== 4. UBICACIONES ===" -ForegroundColor Cyan
$sec = "4. Ubicaciones"

$ubicNombre = "Sala tecnica TEST $suffix"
$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/ubicaciones" -Headers $h `
        -ContentType "application/json" `
        -Body ("{`"nombre`":`"$ubicNombre`",`"planta`":`"-1`",`"tipo`":`"Sala tecnica`",`"semaforo`":`"Verde`"}")
}
Check $sec "POST /api/ubicaciones" ($r.ok) "-> status=$($r.status) msg=$($r.message)"
$ubicUuid = if ($r.ok) { $r.value.data.uuid } else { $null }

$r = Try-Call { Invoke-RestMethod "$base/api/ubicaciones?page=1&pageSize=10" -Headers $h }
Check $sec "GET /api/ubicaciones (paginado)" ($r.ok -and $r.value.total -ge 1) "-> total=$($r.value.total)"

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/ubicaciones" -Headers $h `
        -ContentType "application/json" `
        -Body '{"nombre":"","tipo":"x"}'
}
Check $sec "Validación (nombre vacío) -> 400" (-not $r.ok -and $r.status -eq 400)

# =====================================================================
# 5. MANTENIMIENTOS
# =====================================================================
Write-Host "`n=== 5. MANTENIMIENTOS ===" -ForegroundColor Cyan
$sec = "5. Mantenimientos"

if ($ubicUuid) {
    $r = Try-Call {
        Invoke-RestMethod -Method Post -Uri "$base/api/mantenimientos" -Headers $h `
            -ContentType "application/json" `
            -Body ("{`"ubicacionUuid`":`"$ubicUuid`",`"descripcion`":`"Revisar bomba TEST $suffix`",`"tipo`":`"Preventivo`",`"fechaProgramada`":`"2026-12-20`"}")
    }
    Check $sec "POST /api/mantenimientos" ($r.ok -and $r.value.data.estado -eq "Pendiente") "-> estado=$($r.value.data.estado)"
    $mantUuid = if ($r.ok) { $r.value.data.uuid } else { $null }

    if ($mantUuid) {
        $r = Try-Call {
            Invoke-RestMethod -Method Post -Uri "$base/api/mantenimientos/$mantUuid/finalizar" `
                -Headers $h -ContentType "application/json" -Body '{"finalizadoDesde":"PC"}'
        }
        Check $sec "POST /{uuid}/finalizar" ($r.ok -and $r.value.data.estado -eq "Finalizado") "-> estado=$($r.value.data.estado)"

        $r = Try-Call {
            Invoke-RestMethod -Method Post -Uri "$base/api/mantenimientos/$mantUuid/finalizar" `
                -Headers $h -ContentType "application/json" -Body '{"finalizadoDesde":"PC"}'
        }
        Check $sec "Finalizar dos veces -> 404" (-not $r.ok -and $r.status -eq 404)
    }

    $r = Try-Call {
        Invoke-RestMethod -Method Post -Uri "$base/api/mantenimientos" -Headers $h `
            -ContentType "application/json" `
            -Body ("{`"ubicacionUuid`":`"$ubicUuid`",`"descripcion`":`"Correctivo TEST $suffix`",`"tipo`":`"Correctivo`"}")
    }
    if ($r.ok) {
        $m2 = $r.value.data.uuid
        $r = Try-Call {
            Invoke-RestMethod -Method Post -Uri "$base/api/mantenimientos/$m2/rechazar" `
                -Headers $h -ContentType "application/json" -Body '{"motivoRechazo":"No procede TEST"}'
        }
        Check $sec "POST /{uuid}/rechazar" ($r.ok -and $r.value.data.estado -eq "Rechazado") "-> estado=$($r.value.data.estado)"
    }

    $r = Try-Call { Invoke-RestMethod "$base/api/mantenimientos?estado=Finalizado" -Headers $h }
    Check $sec "Filtro estado=Finalizado" ($r.ok -and $r.value.total -ge 1) "-> total=$($r.value.total)"
}

# =====================================================================
# 6. RECORDATORIOS
# =====================================================================
Write-Host "`n=== 6. RECORDATORIOS ===" -ForegroundColor Cyan
$sec = "6. Recordatorios"

if ($ubicUuid) {
    $r = Try-Call {
        Invoke-RestMethod -Method Post -Uri "$base/api/recordatorios" -Headers $h `
            -ContentType "application/json" `
            -Body ("{`"ubicacionUuid`":`"$ubicUuid`",`"tipo`":`"Preventivo`",`"periodicidad`":`"Mensual`",`"descripcion`":`"Revision mensual TEST $suffix`"}")
    }
    Check $sec "POST /api/recordatorios" ($r.ok)
}

# =====================================================================
# 7. REPUESTOS / PRODUCTOS / CONTACTOS
# =====================================================================
Write-Host "`n=== 7. INVENTARIO Y CONTACTOS ===" -ForegroundColor Cyan
$sec = "7. Inventario"

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/repuestos" -Headers $h `
        -ContentType "application/json" `
        -Body ("{`"codigo`":`"R-$suffix`",`"nombre`":`"Filtro TEST $suffix`",`"stock`":5,`"minimo`":10}")
}
Check $sec "POST /api/repuestos" ($r.ok -and $r.value.data.bajoMinimo -eq $true) "-> status=$($r.status) msg=$($r.message)"

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/productos" -Headers $h `
        -ContentType "application/json" `
        -Body ("{`"codigo`":`"P-$suffix`",`"descripcion`":`"Lejia TEST $suffix`",`"stock`":20,`"minimo`":5}")
}
Check $sec "POST /api/productos" ($r.ok) "-> status=$($r.status) msg=$($r.message)"

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/contactos" -Headers $h `
        -ContentType "application/json" `
        -Body ("{`"nombre`":`"Juan TEST $suffix`",`"empresa`":`"Fontaneria SL`",`"email`":`"juan$suffix@ejemplo.com`"}")
}
Check $sec "POST /api/contactos" ($r.ok)

$r = Try-Call { Invoke-RestMethod "$base/api/repuestos?bajoMinimo=true" -Headers $h }
Check $sec "Filtro bajoMinimo=true" ($r.ok -and $r.value.total -ge 1) "-> total=$($r.value.total)"

# =====================================================================
# 8. PUNTOS DE MUESTREO + NOTAS
# =====================================================================
Write-Host "`n=== 8. PUNTOS DE MUESTREO Y NOTAS ===" -ForegroundColor Cyan
$sec = "8. PuntosMuestreo y Notas"

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/puntos-muestreo" -Headers $h `
        -ContentType "application/json" -Body ("{`"nombre`":`"Grifo TEST $suffix`"}")
}
Check $sec "POST /api/puntos-muestreo" ($r.ok)
$pmUuid = if ($r.ok) { $r.value.data.uuid } else { $null }

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/notas" -Headers $h `
        -ContentType "application/json" `
        -Body ("{`"titulo`":`"Nota TEST $suffix`",`"prioridad`":`"alta`"}")
}
Check $sec "POST /api/notas" ($r.ok)
$notaUuid = if ($r.ok) { $r.value.data.uuid } else { $null }

if ($notaUuid) {
    $r = Try-Call {
        Invoke-RestMethod -Method Post -Uri "$base/api/notas/$notaUuid/completar" `
            -Headers $h -ContentType "application/json" -Body '{"completada":true}'
    }
    Check $sec "POST /notas/{uuid}/completar" ($r.ok -and $r.value.data.completada -eq $true)
}

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/notas" -Headers $h `
        -ContentType "application/json" -Body '{"titulo":"x","prioridad":"urgente"}'
}
Check $sec "Prioridad inválida -> 400" (-not $r.ok -and $r.status -eq 400)

# =====================================================================
# 9. PPCL
# =====================================================================
Write-Host "`n=== 9. PPCL ===" -ForegroundColor Cyan
$sec = "9. PPCL"

if ($pmUuid) {
    $body = @"
{
  "puntoMuestreoUuid": "$pmUuid",
  "fecha": "2026-12-10",
  "tFria": 18.5,
  "tCal": 60.2,
  "cloro": 0.4,
  "estado": "Correcto",
  "observaciones": "Sin incidencias",
  "mes": "2026-12"
}
"@
    $r = Try-Call {
        Invoke-RestMethod -Method Post -Uri "$base/api/ppcl/puntos-terminales" `
            -Headers $h -ContentType "application/json" -Body $body
    }
    Check $sec "POST /api/ppcl/puntos-terminales" ($r.ok)
    $ppclUuid = if ($r.ok) { $r.value.data.uuid } else { $null }

    if ($ppclUuid) {
        $r = Try-Call { Invoke-RestMethod "$base/api/ppcl/puntos-terminales?mes=2026-12" -Headers $h }
        Check $sec "GET /api/ppcl/puntos-terminales?mes=" ($r.ok -and $r.value.total -ge 1) "-> total=$($r.value.total)"

        $r = Try-Call { Invoke-RestMethod "$base/api/ppcl/mes/2026-12" -Headers $h }
        Check $sec "GET /api/ppcl/mes/{mes}" ($r.ok)

        $r = Try-Call { Invoke-RestMethod -Method Delete -Uri "$base/api/ppcl/puntos-terminales/$ppclUuid" -Headers $h }
        Check $sec "DELETE /api/ppcl/puntos-terminales/{uuid}" ($r.ok)
    }
}

$r = Try-Call { Invoke-RestMethod "$base/api/ppcl/no-existe" -Headers $h }
Check $sec "Tabla PPCL inexistente -> 404" (-not $r.ok -and $r.status -eq 404)

# =====================================================================
# 10. INFORMES PDF
# =====================================================================
Write-Host "`n=== 10. INFORMES PDF ===" -ForegroundColor Cyan
$sec = "10. Informes"
$tempDir = Join-Path $env:TEMP "residencia_informes_verify"
if (Test-Path $tempDir) { Remove-Item $tempDir -Recurse -Force }
New-Item -ItemType Directory -Path $tempDir | Out-Null

$informes = @(
    @{ nombre = "mantenimientos"; url = "$base/api/informes/mantenimientos?inicio=2026-01-01&fin=2026-12-31" },
    @{ nombre = "inventario";     url = "$base/api/informes/inventario" },
    @{ nombre = "ppcl";           url = "$base/api/informes/ppcl/2026-12" },
    @{ nombre = "estadisticas";   url = "$base/api/informes/estadisticas" }
)
foreach ($inf in $informes) {
    $out = Join-Path $tempDir "$($inf.nombre).pdf"
    $r = Try-Call { Invoke-WebRequest $inf.url -Headers $h -OutFile $out -UseBasicParsing }
    if ($r.ok -and (Test-Path $out)) {
        $size = (Get-Item $out).Length
        Check $sec "PDF $($inf.nombre)" ($size -gt 1000) "-> $size bytes"
    } else {
        Check $sec "PDF $($inf.nombre)" $false
    }
}

# =====================================================================
# 11. BACKUPS
# =====================================================================
Write-Host "`n=== 11. BACKUPS ===" -ForegroundColor Cyan
$sec = "11. Backups"

$r = Try-Call { Invoke-RestMethod -Method Post -Uri "$base/api/backups/crear" -Headers $h }
Check $sec "POST /api/backups/crear" ($r.ok) "-> $($r.value.data.nombre)"
$bkNombre = if ($r.ok) { $r.value.data.nombre } else { $null }

$r = Try-Call { Invoke-RestMethod "$base/api/backups/listar" -Headers $h }
Check $sec "GET /api/backups/listar" ($r.ok -and $r.value.data.Count -ge 1) "-> $($r.value.data.Count) backup(s)"

if ($bkNombre) {
    $bkOut = Join-Path $tempDir "backup_test.zip"
    $r = Try-Call { Invoke-WebRequest "$base/api/backups/descargar/$bkNombre" -Headers $h -OutFile $bkOut -UseBasicParsing }
    if ($r.ok -and (Test-Path $bkOut)) {
        $size = (Get-Item $bkOut).Length
        Check $sec "Descargar backup (> 1 KB)" ($size -gt 1000) "-> $size bytes"
    } else {
        Check $sec "Descargar backup" $false "-> status=$($r.status) msg=$($r.message)"
    }

    $r = Try-Call { Invoke-RestMethod -Method Post -Uri "$base/api/backups/restaurar/$bkNombre" -Headers $h }
    Check $sec "Restaurar backup" ($r.ok) "-> status=$($r.status) msg=$($r.message)"
}

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/backups/restaurar/no_existe.zip" -Headers $h
}
Check $sec "Backup inexistente -> 404" (-not $r.ok -and $r.status -eq 404)

$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/backups/restaurar/..%2Fetc%2Fpasswd" -Headers $h
}
Check $sec "Path traversal encoded -> 400" (-not $r.ok -and $r.status -eq 400)

# =====================================================================
# 12. SYNC
# =====================================================================
Write-Host "`n=== 12. SYNC ===" -ForegroundColor Cyan
$sec = "12. Sync"

$body = '{"lastProSeq":0,"lastPpclSeq":0,"cambios":[]}'
$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/sync" -Headers $h `
        -ContentType "application/json" -Body $body
}
Check $sec "POST /api/sync (inicial)" ($r.ok) `
    "-> pro=$($r.value.data.pro.serverSeq) ppcl=$($r.value.data.ppcl.serverSeq)"
$proSeq = if ($r.ok) { $r.value.data.pro.serverSeq } else { 0 }
$ppclSeq = if ($r.ok) { $r.value.data.ppcl.serverSeq } else { 0 }

# Alta por sync con nombre único
$syncUuid = [guid]::NewGuid().ToString()
$syncNombre = "Sala SYNC $suffix"
$body = @"
{
  "lastProSeq": $proSeq,
  "lastPpclSeq": $ppclSeq,
  "cambios": [
    { "entidad": "Ubicaciones", "uuid": "$syncUuid", "accion": "upsert",
      "payload": {"nombre":"$syncNombre","planta":"0","tipo":"Sala tecnica","semaforo":"Verde"},
      "updatedAt": "2026-12-10T18:00:00Z", "baseServerSeq": null }
  ]
}
"@
$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/sync" -Headers $h `
        -ContentType "application/json" -Body $body
}
Check $sec "Sync alta nueva entidad" ($r.ok -and $r.value.data.conflictos.Count -eq 0) `
    "-> ok=$($r.ok) status=$($r.status) msg=$($r.message)"
$syncProSeq = if ($r.ok) { $r.value.data.pro.serverSeq } else { 0 }

# Colisión (baseServerSeq muy antiguo -> SERVER_WINS)
$body = @"
{
  "lastProSeq": $syncProSeq,
  "lastPpclSeq": $ppclSeq,
  "cambios": [
    { "entidad": "Ubicaciones", "uuid": "$syncUuid", "accion": "upsert",
      "payload": {"nombre":"OTRO NOMBRE $suffix","planta":"0","tipo":"X","semaforo":"Rojo"},
      "updatedAt": "2026-12-10T19:00:00Z", "baseServerSeq": 1 }
  ]
}
"@
$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/sync" -Headers $h `
        -ContentType "application/json" -Body $body
}
Check $sec "Sync colisión -> SERVER_WINS" ($r.ok -and $r.value.data.conflictos.Count -ge 1) `
    "-> ok=$($r.ok) status=$($r.status) conflictos=$($r.value.data.conflictos.Count) msg=$($r.message)"

# Delete por sync
$syncProSeq2 = if ($r.ok) { $r.value.data.pro.serverSeq } else { $syncProSeq }
$body = @"
{
  "lastProSeq": $syncProSeq2,
  "lastPpclSeq": $ppclSeq,
  "cambios": [
    { "entidad": "Ubicaciones", "uuid": "$syncUuid", "accion": "delete",
      "updatedAt": "2026-12-10T20:00:00Z", "baseServerSeq": $syncProSeq2 }
  ]
}
"@
$r = Try-Call {
    Invoke-RestMethod -Method Post -Uri "$base/api/sync" -Headers $h `
        -ContentType "application/json" -Body $body
}
Check $sec "Sync delete" ($r.ok) "-> status=$($r.status) msg=$($r.message)"

# =====================================================================
# 13. SIN TOKEN -> 401
# =====================================================================
Write-Host "`n=== 13. PROTECCIÓN SIN TOKEN ===" -ForegroundColor Cyan
$sec = "13. Protección"

foreach ($endpoint in @("/api/ubicaciones", "/api/mantenimientos", "/api/repuestos",
                       "/api/productos", "/api/contactos", "/api/puntos-muestreo",
                       "/api/notas", "/api/ppcl/puntos-terminales",
                       "/api/informes/estadisticas", "/api/backups/listar")) {
    $r = Try-Call { Invoke-RestMethod "$base$endpoint" }
    Check $sec "$endpoint sin token -> 401" (-not $r.ok -and $r.status -eq 401)
}

# =====================================================================
# RESUMEN FINAL
# =====================================================================
Write-Host "`n" + ("=" * 60) -ForegroundColor Cyan
Write-Host " RESUMEN POR SECCIÓN" -ForegroundColor Cyan
Write-Host ("=" * 60) -ForegroundColor Cyan
foreach ($k in ($script:secciones.Keys | Sort-Object)) {
    $s = $script:secciones[$k]
    $color = if ($s.fail -eq 0) { "Green" } else { "Yellow" }
    Write-Host ("  {0,-30} {1,3} OK / {2,3} FAIL" -f $k, $s.ok, $s.fail) -ForegroundColor $color
}
Write-Host ("=" * 60) -ForegroundColor Cyan
Write-Host (" RESULTADO GLOBAL: {0} OK / {1} FAIL" -f $script:ok, $script:fail) `
    -ForegroundColor $(if ($script:fail -eq 0) { "Green" } else { "Red" })
Write-Host ("=" * 60) -ForegroundColor Cyan
Write-Host "`nSufijo de esta ejecución: $suffix" -ForegroundColor Gray