package storebackend.construction;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import java.math.BigDecimal;
@Entity
@Table(name="construction_contracts")
@Getter @Setter
public class ConstructionContract {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(nullable=false,updatable=false) private ConstructionProject project;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(nullable=false,updatable=false) private ConstructionContractor contractor;
 @Column(nullable=false,length=200) private String title;
 @Column(nullable=false,precision=19,scale=2) private BigDecimal agreedAmount;
 @Version private Long version;
}
