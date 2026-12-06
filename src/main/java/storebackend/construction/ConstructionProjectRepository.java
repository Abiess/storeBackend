package storebackend.construction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import java.util.Optional;
public interface ConstructionProjectRepository extends JpaRepository<ConstructionProject,Long> {
 List<ConstructionProject> findByOwner_IdOrderByIdDesc(Long ownerId);
 Optional<ConstructionProject> findByIdAndOwner_Id(Long id,Long ownerId);
}
