package storebackend.hisabpro;

import jakarta.persistence.*;
import java.time.Instant;
import java.util.UUID;

@Entity
@Table(name = "hisabpro_quotes", indexes = @Index(name = "hisabpro_owner_created", columnList = "owner_id,created_at"))
class ArchivedQuote {
    @Id UUID id;
    @Column(name = "owner_id", nullable = false) Long ownerId;
    @Column(name = "created_at", nullable = false) Instant createdAt;
    @Column(nullable = false, length = 80) String customer;
    @Column(nullable = false) long cents;

    protected ArchivedQuote() {}

    ArchivedQuote(Long ownerId, String customer, long cents) {
        this.id = UUID.randomUUID();
        this.ownerId = ownerId;
        this.createdAt = Instant.now();
        this.customer = customer;
        this.cents = cents;
    }

    String key() {
        return "hisabpro/" + ownerId + "/" + id + ".pdf";
    }
}
