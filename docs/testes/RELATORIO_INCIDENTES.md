# Relatorio de Incidentes

## Resumo

- Incidentes de defeito de produto: 0.
- Casos reprovados: 0.
- Casos bloqueados: 0.
- Limitações de ambiente/ferramentas: 1.

## INC-01 - Ferramentas de carga ausentes

- Data: 2026-11-28.
- Natureza: Limitação de ferramenta.
- Evidência: `newman`, `k6` e `jmeter` não foram encontrados no PATH.
- Impacto: TD-01, TD-02, TD-03 e TD-04 foram medidos com 30 consultas via PowerShell/curl
- Resultado: Medições registradas sem classificação de aprovação/reprovação por ausência de metas previamente configuradas.

Nenhum defeito de regra de negócio foi identificado durante a execução desta matriz.
