$ErrorActionPreference = "Continue"

$baseClientes = "http://localhost:8084"
$baseProdutos = "http://localhost:8082"
$baseEstoque = "http://localhost:8081"
$baseVendas = "http://localhost:8083"
$stamp = Get-Date -Format "yyyyMMdd-HHmmss"
$evidenceDir = Join-Path $PSScriptRoot "evidencias"
$perfDir = Join-Path $evidenceDir "desempenho"
New-Item -ItemType Directory -Force -Path $evidenceDir, $perfDir | Out-Null
$results = @()

function Invoke-Api {
    param([string]$Id, [string]$Method, [string]$Uri, [object]$Body = $null)
    $bodyText = $null
    $status = 0
    $response = ""
    if ($null -ne $Body) {
        $bodyText = ($Body | ConvertTo-Json -Compress -Depth 10)
    }
    try {
        $parameters = @{
            Method=$Method
            Uri=$Uri
            UseBasicParsing=$true
            ContentType="application/json"
        }
        if ($null -ne $Body) { $parameters.Body=$bodyText }
        $r = Invoke-WebRequest @parameters
        $status = [int]$r.StatusCode
        $response = $r.Content
    } catch {
        $statusCode = $_.Exception.Response.StatusCode
        if ($statusCode) { $status = [int]$statusCode.value__ }
        try { $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream()); $response = $reader.ReadToEnd() } catch { $response = $_.Exception.Message }
    }
    $safeId = $Id.Replace("/", "-")
    Set-Content -Encoding UTF8 -Path (Join-Path $evidenceDir "$safeId-response.txt") -Value "REQUEST $Method $Uri`nBODY $bodyText`nSTATUS $status`n$response"
    return [pscustomobject]@{ Status=$status; Body=$response }
}

function Add-Result {
    param([string]$Id,[string]$Service,[string]$Objective,[string]$Procedure,[string]$Expected,[object]$Obtained,[string]$Situation,[string]$Tool,[string]$Evidence)
    $script:results += [pscustomobject]@{
        ID=$Id; Microsservico=$Service; Objetivo=$Objective; Procedimento=$Procedure
        ResultadoEsperado=$Expected; ResultadoObtido=$Obtained; Situacao=$Situation
        Ferramenta=$Tool; Evidencia=$Evidence
    }
}

