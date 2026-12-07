package storebackend.construction;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.Optional;
public interface ConstructionProjectRepository extends JpaRepository<ConstructionProject,Long> {
 @Query("select distinct p from ConstructionProject p left join p.members m where p.owner.id = :userId or key(m) = :userId order by p.id desc")
 List<ConstructionProject> findVisible(@Param("userId") Long userId);
 @Lock(LockModeType.PESSIMISTIC_WRITE)
 @Query("select p from ConstructionProject p where p.id = :id and p.owner.id = :ownerId")
 Optional<ConstructionProject> lockOwned(@Param("id") Long id, @Param("ownerId") Long ownerId);
 Optional<ConstructionProject> findByIdAndOwner_Id(Long id,Long ownerId);
}
