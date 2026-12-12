package storebackend.construction;
import jakarta.persistence.*;
import java.util.HashMap;
import java.util.Map;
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
 @ElementCollection
 @CollectionTable(name="construction_project_access", joinColumns=@JoinColumn(name="project_id"))
 @MapKeyColumn(name="user_id")
 @Column(name="access_level", nullable=false, length=10)
 @Enumerated(EnumType.STRING)
 private Map<Long, Access> members = new HashMap<>();

 public enum Access { VIEW, EDIT }
 public enum Kind { CONSTRUCTION, EXPENSE }

 // Existing rows have no kind and are treated as construction projects.
 @Enumerated(EnumType.STRING)
 @Column(name="project_kind", length=16, updatable=false)
 private Kind kind;

 public Kind effectiveKind() { return kind == null ? Kind.CONSTRUCTION : kind; }

 @Column(nullable=false,length=3,updatable=false) private String currency="MAD";
}
