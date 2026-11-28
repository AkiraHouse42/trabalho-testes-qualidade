package br.edu.ucsal.ms_produtos;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.math.BigDecimal;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import br.edu.ucsal.ms_produtos.dto.request.ProdutoRequestDTO;
import br.edu.ucsal.ms_produtos.dto.response.ProdutoResponseDTO;
import br.edu.ucsal.ms_produtos.model.Produto;
import br.edu.ucsal.ms_produtos.repository.ProdutoRepository;
import br.edu.ucsal.ms_produtos.service.ProdutoService;

@ExtendWith(MockitoExtension.class)
class ProdutoServiceTest {

    @Mock
    private ProdutoRepository repository;

    @Test
    void TU04_cadastroPersisteERetornaDadosCorretos() {
        ProdutoService service = new ProdutoService(repository);
        ProdutoRequestDTO request = new ProdutoRequestDTO("Produto TU", "Descricao TU", new BigDecimal("123.45"));
        Produto salvo = new Produto("Produto TU", "Descricao TU", new BigDecimal("123.45"));
        salvo.setId(77L);
        when(repository.save(any(Produto.class))).thenReturn(salvo);

        ProdutoResponseDTO response = service.cadastrar(request);

        ArgumentCaptor<Produto> captor = ArgumentCaptor.forClass(Produto.class);
        verify(repository).save(captor.capture());
        assertEquals("Produto TU", captor.getValue().getNome());
        assertEquals("Descricao TU", captor.getValue().getDescricao());
        assertEquals(new BigDecimal("123.45"), captor.getValue().getPreco());
        assertEquals(77L, response.id());
        assertEquals("Produto TU", response.nome());
        assertEquals("Descricao TU", response.descricao());
        assertEquals(new BigDecimal("123.45"), response.preco());
    }
}
