[CmdletBinding()]
param(
    [string]$BaseClientes = 'http://localhost:8084',
    [string]$BaseProdutos = 'http://localhost:8082',
    [string]$BaseEstoque  = 'http://localhost:8081',
    [string]$BaseVendas   = 'http://localhost:8083',
    [int]$Aquecimento = 5,
    [int]$Requisicoes = 30,
    [int]$Concorrencia = 10,
    [int]$TimeoutSegundos = 30
)

$ErrorActionPreference = 'Stop'

if ($Aquecimento -lt 1 -or $Requisicoes -lt 1 -or $Concorrencia -lt 1) {
    throw 'Aquecimento, Requisicoes e Concorrencia precisam ser maiores que zero.'
}

Add-Type -AssemblyName System.Net.Http

# Classe auxiliar em C# para medir cada requisicao sem bloquear a execucao das demais.
if (-not ('ArqConcurrentTester' -as [type])) {
    $source = @'
using System;
using System.Collections.Generic;
using System.Diagnostics;
using System.Net.Http;
using System.Threading.Tasks;

public class ArqConcurrentRequestResult
{
    public int StatusCode { get; set; }
    public double TempoMs { get; set; }
    public string Erro { get; set; }
}

public class ArqConcurrentBatchResult
{
    public ArqConcurrentRequestResult[] Requests { get; set; }
    public double TempoTotalMs { get; set; }
}

public static class ArqConcurrentTester
{
    private static async Task<ArqConcurrentRequestResult> ExecuteOne(HttpClient client, string url)
    {
        Stopwatch watch = Stopwatch.StartNew();
        ArqConcurrentRequestResult result = new ArqConcurrentRequestResult();
        try
        {
            using (HttpResponseMessage response = await client.GetAsync(url, HttpCompletionOption.ResponseContentRead))
            {
                result.StatusCode = (int)response.StatusCode;
                if (!response.IsSuccessStatusCode)
                    result.Erro = "Resposta HTTP " + result.StatusCode;
            }
        }
        catch (Exception ex)
        {
            result.Erro = ex.GetBaseException().Message;
        }
        finally
        {
            watch.Stop();
            result.TempoMs = Math.Round(watch.Elapsed.TotalMilliseconds, 2);
        }
        return result;
    }

    public static ArqConcurrentBatchResult RunBatch(HttpClient client, string url, int count)
    {
        Stopwatch batchWatch = Stopwatch.StartNew();
        List<Task<ArqConcurrentRequestResult>> tasks = new List<Task<ArqConcurrentRequestResult>>();
        for (int i = 0; i < count; i++)
            tasks.Add(ExecuteOne(client, url));

        ArqConcurrentRequestResult[] results = Task.WhenAll(tasks).GetAwaiter().GetResult();
        batchWatch.Stop();
        return new ArqConcurrentBatchResult {
            Requests = results,
            TempoTotalMs = Math.Round(batchWatch.Elapsed.TotalMilliseconds, 2)
        };
    }
}
'@
    # O compilador do Add-Type no Windows PowerShell 5.1 precisa da referencia explicita.
    $httpAssembly = [System.Net.Http.HttpClient].Assembly.Location
    Add-Type -TypeDefinition $source -Language CSharp -ReferencedAssemblies @('System.dll', 'System.Core.dll', $httpAssembly)
}

$endpoints = @(
    [pscustomobject]@{ Id = 'TD-01'; Servico = 'Clientes'; Url = "$BaseClientes/api/clientes" },
    [pscustomobject]@{ Id = 'TD-02'; Servico = 'Produtos'; Url = "$BaseProdutos/api/produtos" },
    [pscustomobject]@{ Id = 'TD-03'; Servico = 'Estoque';  Url = "$BaseEstoque/estoque" },
    [pscustomobject]@{ Id = 'TD-04'; Servico = 'Vendas';   Url = "$BaseVendas/api/vendas" }
)

$evidenceDir = Join-Path $PSScriptRoot 'evidencias/desempenho'
New-Item -ItemType Directory -Force -Path $evidenceDir | Out-Null
$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
$allResults = [System.Collections.Generic.List[object]]::new()
$summary = [System.Collections.Generic.List[object]]::new()

function Get-Percentile {
    param([double[]]$Values, [double]$Percentile)
    $sorted = @($Values | Sort-Object)
    if ($sorted.Count -eq 0) { return $null }
    $rank = [int][Math]::Ceiling(($Percentile / 100.0) * $sorted.Count)
    if ($rank -lt 1) { $rank = 1 }
    return [Math]::Round([double]$sorted[$rank - 1], 2)
}

$handler = [System.Net.Http.HttpClientHandler]::new()
$client = [System.Net.Http.HttpClient]::new($handler)
$client.Timeout = [TimeSpan]::FromSeconds($TimeoutSegundos)

