package storebackend.construction;

import org.junit.jupiter.api.Test;
import org.springframework.web.server.ResponseStatusException;
import org.springframework.http.HttpStatus;
import storebackend.entity.User;
import java.util.Optional;
import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.Mockito.*;

class ConstructionAccessTest {
 @Test void foreignProjectCannotBeRead() {
  var projects=mock(ConstructionProjectRepository.class);
  var contractors=mock(ConstructionContractorRepository.class);
  var contracts=mock(ConstructionContractRepository.class);
  var payments=mock(ConstructionPaymentRepository.class);
  var user=mock(User.class);
  when(user.getId()).thenReturn(1L);
  when(projects.findByIdAndOwner_Id(99L,1L)).thenReturn(Optional.empty());
  var controller=new ConstructionController(projects,contractors,contracts,payments);
  var error=assertThrows(ResponseStatusException.class,()->controller.contractors(user,99L));
  assertEquals(HttpStatus.NOT_FOUND,error.getStatusCode());
  verifyNoInteractions(contractors,contracts,payments);
 }
 @Test void anonymousCannotListProjects() {
  var projects=mock(ConstructionProjectRepository.class);
  var controller=new ConstructionController(projects,mock(ConstructionContractorRepository.class),mock(ConstructionContractRepository.class),mock(ConstructionPaymentRepository.class));
  assertEquals(HttpStatus.UNAUTHORIZED,assertThrows(ResponseStatusException.class,()->controller.list(null)).getStatusCode());
  verifyNoInteractions(projects);
 }
}
