package storebackend.construction;

import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import storebackend.entity.User;

@Entity
@Table(name = "construction_accounts")
@Getter
@Setter
public class ConstructionAccount {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(nullable = false, unique = true, length = 40)
    private String username;

    @Column(nullable = false)
    private String passwordHash;

    @OneToOne(optional = false)
    @JoinColumn(nullable = false, unique = true)
    private User owner;
}
