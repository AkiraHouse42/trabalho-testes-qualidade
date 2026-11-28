package br.edu.ucsal.ms_clientes;

import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

import java.time.LocalDate;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import br.edu.ucsal.ms_clientes.dto.request.ClienteRequest;
import br.edu.ucsal.ms_clientes.model.ClientePF;
import br.edu.ucsal.ms_clientes.model.ClientePJ;
import br.edu.ucsal.ms_clientes.repository.ClientePFRepository;
import br.edu.ucsal.ms_clientes.repository.ClientePJRepository;
import br.edu.ucsal.ms_clientes.repository.ClienteRepository;
import br.edu.ucsal.ms_clientes.service.ClienteService;
import br.edu.ucsal.ms_clientes.util.TipoClienteEnum;
import jakarta.persistence.EntityExistsException;

@ExtendWith(MockitoExtension.class)
class ClienteServiceTest {

    @Mock
    private ClienteRepository repository;
    @Mock
    private ClientePJRepository pjRepository;
    @Mock
    private ClientePFRepository pfRepository;

    @Test
    void TU01_rejeitaCpfDuplicado() {
        ClienteService service = new ClienteService(repository, pjRepository, pfRepository);
        ClienteRequest request = pfRequest("11122233344");
        when(pfRepository.existsByCpf("11122233344")).thenReturn(true);

        assertThrows(EntityExistsException.class, () -> service.criarNovoCliente(request));
        verify(repository, never()).save(any());
    }

    @Test
    void TU01_rejeitaCnpjDuplicado() {
        ClienteService service = new ClienteService(repository, pjRepository, pfRepository);
        ClienteRequest request = pjRequest("11222333000144");
        when(pjRepository.existsByCnpj("11222333000144")).thenReturn(true);

        assertThrows(EntityExistsException.class, () -> service.criarNovoCliente(request));
        verify(repository, never()).save(any());
    }

    @Test
    void TU02_rejeitaAlteracaoDeTipo() {
        ClienteService service = new ClienteService(repository, pjRepository, pfRepository);
        ClientePF cliente = new ClientePF();
        cliente.setId(1L);
        cliente.setTipoClienteEnum(TipoClienteEnum.PESSOA_FISICA);
        when(repository.findById(1L)).thenReturn(java.util.Optional.of(cliente));
        ClienteRequest request = new ClienteRequest(TipoClienteEnum.PESSOA_JURIDICA, "novo@example.com", "123",
                null, null, null, "Nova Razao", "Novo Fantasia", "11222333000144", null);

        assertThrows(IllegalArgumentException.class, () -> service.atualizaCliente(1L, request));
        verify(repository, never()).save(any());
    }

    @Test
    void TU03_rejeitaAlteracaoCpfECnpj() {
        ClienteService service = new ClienteService(repository, pjRepository, pfRepository);

        ClientePF pf = new ClientePF();
        pf.setId(1L);
        pf.setTipoClienteEnum(TipoClienteEnum.PESSOA_FISICA);
        pf.setCpf("11122233344");
        when(repository.findById(1L)).thenReturn(java.util.Optional.of(pf));
        assertThrows(IllegalArgumentException.class,
                () -> service.atualizaCliente(1L, pfRequest("99988877766")));

        ClientePJ pj = new ClientePJ();
        pj.setId(2L);
        pj.setTipoClienteEnum(TipoClienteEnum.PESSOA_JURIDICA);
        pj.setCnpj("11222333000144");
        when(repository.findById(2L)).thenReturn(java.util.Optional.of(pj));
        assertThrows(IllegalArgumentException.class,
                () -> service.atualizaCliente(2L, pjRequest("99888777000166")));
        verify(repository, never()).save(any());
    }

    private ClienteRequest pfRequest(String cpf) {
        return new ClienteRequest(TipoClienteEnum.PESSOA_FISICA, "teste@example.com", "71900000000",
                "Pessoa Teste", cpf, LocalDate.of(2000, 1, 1),
                null, null, null, null);
    }

    private ClienteRequest pjRequest(String cnpj) {
        return new ClienteRequest(TipoClienteEnum.PESSOA_JURIDICA, "pj@example.com", "71300000000",
                null, null, null, "Empresa Teste", "Empresa", cnpj, "123");
    }
}
