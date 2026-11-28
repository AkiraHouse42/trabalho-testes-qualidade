# Relatório de Execução dos Testes

## Ambiente e identificação

- Data da execução: 2026-11-28.
- Commit avaliado: `78568413de672e8efb8a16f7f522b6dc31a26c19`.
- Sistema operacional: Microsoft Windows 11 Home Single Language, versão 10.0.26200, 64 bits.
- Java utilizado: OpenJDK 21.
- Java configurado pelo projeto: 21.
- Spring Boot: 4.1.2.
- Maven: Maven Wrapper dos quatro microsserviços.
- Ferramentas executadas: JUnit 5, Mockito, Maven e PowerShell com `System.Net.Http.HttpClient`.
- Ferramentas não disponíveis: Newman, k6 e JMeter não estavam instaladas ou disponíveis no PATH.
- Nenhum commit ou push foi realizado.

## Resumo quantitativo

- Total planejado: 25 casos.
- Executados: 25.
- Aprovados: 21 (8 unitários + 13 integração/sistema).
- Reprovados: 0.
- Bloqueados: 0.
- Não executados: 0.
- Desempenho: 4 cenários executados como medições concorrentes, sem metas configuradas para aprovação/reprovação.

## Comandos utilizados

```powershell
.\mvnw.cmd test '-Dtest=ClienteServiceTest,MsClientesApplicationTests'
.\mvnw.cmd test '-Dtest=ProdutoServiceTest,MsProdutosApplicationTests'
.\mvnw.cmd test '-Dtest=EstoqueServiceTest,MsEstoqueApplicationTests'
.\mvnw.cmd test '-Dtest=VendaServiceTest,MsVendasApplicationTests'

powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'docs\testes\executar-testes-api.ps1'

powershell.exe -NoProfile -ExecutionPolicy Bypass -File 'docs\testes\teste-desempenho-concorrente-arq.ps1'
```

## Registros dos casos

