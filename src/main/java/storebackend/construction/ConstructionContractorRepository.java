package storebackend.construction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
public interface ConstructionContractorRepository extends JpaRepository<ConstructionContractor,Long> {
 List<ConstructionContractor> findByProject_IdOrderByIdDesc(Long projectId);
 Optional<ConstructionContractor> findByIdAndProject_Id(Long id,Long projectId);
}
