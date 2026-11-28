package br.edu.ucsal.ms_vendas;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;
import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import br.edu.ucsal.ms_vendas.client.ClienteClient;
import br.edu.ucsal.ms_vendas.client.EstoqueClient;
import br.edu.ucsal.ms_vendas.client.ProdutoClient;
import br.edu.ucsal.ms_vendas.dto.integracao.ClienteResponseDTO;
import br.edu.ucsal.ms_vendas.dto.integracao.ProdutoResponseDTO;
import br.edu.ucsal.ms_vendas.dto.request.VendaRequestDTO;
import br.edu.ucsal.ms_vendas.dto.response.VendaResponseDTO;
import br.edu.ucsal.ms_vendas.model.Venda;
import br.edu.ucsal.ms_vendas.repository.VendaRepository;
import br.edu.ucsal.ms_vendas.service.VendaService;

@ExtendWith(MockitoExtension.class)
class VendaServiceTest {

    @Mock
    private VendaRepository vendaRepository;
    @Mock
    private ProdutoClient produtoClient;
    @Mock
    private EstoqueClient estoqueClient;
    @Mock
    private ClienteClient clienteClient;

    @Test
    void TU07_calculaTotalComPrecoDoProdutoEQuantidade() {
        VendaService service = new VendaService(vendaRepository, produtoClient, estoqueClient, clienteClient);
        VendaRequestDTO request = new VendaRequestDTO(12L, 34L, 3);
        when(clienteClient.buscarPorId(12L)).thenReturn(new ClienteResponseDTO(12L, "Cliente", "cliente@example.com", "PESSOA_FISICA", "111"));
        when(produtoClient.buscarPorId(34L)).thenReturn(new ProdutoResponseDTO(34L, "Produto", new BigDecimal("25.50")));
        when(vendaRepository.save(any(Venda.class))).thenAnswer(invocation -> {
            Venda venda = invocation.getArgument(0);
            venda.setId(88L);
            return venda;
        });

        VendaResponseDTO response = service.registrar(request);

        assertEquals(new BigDecimal("25.50"), response.precoUnitario());
        assertEquals(new BigDecimal("76.50"), response.total());
        verify(estoqueClient).darBaixa(34L, 3);
    }

    @Test
    void TU08_falhaAoSalvarTentaDevolverEstoque() {
        VendaService service = new VendaService(vendaRepository, produtoClient, estoqueClient, clienteClient);
        VendaRequestDTO request = new VendaRequestDTO(12L, 34L, 2);
        when(clienteClient.buscarPorId(12L)).thenReturn(new ClienteResponseDTO(12L, "Cliente", "cliente@example.com", "PESSOA_FISICA", "111"));
        when(produtoClient.buscarPorId(34L)).thenReturn(new ProdutoResponseDTO(34L, "Produto", new BigDecimal("10.00")));
        when(vendaRepository.save(any(Venda.class))).thenThrow(new IllegalStateException("falha simulada"));

        assertThrows(IllegalStateException.class, () -> service.registrar(request));

        verify(estoqueClient).darBaixa(34L, 2);
        verify(estoqueClient).devolver(34L, 2);
    }
}
