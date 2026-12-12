package storebackend.construction;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;

@Entity
@Table(name = "recurring_contract_documents")
@Getter @Setter
public class RecurringContractDocument {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(nullable = false, updatable = false)
    private RecurringContract contract;
    @Column(nullable = false, length = 200) private String name;
    @Column(nullable = false, length = 100) private String mediaType;
    @Column(nullable = false, length = 200) private String objectKey;
}
