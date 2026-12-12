package storebackend.hisabpro;

import java.util.List;
import java.util.Optional;
import java.util.UUID;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

interface QuoteArchiveRepository extends JpaRepository<ArchivedQuote, UUID> {
    List<ArchivedQuote> findByOwnerIdOrderByCreatedAtDesc(Long ownerId, Pageable page);
    Optional<ArchivedQuote> findByOwnerIdAndId(Long ownerId, UUID id);
}
