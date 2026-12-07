package storebackend.construction;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import org.hibernate.annotations.OnDelete;
import org.hibernate.annotations.OnDeleteAction;

@Entity
@Table(name = "construction_attachments", indexes = @Index(columnList = "contract_id, payment_id"))
@Getter
@Setter
public class ConstructionAttachment {
 @Id
 @GeneratedValue(strategy = GenerationType.IDENTITY)
 private Long id;

 @ManyToOne(fetch = FetchType.LAZY, optional = false)
 @JoinColumn(nullable = false)
 @OnDelete(action = OnDeleteAction.CASCADE)
 private ConstructionContract contract;

 @ManyToOne(fetch = FetchType.LAZY)
 @OnDelete(action = OnDeleteAction.CASCADE)
 private ConstructionPayment payment;

 @Column(nullable = false, length = 200)
 private String name;

 @Column(nullable = false, length = 40)
 private String mediaType;

 // Legacy rows keep their bytes until they are opened and migrated.
 @Column(length = 300)
 private String objectKey;

 @Column(nullable = false, length = 5 * 1024 * 1024)
 private byte[] content;
}
