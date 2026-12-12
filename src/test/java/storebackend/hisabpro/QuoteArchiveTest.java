package storebackend.hisabpro;

import java.io.ByteArrayInputStream;
import java.util.*;
import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;
import storebackend.entity.User;
import storebackend.service.MinioService;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class QuoteArchiveTest {
    final QuoteArchiveRepository repo = mock(QuoteArchiveRepository.class);
    final MinioService storage = mock(MinioService.class);
    final QuoteArchiveController api = new QuoteArchiveController(repo, storage);
    final User user = mock(User.class);

    @Test void scopeReadsToCurrentOwner() {
        when(user.getId()).thenReturn(7L);
        UUID id = UUID.randomUUID();
        assertThrows(ResponseStatusException.class, () -> api.list(null, 0));
        assertEquals(404, assertThrows(ResponseStatusException.class,
                () -> api.download(user, id)).getStatusCode().value());
        verify(repo).findByOwnerIdAndId(7L, id);
        verifyNoInteractions(storage);
    }

    @Test void invalidFileNeverReachesStorage() {
        when(user.getId()).thenReturn(7L);
        assertThrows(ResponseStatusException.class, () -> api.upload(user, "Client", 100,
                new ByteArrayInputStream("invalid".getBytes())));
        verifyNoInteractions(storage, repo);
    }

    @Test void removeObjectOnDatabaseFailure() {
        when(user.getId()).thenReturn(7L);
        when(repo.saveAndFlush(any(ArchivedQuote.class))).thenThrow(new IllegalStateException());
        assertThrows(IllegalStateException.class, () -> api.upload(user, "Client", 100,
                new ByteArrayInputStream("%PDF-1.7".getBytes())));
        verify(storage).deleteFileFromPrivateBucket(startsWith("hisabpro/7/"));
    }
}
