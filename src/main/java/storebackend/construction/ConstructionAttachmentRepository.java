package storebackend.construction;

import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.Optional;

public interface ConstructionAttachmentRepository extends JpaRepository<ConstructionAttachment, Long> {
 interface Summary {
  Long getId();
  String getName();
  String getMediaType();
 }

 List<Summary> findByContract_IdAndPayment_IdOrderByIdDesc(Long contractId, Long paymentId);

 Optional<ConstructionAttachment> findByIdAndContract_IdAndPayment_Id(
     Long id, Long contractId, Long paymentId);

 boolean existsByContract_Id(Long contractId);

 boolean existsByPayment_Id(Long paymentId);
}
