package storebackend.construction;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.Optional;

public interface ConstructionAccountRepository extends JpaRepository<ConstructionAccount, Long> {
    Optional<ConstructionAccount> findByUsername(String username);
    boolean existsByUsername(String username);
}
