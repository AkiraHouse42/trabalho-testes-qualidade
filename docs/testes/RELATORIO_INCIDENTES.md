# Relatorio de Incidentes

## Resumo

- Incidentes de defeito de produto: 0.
- Casos reprovados: 0.
- Casos bloqueados: 0.
- Limitações de ambiente/ferramentas: 2.

## INC-01 - JDK 21 ausente

- Data: 2026-11-28.
- Natureza: Limitação de ambiente.
- Evidência: Java disponível como OpenJDK 27.
- Impacto: Os projetos foram compilados e executados com JDK 27, embora os `pom.xml` declarem Java 21.
- Resultado: Testes executados; não foi registrada falha no código.

## INC-02 - Ferramentas de carga ausentes

- Data: 2026-11-28.
- Natureza: Limitação de ferramenta.
- Evidência: `newman`, `k6` e `jmeter` não foram encontrados no PATH.
- Impacto: TD-01, TD-02 e TD-03 foram medidos com 30 consultas sequenciais via PowerShell/curl, não com carga concorrente.
- Resultado: Medições registradas sem classificação de aprovação/reprovação por ausência de metas previamente configuradas.

Nenhum defeito de regra de negócio foi identificado durante a execução desta matriz.
