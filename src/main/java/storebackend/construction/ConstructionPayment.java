package storebackend.construction;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import java.math.BigDecimal;
import java.time.LocalDate;
@Entity
@Table(name="construction_payments")
@Getter @Setter
public class ConstructionPayment {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(nullable=false,updatable=false) private ConstructionContract contract;
 @Column(nullable=false,precision=19,scale=2,updatable=false) private BigDecimal amount;
 @Column(nullable=false,updatable=false) private LocalDate paidOn;
 @Enumerated(EnumType.STRING) @Column(nullable=false,updatable=false,length=20) private Method method;
 @Column(length=500,updatable=false) private String note;
 public enum Method { CASH, TRANSFER, OTHER }
}
