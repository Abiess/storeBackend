package storebackend.construction;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import jakarta.persistence.LockModeType;
import java.util.List;
import java.util.Optional;
public interface ConstructionContractRepository extends JpaRepository<ConstructionContract,Long> {
 List<ConstructionContract> findByProject_IdOrderByIdDesc(Long projectId);
 @Lock(LockModeType.PESSIMISTIC_WRITE)
 Optional<ConstructionContract> findByIdAndProject_Id(Long id,Long projectId);
}