try {
    Write-Host 'Verificando disponibilidade dos quatro microsservicos...' -ForegroundColor Cyan
    foreach ($endpoint in $endpoints) {
        try {
            $response = $client.GetAsync($endpoint.Url).GetAwaiter().GetResult()
            $status = [int]$response.StatusCode
            $response.Dispose()
            if ($status -lt 200 -or $status -ge 300) {
                throw "HTTP $status ao consultar $($endpoint.Url)"
            }
            Write-Host "OK - $($endpoint.Servico): HTTP $status" -ForegroundColor Green
        }
        catch {
            throw "Nao foi possivel validar $($endpoint.Servico) em $($endpoint.Url). Confirme se o microsservico esta iniciado e se a rota esta correta. Detalhe: $($_.Exception.Message)"
        }
    }

    foreach ($endpoint in $endpoints) {
        Write-Host "`nExecutando $($endpoint.Id) - $($endpoint.Servico)" -ForegroundColor Cyan
        Write-Host "Aquecimento: $Aquecimento requisicoes simultaneas; concorrencia medida: ate $Concorrencia requisicoes."

        # Aquecimento simultaneo, separado das medicoes oficiais.
        $warmBatch = [ArqConcurrentTester]::RunBatch($client, $endpoint.Url, $Aquecimento)
        for ($i = 0; $i -lt $warmBatch.Requests.Length; $i++) {
            $r = $warmBatch.Requests[$i]
            $allResults.Add([pscustomobject]@{
                Caso = $endpoint.Id; Microsservico = $endpoint.Servico; URL = $endpoint.Url
                Fase = 'Aquecimento'; Lote = 0; Requisicao = $i + 1
                CodigoHTTP = $r.StatusCode; TempoMs = $r.TempoMs; Erro = $r.Erro
            })
        }

        $durations = [System.Collections.Generic.List[double]]::new()
        $errors = 0
        $batchTotalMs = 0.0
        $requestNumber = 0
        $batchNumber = 0

        while ($requestNumber -lt $Requisicoes) {
            $batchNumber++
            $remaining = $Requisicoes - $requestNumber
            $thisBatchCount = [Math]::Min($Concorrencia, $remaining)
            $batch = [ArqConcurrentTester]::RunBatch($client, $endpoint.Url, $thisBatchCount)
            $batchTotalMs += $batch.TempoTotalMs

            for ($i = 0; $i -lt $batch.Requests.Length; $i++) {
                $requestNumber++
                $r = $batch.Requests[$i]
                $durations.Add([double]$r.TempoMs)
                if ($r.StatusCode -lt 200 -or $r.StatusCode -ge 300) { $errors++ }
                $allResults.Add([pscustomobject]@{
                    Caso = $endpoint.Id; Microsservico = $endpoint.Servico; URL = $endpoint.Url
                    Fase = 'Medicao'; Lote = $batchNumber; Requisicao = $requestNumber
                    CodigoHTTP = $r.StatusCode; TempoMs = $r.TempoMs; Erro = $r.Erro
                })
            }
            Write-Progress -Activity "Medindo $($endpoint.Servico)" -Status "$requestNumber de $Requisicoes requisicoes" -PercentComplete (($requestNumber / $Requisicoes) * 100)
            Write-Host ("Lote {0}: {1} requisicoes em {2} ms" -f $batchNumber, $thisBatchCount, $batch.TempoTotalMs)
        }
        Write-Progress -Activity "Medindo $($endpoint.Servico)" -Completed

        $values = [double[]]$durations.ToArray()
        $avg = [Math]::Round((($values | Measure-Object -Average).Average), 2)
        $min = [Math]::Round((($values | Measure-Object -Minimum).Minimum), 2)
        $max = [Math]::Round((($values | Measure-Object -Maximum).Maximum), 2)
        $median = Get-Percentile -Values $values -Percentile 50
        $p95 = Get-Percentile -Values $values -Percentile 95
        $throughput = if ($batchTotalMs -gt 0) { [Math]::Round(($Requisicoes / ($batchTotalMs / 1000.0)), 2) } else { 0 }

        $summary.Add([pscustomobject]@{
            Caso = $endpoint.Id; Microsservico = $endpoint.Servico; URL = $endpoint.Url
            AquecimentoSimultaneo = $Aquecimento; RequisicoesMedidas = $Requisicoes
            ConcorrenciaMaxima = $Concorrencia; Lotes = $batchNumber
            MinimoMs = $min; MaximoMs = $max; MediaMs = $avg
            MedianaMs = $median; P95Ms = $p95; Erros = $errors
            TempoTotalLotesMs = [Math]::Round($batchTotalMs, 2)
            VazaoReqPorSegundo = $throughput
        })
    }
}
finally {
    $client.Dispose()
    $handler.Dispose()
}

$csvDetalhado = Join-Path $evidenceDir "desempenho-concorrente-detalhado-$stamp.csv"
$csvResumo = Join-Path $evidenceDir "desempenho-concorrente-resumo-$stamp.csv"
$txtResumo = Join-Path $evidenceDir "desempenho-concorrente-resumo-$stamp.txt"

$allResults | Export-Csv -Path $csvDetalhado -NoTypeInformation -Encoding UTF8
$summary | Export-Csv -Path $csvResumo -NoTypeInformation -Encoding UTF8

$lines = @(
    'TESTE DE DESEMPENHO CONCORRENTE - ARQ',
    "Data: $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss')",
    "Aquecimento por endpoint: $Aquecimento requisicoes enviadas simultaneamente",
    "Medicoes por endpoint: $Requisicoes requisicoes, em lotes de ate $Concorrencia simultaneas",
    'Cliente HTTP: uma instancia persistente de System.Net.Http.HttpClient compartilhada entre as requisicoes',
    'Escopo: somente requisicoes GET; nenhum dado e alterado.',
    'Tempo individual: envio da requisicao ate o recebimento completo do corpo da resposta.',
    'Vazao: total de requisicoes medidas dividido pelo tempo total dos lotes de medicao.',
    'Percentis calculados pelo metodo nearest-rank.',
    '',
    ($summary | Format-Table -AutoSize | Out-String)
)
$lines | Set-Content -Path $txtResumo -Encoding UTF8

Write-Host "`nExecucao concluida." -ForegroundColor Green
Write-Host "CSV detalhado: $csvDetalhado"
Write-Host "CSV resumo:    $csvResumo"
Write-Host "Resumo TXT:    $txtResumo"
Write-Host "`nResumo das medicoes:" -ForegroundColor Cyan
$summary | Format-Table -AutoSize