| ID | Microsserviço | Objetivo | Procedimento executado | Resultado esperado | Resultado obtido | Situação | Ferramenta | Evidência |
|---|---|---|---|---|---|---|---|---|
| TU-01 | ms-clientes | Duplicidade de CPF/CNPJ | Mocks dos repositórios PF/PJ; CPF e CNPJ duplicados | EntityExistsException; save não chamado | CPF e CNPJ rejeitados nos dois testes | Aprovado | JUnit/Mockito | [Clientes](evidencias/unitarios/ms-clientes/br.edu.ucsal.ms_clientes.ClienteServiceTest.txt) |
| TU-02 | ms-clientes | Alteração do tipo | Cliente PF atualizado com tipo PJ | IllegalArgumentException; save não chamado | Exceção confirmada | Aprovado | JUnit/Mockito | [Clientes](evidencias/unitarios/ms-clientes/br.edu.ucsal.ms_clientes.ClienteServiceTest.txt) |
| TU-03 | ms-clientes | Alteração de CPF/CNPJ | Cliente PF/PJ com documento diferente | IllegalArgumentException; save não chamado | Ambos rejeitados | Aprovado | JUnit/Mockito | [Clientes](evidencias/unitarios/ms-clientes/br.edu.ucsal.ms_clientes.ClienteServiceTest.txt) |
| TU-04 | ms-produtos | Cadastro correto | Mock do repository.save e captor da entidade | Entidade persistida e DTO coerente | Dados e ID confirmados | Aprovado | JUnit/Mockito | [Produtos](evidencias/unitarios/ms-produtos/br.edu.ucsal.ms_produtos.ProdutoServiceTest.txt) |
| TU-05 | ms-estoque | Entrada com novo/existente estoque | Mocks de registro vazio e registro existente | Soma ou criação inicial correta | Ambos confirmados | Aprovado | JUnit/Mockito | [Estoque](evidencias/unitarios/ms-estoque/br.edu.ucsal.ms_estoque.EstoqueServiceTest.txt) |
| TU-06 | ms-estoque | Saída insuficiente | Estoque existente com quantidade menor que saída | EstoqueInsuficienteException; sem save | Exceção confirmada e quantidade preservada | Aprovado | JUnit/Mockito | [Estoque](evidencias/unitarios/ms-estoque/br.edu.ucsal.ms_estoque.EstoqueServiceTest.txt) |
| TU-07 | ms-vendas | Cálculo do total | Preço mockado 25.50 e quantidade 3 | Total 76.50 | Total 76.50 confirmado | Aprovado | JUnit/Mockito | [Vendas](evidencias/unitarios/ms-vendas/br.edu.ucsal.ms_vendas.VendaServiceTest.txt) |
| TU-08 | ms-vendas | Compensação após falha | Repositório configurado para lançar exceção após baixa | devolver() chamado | Chamada de devolução confirmada | Aprovado | JUnit/Mockito | [Vendas](evidencias/unitarios/ms-vendas/br.edu.ucsal.ms_vendas.VendaServiceTest.txt) |
| TI-01 | ms-clientes | PF cadastro/consulta | CPF numérico dinâmico; POST e GET por ID retornado | 201 e 200 | 201 e 200 | Aprovado | Invoke-WebRequest/curl | [Resposta PF](evidencias/TI-01-PF-response.txt) |
| TI-02 | ms-clientes | PJ cadastro/consulta | CNPJ de 14 dígitos dinâmico; POST e GET por ID retornado | 201 e 200 | 201 e 200 | Aprovado | Invoke-WebRequest/curl | [Resposta PJ](evidencias/TI-02-PJ-response.txt) |
| TI-03 | ms-clientes | Duplicidade | Mesmo CPF usado em TI-01 enviado novamente | 409 | 409 com mensagem CPF já cadastrado | Aprovado | Invoke-WebRequest/curl | [Duplicidade](evidencias/TI-03-DUPLICADO-response.txt) |
| TI-04 | ms-produtos | CRUD completo | POST/GET/PUT/DELETE/GET por IDs dinâmicos | 201/200/200/204/404 | 201/200/200/204/404 | Aprovado | Invoke-WebRequest/curl | [CREATE](evidencias/TI-04-CREATE-response.txt), [DELETE](evidencias/TI-04-DELETE-response.txt) |
| TI-05 | ms-produtos | Validações | Nome vazio e preço zero | 400 para ambos | 400/400 | Aprovado | Invoke-WebRequest/curl | [Nome](evidencias/TI-05-NOME-response.txt), [Preço](evidencias/TI-05-PRECO-response.txt) |
| TI-06 | ms-estoque | Estoque duplicado | Criar produto, cadastrar estoque e repetir | 201/409 | 201/409 | Aprovado | Invoke-WebRequest/curl | [Criar](evidencias/TI-06-CREATE-response.txt), [Duplicar](evidencias/TI-06-DUPLICATE-response.txt) |
| TI-07 | ms-estoque | Entrada | Consultar, registrar entrada, consultar novamente | Quantidade acrescida | 10→17 confirmado | Aprovado | Invoke-WebRequest/curl | [Antes](evidencias/TI-07-BEFORE-response.txt), [Depois](evidencias/TI-07-AFTER-response.txt) |
| TI-08 | ms-estoque | Saídas válida e inválida | Saída 2, consulta, saída 9999, consulta | 200/409 sem alteração | 200/409; quantidade ficou 15 | Aprovado | Invoke-WebRequest/curl | [Antes](evidencias/TI-08-BEFORE-INVALID-response.txt), [Depois](evidencias/TI-08-AFTER-INVALID-response.txt) |
| TI-09 | ms-vendas | Venda integrada | Cliente/produto/estoque dinâmicos; POST venda; consultas | 201 e estoque reduzido | 201; estoque 15→14 | Aprovado | Invoke-WebRequest/curl | [Venda](evidencias/TI-09-VENDA-response.txt), [Estoque](evidencias/TI-09-ESTOQUE-response.txt) |
| TI-10 | ms-vendas | Cliente inexistente | ID alto inexistente no POST | 404 | 404 | Aprovado | Invoke-WebRequest/curl | [Resposta](evidencias/TI-10-CLIENTE-response.txt) |
| TI-11 | ms-vendas | Produto inexistente | ID alto inexistente no POST | 404 | 404 | Aprovado | Invoke-WebRequest/curl | [Resposta](evidencias/TI-11-PRODUTO-response.txt) |
| TI-12 | ms-vendas | Quantidade insuficiente | Quantidade 9999 sobre estoque válido | 409; sem venda | 409; sem venda | Aprovado | Invoke-WebRequest/curl | [Resposta](evidencias/TI-12-ESTOQUE-response.txt) |
| TI-13 | ms-vendas | Consulta da venda | GET pelo ID retornado em TI-09 | 200 e dados coerentes | 200; ID, cliente, produto, quantidade e total coerentes | Aprovado | Invoke-WebRequest/curl | [Resposta](evidencias/TI-13-CONSULTA-response.txt) |
| TD-01 | ms-clientes | Tempo de consulta concorrente | 30 GET em `/api/clientes`, em lotes de até 10 requisições simultâneas | Medição sem meta | Média 5,31 ms; P95 6,45 ms; máximo 6,63 ms; 0 erros | Executado | PowerShell/HttpClient | [Resultados detalhados](evidencias/desempenho/desempenho-concorrente-detalhado-20261128-140321.csv) |
| TD-02 | ms-produtos | Tempo de consulta concorrente | 30 GET em `/api/produtos`, em lotes de até 10 requisições simultâneas | Medição sem meta | Média 5,90 ms; P95 21,05 ms; máximo 21,09 ms; 0 erros | Executado | PowerShell/HttpClient | [Resultados detalhados](evidencias/desempenho/desempenho-concorrente-detalhado-20261128-140321.csv) |
| TD-03 | ms-estoque | Tempo de consulta concorrente | 30 GET em `/estoque`, em lotes de até 10 requisições simultâneas | Medição sem meta | Média 5,47 ms; P95 7,14 ms; máximo 7,27 ms; 0 erros | Executado | PowerShell/HttpClient | [Resultados detalhados](evidencias/desempenho/desempenho-concorrente-detalhado-20261128-140321.csv) |
| TD-04 | ms-vendas | Tempo de consulta concorrente | 30 GET em `/api/vendas`, em lotes de até 10 requisições simultâneas | Medição sem meta | Média 4,26 ms; P95 5,63 ms; máximo 6,60 ms; 0 erros | Executado | PowerShell/HttpClient | [Resultados detalhados](evidencias/desempenho/desempenho-concorrente-detalhado-20261128-140321.csv) |

