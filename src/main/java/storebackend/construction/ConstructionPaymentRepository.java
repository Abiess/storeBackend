package storebackend.construction;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.math.BigDecimal;
import java.util.List;
public interface ConstructionPaymentRepository extends JpaRepository<ConstructionPayment,Long> {
 List<ConstructionPayment> findByContract_IdOrderByPaidOnDescIdDesc(Long contractId);
 @Query("select sum(p.amount) from ConstructionPayment p where p.contract.id = :id")
 BigDecimal total(@Param("id") Long contractId);
}
