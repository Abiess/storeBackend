package storebackend.construction;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface RecurringContractDocumentRepository extends JpaRepository<RecurringContractDocument, Long> {
    List<RecurringContractDocument> findByContract_IdOrderByIdDesc(Long contractId);
    Optional<RecurringContractDocument> findByIdAndContract_Id(Long id, Long contractId);
}
