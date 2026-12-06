package storebackend.construction;
import jakarta.persistence.*;
import lombok.Getter;
import lombok.Setter;
import storebackend.entity.User;
@Entity
@Table(name="construction_contractors")
@Getter @Setter
public class ConstructionContractor {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) private Long id;
 @ManyToOne(fetch=FetchType.LAZY,optional=false) @JoinColumn(nullable=false,updatable=false) private ConstructionProject project;
 @Column(nullable=false,length=200) private String name;
 @Column(length=40) private String phone;
 @Column(length=100) private String trade;
 @ManyToOne(fetch=FetchType.LAZY) @JoinColumn(name="linked_user_id") private User linkedUser;
}