$cpf = ((Get-Date).Ticks.ToString()).Substring(2,11)
$pfBody = @{ tipo="PESSOA_FISICA"; email="pf-$stamp@example.com"; telefone="71999999999"; nomeCompleto="Pessoa $stamp"; cpf=$cpf; dataNascimento="2001-08-10" }
$pf = Invoke-Api "TI-01-PF" "POST" "$baseClientes/api/clientes" $pfBody
$pfJson = $pf.Body | ConvertFrom-Json
$pfId = $pfJson.id
$pfGet = if ($pfId) { Invoke-Api "TI-01-PF-GET" "GET" "$baseClientes/api/clientes/$pfId" } else { [pscustomobject]@{Status=0;Body=""} }
Add-Result "TI-01" "ms-clientes" "Cadastrar e consultar pessoa fisica" "POST e GET com CPF dinamico" "POST 201 e GET 200 com mesmos dados" "$($pf.Status)/$($pfGet.Status) $($pfGet.Body)" $(if($pf.Status -eq 201 -and $pfGet.Status -eq 200){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-01-PF-response.txt"

$cnpj = ((Get-Date).Ticks.ToString()).Substring(2,14)
$pjBody = @{ tipo="PESSOA_JURIDICA"; email="pj-$stamp@example.com"; telefone="71333333333"; razaoSocial="Empresa $stamp"; nomeFantasia="Empresa $stamp"; cnpj=$cnpj; inscricaoEstadual="123456789" }
$pj = Invoke-Api "TI-02-PJ" "POST" "$baseClientes/api/clientes" $pjBody
$pjJson = $pj.Body | ConvertFrom-Json
$pjId = $pjJson.id
$pjGet = if ($pjId) { Invoke-Api "TI-02-PJ-GET" "GET" "$baseClientes/api/clientes/$pjId" } else { [pscustomobject]@{Status=0;Body=""} }
Add-Result "TI-02" "ms-clientes" "Cadastrar e consultar pessoa juridica" "POST e GET com CNPJ dinamico" "POST 201 e GET 200 com mesmos dados" "$($pj.Status)/$($pjGet.Status) $($pjGet.Body)" $(if($pj.Status -eq 201 -and $pjGet.Status -eq 200){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-02-PJ-response.txt"

$duplicatePf = Invoke-Api "TI-03-DUPLICADO" "POST" "$baseClientes/api/clientes" $pfBody
Add-Result "TI-03" "ms-clientes" "Rejeitar CPF/CNPJ duplicado" "Reenviar o mesmo cadastro PF criado em TI-01" "409 Conflict" "$($duplicatePf.Status) $($duplicatePf.Body)" $(if($duplicatePf.Status -eq 409){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-03-DUPLICADO-response.txt"

$productBody = @{ nome="Produto $stamp"; descricao="Produto criado pela matriz"; preco=299.90 }
$product = Invoke-Api "TI-04-CREATE" "POST" "$baseProdutos/api/produtos" $productBody
$productJson = $product.Body | ConvertFrom-Json
$productId = $productJson.id
$productGet = if($productId){Invoke-Api "TI-04-GET" "GET" "$baseProdutos/api/produtos/$productId"}else{[pscustomobject]@{Status=0;Body=""}}
$updateBody = @{ nome="Produto Atualizado $stamp"; descricao="Atualizado pela matriz"; preco=399.90 }
$productUpdate = if($productId){Invoke-Api "TI-04-UPDATE" "PUT" "$baseProdutos/api/produtos/$productId" $updateBody}else{[pscustomobject]@{Status=0;Body=""}}
$productDelete = if($productId){Invoke-Api "TI-04-DELETE" "DELETE" "$baseProdutos/api/produtos/$productId"}else{[pscustomobject]@{Status=0;Body=""}}
$productAfterDelete = if($productId){Invoke-Api "TI-04-GET-AFTER" "GET" "$baseProdutos/api/produtos/$productId"}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-04" "ms-produtos" "CRUD completo de produto" "POST, GET, PUT, DELETE e GET final com ID dinamico" "201/200/200/204/404" "$($product.Status)/$($productGet.Status)/$($productUpdate.Status)/$($productDelete.Status)/$($productAfterDelete.Status)" $(if($product.Status -eq 201 -and $productGet.Status -eq 200 -and $productUpdate.Status -eq 200 -and $productDelete.Status -eq 204 -and $productAfterDelete.Status -eq 404){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-04-*.txt"

$invalidName = Invoke-Api "TI-05-NOME" "POST" "$baseProdutos/api/produtos" @{ nome=""; descricao="invalid"; preco=10 }
$invalidPrice = Invoke-Api "TI-05-PRECO" "POST" "$baseProdutos/api/produtos" @{ nome="Preco invalido"; descricao="invalid"; preco=0 }
$ti05Ok = $invalidName.Status -eq 400 -and $invalidPrice.Status -eq 400
Add-Result "TI-05" "ms-produtos" "Validar nome vazio e preco minimo" "POST com nome vazio e preco zero" "400 para ambos" "$($invalidName.Status)/$($invalidPrice.Status)" $(if($ti05Ok){"Aprovado"}elseif($invalidName.Status -eq 0 -or $invalidPrice.Status -eq 0){"Bloqueado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-05-*.txt"

$stockProduct = Invoke-Api "TI-06-PRODUTO" "POST" "$baseProdutos/api/produtos" @{ nome="Estoque $stamp"; descricao="Produto para estoque"; preco=50 }
$stockProductJson = $stockProduct.Body | ConvertFrom-Json
$stockProductId = $stockProductJson.id
$stockCreate = if($stockProductId){Invoke-Api "TI-06-CREATE" "POST" "$baseEstoque/estoque" @{produtoId=$stockProductId;quantidade=10}}else{[pscustomobject]@{Status=0;Body=""}}
$stockDuplicate = if($stockProductId){Invoke-Api "TI-06-DUPLICATE" "POST" "$baseEstoque/estoque" @{produtoId=$stockProductId;quantidade=5}}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-06" "ms-estoque" "Impedir estoque duplicado" "Criar estoque e repetir produto" "201 na primeira, 409 na segunda" "$($stockCreate.Status)/$($stockDuplicate.Status)" $(if($stockCreate.Status -eq 201 -and $stockDuplicate.Status -eq 409){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-06-*.txt"

$stockBefore = if($stockProductId){Invoke-Api "TI-07-BEFORE" "GET" "$baseEstoque/estoque/produto/$stockProductId"}else{[pscustomobject]@{Status=0;Body=""}}
$entry = if($stockProductId){Invoke-Api "TI-07-ENTRY" "POST" "$baseEstoque/estoque/entradas" @{produtoId=$stockProductId;quantidade=7}}else{[pscustomobject]@{Status=0;Body=""}}
$stockAfter = if($stockProductId){Invoke-Api "TI-07-AFTER" "GET" "$baseEstoque/estoque/produto/$stockProductId"}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-07" "ms-estoque" "Registrar entrada e atualizar quantidade" "Consultar antes, POST entrada, consultar depois" "200 e quantidade acrescida" "$($stockBefore.Status)/$($entry.Status)/$($stockAfter.Status) $($stockAfter.Body)" $(if($entry.Status -eq 200 -and $stockAfter.Status -eq 200){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-07-*.txt"

$validOut = if($stockProductId){Invoke-Api "TI-08-VALIDA" "POST" "$baseEstoque/estoque/saidas" @{produtoId=$stockProductId;quantidade=2}}else{[pscustomobject]@{Status=0;Body=""}}
$beforeInvalid = if($stockProductId){Invoke-Api "TI-08-BEFORE-INVALID" "GET" "$baseEstoque/estoque/produto/$stockProductId"}else{[pscustomobject]@{Status=0;Body=""}}
$invalidOut = if($stockProductId){Invoke-Api "TI-08-INVALIDA" "POST" "$baseEstoque/estoque/saidas" @{produtoId=$stockProductId;quantidade=9999}}else{[pscustomobject]@{Status=0;Body=""}}
$afterInvalid = if($stockProductId){Invoke-Api "TI-08-AFTER-INVALID" "GET" "$baseEstoque/estoque/produto/$stockProductId"}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-08" "ms-estoque" "Validar saida suficiente e insuficiente" "Saida valida, consulta, saida excessiva e consulta" "200 para valida; 409 sem alterar quantidade" "$($validOut.Status)/$($invalidOut.Status) $($afterInvalid.Body)" $(if($validOut.Status -eq 200 -and $invalidOut.Status -eq 409){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-08-*.txt"

$sale = if($pfId -and $stockProductId){Invoke-Api "TI-09-VENDA" "POST" "$baseVendas/api/vendas" @{idCliente=$pfId;idProduto=$stockProductId;quantidade=1}}else{[pscustomobject]@{Status=0;Body=""}}
$saleJson = $sale.Body | ConvertFrom-Json
$saleId = $saleJson.id
$saleGet = if($saleId){Invoke-Api "TI-09-VENDA-GET" "GET" "$baseVendas/api/vendas/$saleId"}else{[pscustomobject]@{Status=0;Body=""}}
$stockSale = if($stockProductId){Invoke-Api "TI-09-ESTOQUE" "GET" "$baseEstoque/estoque/produto/$stockProductId"}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-09" "ms-vendas" "Registrar venda integrada e reduzir estoque" "Cliente, produto e estoque validos; POST venda; GET venda e estoque" "201 e estoque reduzido" "$($sale.Status)/$($saleGet.Status) $($saleGet.Body) / $($stockSale.Body)" $(if($sale.Status -eq 201 -and $saleGet.Status -eq 200){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-09-*.txt"

$missingCliente = Invoke-Api "TI-10-CLIENTE" "POST" "$baseVendas/api/vendas" @{idCliente=2147483647;idProduto=$stockProductId;quantidade=1}
Add-Result "TI-10" "ms-vendas" "Rejeitar cliente inexistente" "POST venda com ID cliente inexistente" "404" "$($missingCliente.Status) $($missingCliente.Body)" $(if($missingCliente.Status -eq 404){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-10-CLIENTE-response.txt"

$missingProduct = if($pfId){Invoke-Api "TI-11-PRODUTO" "POST" "$baseVendas/api/vendas" @{idCliente=$pfId;idProduto=2147483647;quantidade=1}}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-11" "ms-vendas" "Rejeitar produto inexistente" "POST venda com ID produto inexistente" "404" "$($missingProduct.Status) $($missingProduct.Body)" $(if($missingProduct.Status -eq 404){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-11-PRODUTO-response.txt"

$excessSale = if($pfId -and $stockProductId){Invoke-Api "TI-12-ESTOQUE" "POST" "$baseVendas/api/vendas" @{idCliente=$pfId;idProduto=$stockProductId;quantidade=9999}}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-12" "ms-vendas" "Rejeitar quantidade superior ao estoque" "POST venda com quantidade 9999" "409 e venda nao criada" "$($excessSale.Status) $($excessSale.Body)" $(if($excessSale.Status -eq 409){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-12-ESTOQUE-response.txt"

$ti13 = if($saleId){Invoke-Api "TI-13-CONSULTA" "GET" "$baseVendas/api/vendas/$saleId"}else{[pscustomobject]@{Status=0;Body=""}}
Add-Result "TI-13" "ms-vendas" "Consultar venda registrada" "GET pelo ID retornado em TI-09" "200 e dados coerentes" "$($ti13.Status) $($ti13.Body)" $(if($ti13.Status -eq 200){"Aprovado"}else{"Reprovado"}) "PowerShell/curl" "evidencias/TI-13-CONSULTA-response.txt"

function Measure-Endpoint {
    param([string]$Name,[string]$Uri,[int]$Count=30)
    $durations=@()
    $errors=0
    for($i=0;$i -lt $Count;$i++){
        $sw=[Diagnostics.Stopwatch]::StartNew()
        $raw=& curl.exe -sS -o NUL -w "%{http_code}" $Uri
        $sw.Stop()
        $durations += $sw.Elapsed.TotalMilliseconds
        if($raw -ne "200"){$errors++}
    }
    $sorted=$durations | Sort-Object
    $avg=[math]::Round(($durations | Measure-Object -Average).Average,2)
    $p95Index=[math]::Ceiling($sorted.Count*0.95)-1
    $p95=[math]::Round($sorted[$p95Index],2)
    $max=[math]::Round(($durations | Measure-Object -Maximum).Maximum,2)
    $line="$Name count=$Count avg_ms=$avg p95_ms=$p95 max_ms=$max errors=$errors"
    Set-Content -Encoding UTF8 -Path (Join-Path $perfDir "$Name.txt") -Value $line
    return $line
}

$perf1=Measure-Endpoint "TD-01-produtos" "$baseProdutos/api/produtos"
$perf2=if($stockProductId){Measure-Endpoint "TD-02-estoque" "$baseEstoque/estoque/produto/$stockProductId"}else{Measure-Endpoint "TD-02-estoque" "$baseEstoque/estoque"}
$perf3=Measure-Endpoint "TD-03-vendas" "$baseVendas/api/vendas"
Add-Result "TD-01" "ms-produtos" "Medir consultas de produtos" "30 GET sequenciais" "Sem meta definida; registrar tempo/erro" $perf1 "Executado" "PowerShell/curl" "evidencias/desempenho/TD-01-produtos.txt"
Add-Result "TD-02" "ms-estoque" "Medir consultas de estoque" "30 GET sequenciais" "Sem meta definida; registrar tempo/erro" $perf2 "Executado" "PowerShell/curl" "evidencias/desempenho/TD-02-estoque.txt"
Add-Result "TD-03" "ms-vendas" "Medir consultas de vendas" "30 GET sequenciais" "Sem meta definida; registrar tempo/erro" $perf3 "Executado" "PowerShell/curl" "evidencias/desempenho/TD-03-vendas.txt"

$csv = Join-Path $evidenceDir "resultados-api-$stamp.csv"
$results | Export-Csv -NoTypeInformation -Encoding UTF8 -Path $csv
$results | Format-Table -AutoSize | Out-String | Set-Content -Encoding UTF8 (Join-Path $evidenceDir "resumo-api-$stamp.txt")
Write-Output "RESULTS_CSV=$csv"
