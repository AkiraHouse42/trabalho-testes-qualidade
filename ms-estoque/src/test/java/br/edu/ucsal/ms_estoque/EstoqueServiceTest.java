package br.edu.ucsal.ms_estoque;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.util.Optional;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import br.edu.ucsal.ms_estoque.dto.request.MovimentacaoRequestDTO;
import br.edu.ucsal.ms_estoque.dto.response.EstoqueResponseDTO;
import br.edu.ucsal.ms_estoque.exception.EstoqueInsuficienteException;
import br.edu.ucsal.ms_estoque.model.Estoque;
import br.edu.ucsal.ms_estoque.repository.EstoqueRepository;
import br.edu.ucsal.ms_estoque.service.EstoqueService;

@ExtendWith(MockitoExtension.class)
class EstoqueServiceTest {

    @Mock
    private EstoqueRepository repository;

    @Test
    void TU05_entradaCriaRegistroQuandoNaoExiste() {
        EstoqueService service = new EstoqueService(repository);
        when(repository.buscarParaAtualizar(900L)).thenReturn(Optional.empty());
        when(repository.save(any(Estoque.class))).thenAnswer(invocation -> {
            Estoque estoque = invocation.getArgument(0);
            return estoque;
        });

        EstoqueResponseDTO response = service.registrarEntrada(new MovimentacaoRequestDTO(900L, 12));

        assertEquals(900L, response.produtoId());
        assertEquals(12, response.quantidade());
        verify(repository).save(any(Estoque.class));
    }

    @Test
    void TU05_entradaAcrescentaQuantidadeExistente() {
        EstoqueService service = new EstoqueService(repository);
        Estoque estoque = new Estoque(901L, 20);
        when(repository.buscarParaAtualizar(901L)).thenReturn(Optional.of(estoque));
        when(repository.save(estoque)).thenReturn(estoque);

        EstoqueResponseDTO response = service.registrarEntrada(new MovimentacaoRequestDTO(901L, 7));

        assertEquals(27, response.quantidade());
        verify(repository).save(estoque);
    }

    @Test
    void TU06_saidaMaiorQueDisponivelNaoAlteraEstoque() {
        EstoqueService service = new EstoqueService(repository);
        Estoque estoque = new Estoque(902L, 5);
        when(repository.buscarParaAtualizar(902L)).thenReturn(Optional.of(estoque));

        assertThrows(EstoqueInsuficienteException.class,
                () -> service.registrarSaida(new MovimentacaoRequestDTO(902L, 6)));

        assertEquals(5, estoque.getQuantidade());
        verify(repository, never()).save(any());
    }
}
