package storebackend.construction;

import org.junit.jupiter.api.Test;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import storebackend.entity.User;
import storebackend.repository.UserRepository;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class ConstructionAccessTest {
 @Test void foreignProjectCannotBeRead() {
  var users=mock(UserRepository.class);
  var projects=mock(ConstructionProjectRepository.class);
  var contractors=mock(ConstructionContractorRepository.class);
  var contracts=mock(ConstructionContractRepository.class);
  var payments=mock(ConstructionPaymentRepository.class);
  var principal=mock(UserDetails.class);
  var user=mock(User.class);
  when(principal.getUsername()).thenReturn("owner@example.com");
  when(user.getId()).thenReturn(1L);
  when(users.findByEmail("owner@example.com")).thenReturn(Optional.of(user));
  when(projects.findByIdAndOwner_Id(99L,1L)).thenReturn(Optional.empty());
  var controller=new ConstructionController(users,projects,contractors,contracts,payments);
  var error=assertThrows(ResponseStatusException.class,()->controller.contractors(principal,99L));
  assertEquals(HttpStatus.NOT_FOUND,error.getStatusCode());
  verifyNoInteractions(contractors,contracts,payments);
 }
 @Test void anonymousCannotListProjects() {
  var users=mock(UserRepository.class);
  var projects=mock(ConstructionProjectRepository.class);
  var controller=new ConstructionController(users,projects,mock(ConstructionContractorRepository.class),mock(ConstructionContractRepository.class),mock(ConstructionPaymentRepository.class));
  assertEquals(HttpStatus.UNAUTHORIZED,assertThrows(ResponseStatusException.class,()->controller.list(null)).getStatusCode());
  verifyNoInteractions(users,projects);
 }
}
