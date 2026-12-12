package storebackend.construction;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import java.math.BigDecimal;
import java.time.LocalDate;
import storebackend.entity.User;

@Entity
@Table(name = "recurring_contracts")
@Getter @Setter
public class RecurringContract {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;
    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(nullable = false, updatable = false)
    private User owner;
    @Column(nullable = false, length = 200) private String title;
    @Column(nullable = false, length = 200) private String provider;
    @Column(nullable = false, length = 20) private String category;
    @Column(nullable = false, length = 3) private String currency;
    @Column(nullable = false, precision = 19, scale = 2) private BigDecimal amount;
    @Column(nullable = false) private int intervalMonths;
    @Column(nullable = false) private LocalDate firstDue;
    private LocalDate startsOn;
    private LocalDate endsOn;
    private LocalDate cancelBy;
    @Column(length = 100) private String reference;
    @Column(length = 100) private String renewal;
}
