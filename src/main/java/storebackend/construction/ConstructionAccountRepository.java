package storebackend.construction;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;
import java.util.Collection;
import java.util.List;

public interface ConstructionAccountRepository extends JpaRepository<ConstructionAccount, Long> {
    Optional<ConstructionAccount> findByUsername(String username);
    List<ConstructionAccount> findByOwner_IdInOrderByUsername(Collection<Long> ids);
    boolean existsByUsername(String username);
}
