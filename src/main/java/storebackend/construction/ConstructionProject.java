package storebackend.construction;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import storebackend.entity.User;
@Entity
@Table(name="construction_projects")
@Getter @Setter
public class ConstructionProject {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @ManyToOne(fetch=FetchType.LAZY, optional=false) @JoinColumn(name="owner_id", nullable=false, updatable=false) private User owner;
 @Column(nullable=false,length=200) private String name;
 @Column(nullable=false,length=3,updatable=false) private String currency="MAD";
}