Os resultados detalhados da rodada final REST estão em [resultados-api-20261128-123619.csv](evidencias/resultados-api-20261128-123619.csv).

## Resultados por microsserviço

| Microsserviço | Unidades aprovadas | Integração aprovada | Desempenho executado | Reprovado/Bloqueado |
|---|---:|---:|---:|---:|
| ms-clientes | 3 IDs unitários | 3 | 1 | 0 |
| ms-produtos | 1 ID unitário | 2 | 1 | 0 |
| ms-estoque | 2 IDs unitários | 3 | 1 | 0 |
| ms-vendas | 2 IDs unitários | 5 | 1 | 0 |

Os testes unitários existem como classes JUnit/Mockito e não substituem os testes de API.

## Problemas encontrados e limitações

- Newman, k6 e JMeter não estavam disponíveis no PATH. Como alternativa, foi utilizado um script próprio em PowerShell com `System.Net.Http.HttpClient` para executar medições concorrentes.
- Foram realizadas 5 requisições de aquecimento e 30 requisições medidas por microsserviço, organizadas em lotes de até 10 requisições simultâneas.
- Os quatro microsserviços responderam às requisições medidas sem erros HTTP registrados.
- Os testes representam uma avaliação de concorrência moderada, não um teste de estresse ou de capacidade máxima.
- No uso inicial da coleção criada para clientes, CPF/CNPJ de teste precisava respeitar os tamanhos definidos pela entidade; o CNPJ foi ajustado para 14 dígitos na execução REST.
- Não foi encontrado defeito de produção nos cenários aprovados.

## Arquivos

- Script REST: [executar-testes-api.ps1](executar-testes-api.ps1).
- Script de desempenho concorrente: [teste-desempenho-concorrente-arq.ps1](teste-desempenho-concorrente-arq.ps1).
- Coleção separada e dinâmica: [ARQ-Matriz-Dinamica.postman_collection.json](ARQ-Matriz-Dinamica.postman_collection.json).
- Evidências REST: arquivos `TI-*-response.txt` disponíveis na pasta [evidencias](evidencias/).
- Evidências de unidade: arquivos de saída dos testes disponíveis em [evidencias/unitarios](evidencias/unitarios/).
- Evidências de desempenho: arquivos disponíveis em [evidencias/desempenho](evidencias/desempenho/).
  - [CSV detalhado](evidencias/desempenho/desempenho-concorrente-detalhado-20261128-140321.csv).
  - [CSV resumido](evidencias/desempenho/desempenho-concorrente-resumo-20261128-140321.csv).
  - [Resumo em texto](evidencias/desempenho/desempenho-concorrente-resumo-20261128-140321.txt).
- CSV da rodada final REST: [resultados-api-20261128-123619.csv](evidencias/resultados-api-20261128-123619.csv).