package storebackend.construction;

import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;

public interface RecurringContractRepository extends JpaRepository<RecurringContract, Long> {
    List<RecurringContract> findByOwner_IdOrderByIdDesc(Long ownerId);
    Optional<RecurringContract> findByIdAndOwner_Id(Long id, Long ownerId);
}
